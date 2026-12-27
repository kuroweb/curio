class Article
  module DetailedDigest
    class Prompt
      # これより短い本文は、詳しい要点より先に読み終わる。
      MIN_BODY_LENGTH = 500
      SYSTEM = Rails.root.join("app/services/article/detailed_digest/system_prompt.txt").read.freeze

      TERM = { type: "object", properties: { term: { type: "string" }, description: { type: "string" } },
               required: %w[term description], additionalProperties: false }.freeze
      SCHEMA = { type: "object",
                 properties: { points: { type: "array", items: { type: "string" } },
                               novelty: { anyOf: [{ type: "string" }, { type: "null" }] },
                               terms: { type: "array", items: TERM } },
                 required: %w[points novelty terms], additionalProperties: false }.freeze

      def self.available?(body)
        without_images(body).length >= MIN_BODY_LENGTH
      end

      def self.without_images(body)
        body.lines.grep_v(Crawling::ReadableBlock::IMAGE).join
      end

      def initialize(article)
        @article = article
      end

      def to_h
        { system: SYSTEM, content:, schema: SCHEMA }
      end

      # プロンプトを直したときに、版の書き換えを忘れないよう、中身から作る。
      def version
        Digest::SHA256.hexdigest(SYSTEM + SCHEMA.to_json).first(12)
      end

      def draft(output)
        Draft.new(output)
      end

      private

      # Claude Code は、tools を無効にしても「@パス」をファイルの中身に置き換えるので、JSON のエスケープで書く。
      def content
        material = { title: @article.title, body: self.class.without_images(@article.content.displayed_body),
                     truncated: @article.content.displayed_body_truncated? }
        "記事:\n#{JSON.generate(material).gsub('@', '\\u0040')}"
      end
    end
  end
end
