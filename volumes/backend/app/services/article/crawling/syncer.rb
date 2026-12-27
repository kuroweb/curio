class Article
  module Crawling
    class Syncer
      IMAGE_REQUEST = { accept: "image/webp, image/png, image/jpeg, image/gif", max_bytes: 10.megabytes }.freeze

      def self.call(...)
        new(...).call
      end

      def initialize(preview)
        @preview = preview
      end

      # 記事のページと画像は、相手サイトへの間隔を空けるため、別のジョブで取る。
      def call
        failure = failure_message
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

      def failure_message
        return "記事のページを読めませんでした" if @preview.page_needed?

        @preview.next_page_needed? ? "記事の続きのページを読めませんでした" : "サムネイルを作れませんでした"
      end

      def sync
        return read_page if @preview.page_needed?
        return read_next_page if @preview.next_page_needed?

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

      # 次の予定がなければ最後の回なので、ページはあきらめ、画像だけでも取る。
      def fail_with(message)
        last = (@preview.page_needed? || @preview.next_page_needed?) && @preview.next_fetch_at.nil?
        return save(last_error: message) unless last

        finish_page(last_error: message, next_page_url: nil)
      end

      def finish_page(**attributes)
        save(page_read_at: Time.current, reread_requested: false, attempt_count: 0, **attributes) do
          yield if block_given?
          @preview.next_fetch_at = @preview.target_url && Time.current
        end
      end

      def read_page
        page = PageFetcher.call(@preview)
        return fill_body_html(page) if @preview.reread_requested?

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
        finish_page(last_error: nil, next_page_url: page.next_url) do
          @preview.excerpt ||= excerpt
          assign_image(page) unless @preview.image_url
          PageBodyWriter.new(@preview.article_id).save(page) if page.text
        end
      end

      # 冒頭の文章や LLM に渡す本文が変わらないよう、画面に出す本文だけを入れる。
      def fill_body_html(page)
        finish_page(last_error: nil, next_page_url: page.next_url) do
          PageBodyWriter.new(@preview.article_id).save_html(page)
        end
      end

      def read_next_page
        page = PageFetcher.call(@preview)
        # 前のページへリダイレクトされると、読み終わらなくなる。
        next_page_url = page.next_url if TogetterPosts.later?(page.next_url, than: @preview.next_page_url)
        finish_page(last_error: nil, next_page_url:) { PageBodyWriter.new(@preview.article_id).append(page) }
      end

      def assign_image(page)
        @preview.assign_attributes(image_url: page.image_url, last_error: page.image_error)
      end

      def fetch_thumbnail
        image = Thumbnail::Converter.call(Source::Crawling::Crawler.call(@preview.image_url, **IMAGE_REQUEST).body)
        save(next_fetch_at: nil, last_error: nil) do
          ArticleThumbnail.find_or_initialize_by(article_id: @preview.article_id).update!(image:)
        end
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
