class Article
  module DeepDive
    class Prompt
      ARTICLE_LIMIT = 8
      BODY_LENGTH = 10_000
      TOTAL_BODY_LENGTH = 40_000
      SYSTEM = Rails.root.join("app/services/article/deep_dive/system_prompt.txt").read.freeze

      PARAGRAPHS = { type: "array",
                     items: { type: "object",
                              properties: { text: { type: "string" },
                                            article_ids: { type: "array", items: { type: "integer" } } },
                              required: %w[text article_ids], additionalProperties: false } }.freeze
      DIFFERENCES = { type: "array",
                      items: { type: "object",
                               properties: { article_id: { type: "integer" }, text: { type: "string" } },
                               required: %w[article_id text], additionalProperties: false } }.freeze
      SCHEMA = { type: "object",
                 properties: { what_happened: PARAGRAPHS, what_changes: PARAGRAPHS, who_is_affected: PARAGRAPHS,
                               differences: DIFFERENCES },
                 required: %w[what_happened what_changes who_is_affected differences],
                 additionalProperties: false }.freeze

      def initialize(articles)
        @articles = articles.first(ARTICLE_LIMIT)
      end

      def to_h
        { system: SYSTEM, content:, schema: SCHEMA }
      end

      def article_ids
        @articles.map(&:id)
      end

      # プロンプトを直したときに、版の書き換えを忘れないよう、中身から作る。
      def version
        Digest::SHA256.hexdigest(SYSTEM + SCHEMA.to_json).first(12)
      end

      private

      # Claude Code は、tools を無効にしても「@パス」をファイルの中身に置き換えるので、JSON のエスケープで書く。
      def content
        "話題の記事:\n#{JSON.generate(@articles.map { |article| article_hash(article) }).gsub('@', '\\u0040')}"
      end

      def article_hash(article)
        body = article.content.longest_body
        { id: article.id, title: article.title,
          sources: article.entries.map { |entry| entry.source.name }.uniq,
          published_at: article.posted_at.in_time_zone(::Edition::TIME_ZONE).strftime("%Y-%m-%d %H:%M"),
          body: body.first(body_length), truncated: body.length > body_length }
      end

      def body_length
        [BODY_LENGTH, TOTAL_BODY_LENGTH / @articles.size].min
      end
    end
  end
end
