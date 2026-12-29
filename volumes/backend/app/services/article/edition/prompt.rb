class Article
  module Edition
    class Prompt
      BODY_LENGTH = 800
      TITLE_LENGTH = 300
      SOURCE_LIMIT = 5
      TEMPLATE = Rails.root.join("app/services/article/edition/system_prompt.txt").read.freeze

      IDS = { type: "array", items: { type: "integer" } }.freeze
      BRIEF = { type: "object", properties: { headline: { type: "string" }, article_ids: IDS },
                required: %w[headline article_ids], additionalProperties: false }.freeze
      TOPIC = { type: "object",
                properties: { headline: { type: "string" }, summary: { type: "string" }, reason: { type: "string" },
                              article_ids: IDS },
                required: %w[headline summary reason article_ids], additionalProperties: false }.freeze
      SCHEMA = { type: "object",
                 properties: { front: { anyOf: [TOPIC, { type: "null" }] }, main: { type: "array", items: TOPIC },
                               briefs: { type: "array", items: BRIEF }, dropped: IDS },
                 required: %w[front main briefs dropped], additionalProperties: false }.freeze

      def initialize(articles)
        @articles = articles
      end

      def to_h
        { system:, content:, schema: SCHEMA }
      end

      # プロンプトを直したときに、版の書き換えを忘れないよう、中身から作る。
      def version
        Digest::SHA256.hexdigest(system + SCHEMA.to_json).first(12)
      end

      def article_ids
        @articles.map(&:id)
      end

      private

      # 途中で設定が変わっても、渡す文と版が食い違わないよう、1回だけ読む。
      def system
        @system ||= begin
          # 「@パス」を置き換えさせない。system prompt は JSON ではないので、エスケープの代わりに全角にする。
          fields = (::EditionFieldSetting.fields || ::EditionFieldSetting.default_fields)&.tr("@", "＠")
          format(TEMPLATE, fields: fields ? "分野は「#{fields}」です。" : "分野は、候補の情報源と記事から読み取ります。")
        end
      end

      # Claude Code は、tools を無効にしても「@パス」をファイルの中身に置き換えるので、JSON のエスケープで書く。
      def content
        "紙面の候補:\n#{JSON.generate(@articles.map { |article| candidate(article) }).gsub('@', '\\u0040')}"
      end

      def candidate(article)
        { id: article.id, title: article.title.first(TITLE_LENGTH),
          sources: article.entries.sort_by(&:id).map { |entry| entry.source.name }.uniq.first(SOURCE_LIMIT),
          published_at: article.posted_at.in_time_zone(::Edition::TIME_ZONE).strftime("%Y-%m-%d %H:%M"),
          body: body_of(article) }
      end

      def body_of(article)
        (article.content&.longest_body || article.preview&.excerpt).to_s.squish.first(BODY_LENGTH)
      end
    end
  end
end
