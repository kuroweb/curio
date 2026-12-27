class Source
  class FetchTarget
    ATTRIBUTES = %i[url search_query search_attribute min_points].freeze
    MAX_SEARCH_QUERY_LENGTH = 200
    MIN_POINTS = (1..10_000)
    SEARCH_ATTRIBUTES = %w[title url].freeze
    HACKER_NEWS_SEARCH_URL = "https://hn.algolia.com/api/v1/search_by_date".freeze
    # 既定のままだと、ruby で rubber や投稿者の名前にも当たる。
    HACKER_NEWS_MATCHING = { typoTolerance: false, queryType: "prefixNone" }.freeze
    # 処理時間やコメントの数など、取得のたびに変わる項目が入ると、本文のハッシュで変更なしと分からない。
    HACKER_NEWS_RESPONSE = { responseFields: "hits", attributesToHighlight: "[]",
                             attributesToRetrieve: "title,url,story_text,created_at_i", hitsPerPage: 100 }.freeze

    def self.call(...)
      new(...).call
    end

    def initialize(fetch_method, url: nil, search_query: nil, search_attribute: nil, min_points: nil)
      @fetch_method = fetch_method
      @url = url
      @search_query = search_query
      @search_attribute = search_attribute
      @min_points = min_points
    end

    def call
      case @fetch_method
      when "rss" then rss
      when "hacker_news" then hacker_news
      else raise ArgumentError, "取得方法が正しくありません"
      end
    end

    private

    def rss
      if @search_query || @search_attribute || @min_points
        raise ArgumentError, "検索語、検索語を探す場所、ポイントの下限は、Hacker News でだけ指定できます"
      end

      { url: FeedUrl.call(@url) }
    end

    def hacker_news
      raise ArgumentError, "Hacker News では URL を指定できません" if @url

      search_query = normalized_search_query
      search_attribute = @search_attribute || SEARCH_ATTRIBUTES.first
      raise ArgumentError, "検索語を探す場所が正しくありません" unless SEARCH_ATTRIBUTES.include?(search_attribute)

      url = hacker_news_url(search_query, search_attribute)
      { url:, search_query:, search_attribute:, min_points: @min_points }
    end

    def normalized_search_query
      return if @search_query.nil?

      search_query = @search_query.to_s.squish
      raise ArgumentError, "検索語を入力してください" if search_query.empty?
      return search_query if search_query.length <= MAX_SEARCH_QUERY_LENGTH

      raise ArgumentError, "検索語は#{MAX_SEARCH_QUERY_LENGTH}文字以内で入力してください"
    end

    def hacker_news_url(search_query, search_attribute)
      unless @min_points.is_a?(Integer) && MIN_POINTS.cover?(@min_points)
        raise ArgumentError, "ポイントの下限は、#{MIN_POINTS.min}から#{MIN_POINTS.max}の間で指定してください"
      end

      # 検索語がなければどこを探しても同じなので、同じ URL にして二重の登録を防ぐ。
      search_attribute = SEARCH_ATTRIBUTES.first unless search_query
      parameters = { query: search_query.to_s, tags: "story", numericFilters: "points>=#{@min_points}",
                     restrictSearchableAttributes: search_attribute, **HACKER_NEWS_MATCHING, **HACKER_NEWS_RESPONSE }
      "#{HACKER_NEWS_SEARCH_URL}?#{parameters.to_query}"
    end
  end
end
