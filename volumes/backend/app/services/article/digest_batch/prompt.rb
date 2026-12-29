class Article
  module DigestBatch
    class Prompt
      BODY_LENGTH = 2000
      TITLE_LENGTH = 300
      TEXT = Rails.root.join("app/services/article/digest_batch/system_prompt.txt").read.freeze

      NULLABLE_TEXT = { anyOf: [{ type: "string" }, { type: "null" }] }.freeze
      DIGEST = { type: "object",
                 properties: { id: { type: "integer" }, title: NULLABLE_TEXT, summary: NULLABLE_TEXT,
                               kind: { anyOf: [{ type: "string", enum: ArticleDigest.kinds.keys }, { type: "null" }] },
                               fields: { type: "array", items: { type: "string" } } },
                 required: %w[id title summary kind fields], additionalProperties: false }.freeze
      SCHEMA = { type: "object", properties: { digests: { type: "array", items: DIGEST } },
                 required: %w[digests], additionalProperties: false }.freeze

      def initialize(articles, field_names:, excluded_field_names: [])
        @articles = articles
        @field_names = field_names
        @excluded_field_names = excluded_field_names
      end

      def to_h
        { system: TEXT, content:, schema: SCHEMA }
      end

      # プロンプトを直したときに、版の書き換えを忘れないよう、中身から作る。
      def version
        Digest::SHA256.hexdigest(TEXT + SCHEMA.to_json).first(12)
      end

      private

      # Claude Code は、tools を無効にしても「@パス」をファイルの中身に置き換えるので、JSON のエスケープで書く。
      def content
        excluded = "外した分野:\n#{json_of(@excluded_field_names)}\n" if @excluded_field_names.any?
        "いまある分野:\n#{json_of(@field_names)}\n#{excluded}記事:\n#{json_of(@articles.map { |article| material(article) })}"
      end

      def json_of(value)
        JSON.generate(value).gsub("@", '\\u0040')
      end

      def material(article)
        { id: article.id, title: article.title.first(TITLE_LENGTH),
          body: article.longest_text&.squish&.first(BODY_LENGTH) }
      end
    end
  end
end
