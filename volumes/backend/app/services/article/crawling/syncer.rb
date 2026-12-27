class Article
  module Crawling
    class Syncer
      PAGE_REQUEST = { accept: Source::Crawling::HtmlParser::ACCEPT, max_bytes: 5.megabytes }.freeze
      X_POST_REQUEST = { accept: "application/json", max_bytes: 1.megabyte }.freeze
      IMAGE_REQUEST = { accept: "image/webp, image/png, image/jpeg, image/gif", max_bytes: 10.megabytes }.freeze
      MAX_PAGE_BODY_LENGTH = 20_000

      def self.call(...)
        new(...).call
      end

      def initialize(preview)
        @preview = preview
      end

      # 記事のページと画像は、相手サイトへの間隔を空けるため、別のジョブで取る。
      def call
        failure = @preview.page_needed? ? "記事のページを読めませんでした" : "サムネイルを作れませんでした"
        sync
      rescue Thumbnail::Converter::Error, Source::Crawling::Error => e
        save_failure(e)
        Rails.logger.add(severity_of(e), "#{failure}（article_id: #{@preview.article_id}）: #{e.message}")
      end

      # 相手サイトの失敗ではないので、試した回数に数えない。
      def postpone(time, **attributes)
        save(next_fetch_at: time, attempt_count: @preview.attempt_count - 1, **attributes)
      end

      private

      def sync
        return read_page if @preview.page_needed?

        fetch_thumbnail if @preview.image_url
      end

      # 相手サイトが断っただけの記事で警告が積もると、本当の異常が埋もれる。続くときは FailureReporter が警告する。
      def severity_of(error)
        expected = error.is_a?(Source::Crawling::UnreadableError) || error.instance_of?(Thumbnail::Converter::Error)
        expected ? Logger::INFO : Logger::WARN
      end

      def save_failure(error)
        case error
        when Thumbnail::Converter::Error
          save(next_fetch_at: nil, last_error: error.message)
        when Source::Crawling::ProxyError
          postpone(Source::Crawling::Syncer::PROXY_RETRY_INTERVAL.from_now, last_error: error.message)
        else
          fail_with(error.message)
        end
      end

      # 次の予定がなければ最後の回なので、記事のページはあきらめ、RSS が示した画像だけでも取る。
      def fail_with(message)
        return save(last_error: message) unless @preview.page_needed? && @preview.next_fetch_at.nil?

        finish_page(last_error: message)
      end

      def finish_page(**attributes)
        save(page_read_at: Time.current, attempt_count: 0, **attributes) do
          yield if block_given?
          @preview.next_fetch_at = @preview.image_url && Time.current
        end
      end

      def read_page
        page = fetch_page(@preview.article)
        add_published_at(page.published_at)
        fill_from(page)
      end

      # 記事の保存と逆の順でロックすると、デッドロックするので、冒頭の文章とは別に確定する。
      def add_published_at(published_at)
        return unless published_at

        Article.where(id: @preview.article_id, published_at: nil)
               .update_all(published_at:, updated_at: Time.current) # rubocop:disable Rails/SkipsModelValidations -- ページを読む間に、別の情報源が決めた日時を上書きしない
      end

      def fill_from(page)
        excerpt = Preview::Excerpt.call(page.lead, title: @preview.article.title)
        finish_page(last_error: nil) do
          @preview.excerpt ||= excerpt
          assign_image(page) unless @preview.image_url
          save_page_body(page) if page.text
        end
      end

      def fetch_page(article)
        return XPostParser.call(fetch(@preview.target_url, X_POST_REQUEST)) if article.x_post?

        document = fetch(article.url, PAGE_REQUEST) { |headers| PageParser.check_headers(headers) }
        PageParser.call(document)
      end

      def assign_image(page)
        @preview.assign_attributes(image_url: page.image_url, last_error: page.image_error)
      end

      def save_page_body(page)
        attributes = { article_id: @preview.article_id, page_body: page.text.first(MAX_PAGE_BODY_LENGTH),
                       page_readable_body: page.readable&.first(ArticleContent::MAX_READABLE_LENGTH) }
        ArticleContent.upsert(attributes, unique_by: :article_id) # rubocop:disable Rails/SkipsModelValidations -- 情報源の取得と同時に保存しても1行にする
      end

      def fetch_thumbnail
        image = Thumbnail::Converter.call(fetch(@preview.image_url, IMAGE_REQUEST).body)
        save(next_fetch_at: nil, last_error: nil) do
          ArticleThumbnail.find_or_initialize_by(article_id: @preview.article_id).update!(image:)
        end
      end

      def fetch(url, request, &)
        Source::Crawling::Crawler.call(url, **request, &)
      end

      # 情報源の削除と同じ順でロックしないと、デッドロックする。
      def save(attributes)
        Article.transaction do
          Article.lock("FOR KEY SHARE").find(@preview.article_id)
          @preview.lock!
          @preview.assign_attributes(attributes)
          yield if block_given?
          @preview.save!
          SearchText::Writer.call(@preview.article) if @preview.saved_change_to_excerpt?
        end
      end
    end
  end
end
