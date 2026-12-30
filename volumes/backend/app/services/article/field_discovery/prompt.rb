class Article
  module FieldDiscovery
    class Prompt
      TITLE_LENGTH = 300
      TEXT = format(Rails.root.join("app/services/article/field_discovery/system_prompt.txt").read,
                    kind_words: Kind::WORDS.join("、")).freeze

      FIELD = { type: "object",
                properties: { name: { type: "string" }, article_ids: { type: "array", items: { type: "integer" } } },
                required: %w[name article_ids], additionalProperties: false }.freeze
      SCHEMA = { type: "object", properties: { fields: { type: "array", items: FIELD } },
                 required: %w[fields], additionalProperties: false }.freeze

      def initialize(articles, field_names:, excluded_field_names:)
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
        "いまある分野:\n#{json_of(@field_names)}\n除外した分野:\n#{json_of(@excluded_field_names)}\n" \
          "記事:\n#{json_of(@articles.map { |article| material(article) })}"
      end

      def json_of(value)
        JSON.generate(value).gsub("@", '\\u0040')
      end

      def material(article)
        { id: article.id, title: (article.digest.title || article.title).first(TITLE_LENGTH),
          summary: article.digest.summary }
      end
    end
  end
end
