class Source
  module Crawling
    class Syncer
      EMPTY_LIMIT = 3
      PROXY_RETRY_INTERVAL = 10.minutes

      def self.call(...)
        new(...).call
      end

      def initialize(source)
        @source = source
        @url = source.url
        @link_selector = source.link_selector
        @parser = Parser.for(source.fetch_method)
        @started_at = Time.current
      end

      def call
        document = Crawler.call(@url, etag: @source.etag, last_modified: @source.last_modified, accept: @parser::ACCEPT)
        changed = document.body && document.digest != @source.content_digest
        save_result(document) if changed
        items = parse(document) if changed
        record { succeed(document, items) }
      rescue ProxyError => e
        fail_by_proxy(e.message)
      rescue Error => e
        fail_with(e.message, retry_at: e.retry_at)
      end

      def fail_with(message, retry_at: nil)
        record { fail_source(message, retry_at:) }
      end

      private

      def parse(document)
        @parser.call(document, link_selector: @link_selector)
      end

      # 解析に失敗しても後で処理し直せるよう、解析の前に応答を残す。
      def save_result(document)
        result = @source.fetch_results.find_or_initialize_by(content_digest: document.digest)
        result.update!(url: document.url, body: document.body, headers: document.headers, fetched_at: @started_at)
      end

      # 取得している間に画面で URL やセレクターが変えられたら、前の設定の結果は使わない。
      def record
        @source.reload.with_lock do
          next if [@source.url, @source.link_selector] != [@url, @link_selector]

          yield
          @source.update!(fetch_queued_at: nil)
        end
      end

      def succeed(document, items)
        counts = items ? save_items(items) : unchanged_counts
        empty_count = next_empty_count(counts[:item_count])
        # 取得している間に除外が外されたら、消された値を書き戻さず、次の取得で読み直す。
        validators = items || @source.content_digest ? validators(document) : {}
        @source.assign_attributes(**counts, **validators, empty_count:)
        return fail_source("記事が0件の状態が#{empty_count}回続いています", **counts) if empty_count >= EMPTY_LIMIT

        @source.assign_attributes(last_succeeded_at: Time.current, failure_count: 0, last_error: nil)
        @source.next_fetch_at = Time.current + Interval.call(@source)
        add_history(items ? "changed" : "unchanged", **counts)
      end

      def next_empty_count(item_count)
        item_count.zero? ? @source.empty_count + 1 : 0
      end

      def save_items(items)
        kept_items = reject_excluded(items)
        new_item_count = Article::Writer.call(@source, kept_items, seen_at: @started_at)
        Article::Crawling::FailureReporter.call(@source) if new_item_count.positive?
        first_time = @source.content_digest.nil?
        # 除外した掲載は、前の取得で見たかが分からないので、取りこぼしの判断に使わない。
        all_items_new = !first_time && kept_items.any? && new_item_count == kept_items.size
        { item_count: items.size, new_item_count:, all_items_new: }
      end

      # 除外するサイトの登録が、すでにある記事を消し終えるまで待つ。待たずに読むと、登録の前の一覧で保存してしまう。
      def reject_excluded(items)
        Article.connection.execute("LOCK TABLE articles IN ROW EXCLUSIVE MODE")
        matcher = ExcludedSite::Matcher.new
        items.reject { |item| matcher.match?(item.normalized_url) }
      end

      def unchanged_counts
        { item_count: @source.item_count.to_i, new_item_count: 0, all_items_new: false }
      end

      def validators(document)
        return {} if document.body.nil?

        headers = document.headers
        { etag: headers["etag"], last_modified: headers["last-modified"], content_digest: document.digest }
      end

      def fail_source(message, retry_at: nil, **counts)
        @source.assign_attributes(failure_count: @source.failure_count + 1, last_error: message)
        @source.next_fetch_at = [Time.current + Interval.call(@source), retry_at].compact.max
        add_history("failed", error: message, **counts)
      end

      # 相手サイトの失敗ではないので、連続で失敗した回数に数えず、次回までの間隔も延ばさない。
      def fail_by_proxy(message)
        record do
          @source.assign_attributes(last_error: message, next_fetch_at: PROXY_RETRY_INTERVAL.from_now)
          add_history("failed", error: message)
        end
      end

      def add_history(result, **attributes)
        @source.fetch_histories.create!(result:, duration_ms: ((Time.current - @started_at) * 1000).round, **attributes)
      end
    end
  end
end
