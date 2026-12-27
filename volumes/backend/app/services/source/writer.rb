class Source
  class Writer
    MAX_NAME_LENGTH = 100
    FETCH_INTERVAL_MINUTES = (30..1440)

    def self.call(...)
      new(...).call
    end

    def initialize(source, attributes)
      @source = source
      @attributes = attributes.to_h.symbolize_keys.slice(:name, :fetch_method, *FetchTarget::ATTRIBUTES,
                                                         :fetch_interval_minutes, :enabled, :read_article_pages,
                                                         :trending)
    end

    def call
      return write if @source.new_record?

      @source.with_lock { write }
    end

    private

    def write
      @source.assign_attributes(**normalized_attributes, **fetch_target)
      reset_fetch_state if @source.url_changed? || @source.link_selector_changed?
      @source.fetch_queued_at = nil unless @source.enabled?
      reschedule if @source.persisted? && @source.fetch_interval_minutes_changed? && @source.failure_count.zero?
      @source.save!
      @source
    end

    def normalized_attributes
      attributes = @attributes.except(*FetchTarget::ATTRIBUTES)
      defaults.merge(attributes).to_h { |key, value| [key, send(:"normalize_#{key}", value)] }
    end

    def defaults
      return {} if @source.persisted?

      { name: nil }
    end

    def normalize_name(value)
      name = value.to_s.strip
      raise ArgumentError, "名前を入力してください" if name.empty?
      raise ArgumentError, "名前は#{MAX_NAME_LENGTH}文字以内で入力してください" if name.length > MAX_NAME_LENGTH

      name
    end

    def normalize_fetch_method(value)
      return value if @source.new_record? || value == @source.fetch_method

      raise ArgumentError, "取得方法は変えられません"
    end

    # URL は設定から作るので、一部だけを変えるときは、残りにいまの値を使う。
    def fetch_target
      target = @attributes.slice(*FetchTarget::ATTRIBUTES)
      return {} if @source.persisted? && target.empty?

      fetch_method = @attributes.fetch(:fetch_method, @source.fetch_method)
      current = @source.slice(*FetchTarget::ATTRIBUTES_BY_METHOD.fetch(fetch_method, [])).symbolize_keys
      FetchTarget.call(fetch_method, **current, **target)
    end

    def normalize_fetch_interval_minutes(value)
      return value if value.nil? || (value.is_a?(Integer) && FETCH_INTERVAL_MINUTES.cover?(value))

      raise ArgumentError, "取得間隔は自動か、30分から24時間の間で指定してください"
    end

    def normalize_enabled(value)
      return value if [true, false].include?(value)

      raise ArgumentError, "有効か休止かを指定してください"
    end

    def normalize_read_article_pages(value)
      return value if [true, false].include?(value)

      raise ArgumentError, "記事のページも読むかを指定してください"
    end

    def normalize_trending(value)
      return value if [true, false].include?(value)

      raise ArgumentError, "トレンドの情報源かを指定してください"
    end

    # 前の設定の結果が残ると、新しい設定で一度も取得していないことが分からなくなる。
    def reset_fetch_state
      @source.assign_attributes(
        next_fetch_at: Time.current, fetch_queued_at: nil, last_succeeded_at: nil,
        item_count: nil, new_item_count: nil, all_items_new: false,
        failure_count: 0, empty_count: 0, last_error: nil,
        etag: nil, last_modified: nil, content_digest: nil
      )
    end

    def reschedule
      return if @source.last_succeeded_at.nil?

      from = @source.last_succeeded_at
      @source.next_fetch_at = [from + Crawling::Interval.call(@source, from:), Time.current].max
    end
  end
end
