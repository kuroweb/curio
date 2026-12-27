class Article
  module Translation
    class Prompt
      SYSTEM = Rails.root.join("app/services/article/translation/system_prompt.txt").read.freeze
      # 日本語の記事では、英数字の多いリリースノートでも、これを超える。
      MIN_KANA_RATIO = 0.05

      def self.available?(body)
        !japanese?(SourceText.new(body).translated_blocks.map(&:text).join)
      end

      def self.japanese?(text)
        text.scan(/[\p{Hiragana}\p{Katakana}]/).size >= text.scan(/\p{L}/).size * MIN_KANA_RATIO
      end

      def initialize(article)
        @source = SourceText.new(article.content.displayed_body)
      end

      def to_h
        { system: SYSTEM, content: }
      end

      # プロンプトを直したときに、版の書き換えを忘れないよう、中身から作る。
      def version
        Digest::SHA256.hexdigest(SYSTEM).first(12)
      end

      def draft(output)
        Draft.new(output, source: @source)
      end

      private

      # Claude Code は、tools を無効にしても「@パス」をファイルの中身に置き換えるので、JSON のエスケープで書く。
      def content
        lines = @source.blocks.filter_map do |block|
          { n: block.number, block.kind => block.plain_text } unless block.kind == :symbol
        end
        "本文:\n#{JSON.generate(lines).gsub('@', '\\u0040')}"
      end
    end
  end
end
