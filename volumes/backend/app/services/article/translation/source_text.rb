class Article
  module Translation
    # 1行に1ブロックを書いた本文を、訳す行と、そのまま残すコードと画像に分ける。
    class SourceText
      Block = Data.define(:number, :kind, :text) do
        def mark_pattern
          MARKS.find { |pattern| pattern.match?(text) }
        end

        # 段落の行頭の \ は、画面のための書式なので、LLM には渡さない。
        def plain_text
          kind == :text ? text.sub(ESCAPE, "") : text
        end

        def table?
          text.start_with?("|")
        end

        def column_count
          text.scan(SEPARATOR).size
        end
      end

      FENCE = /\A`{3,}\z/
      MARKS = [/\A\#{1,6} /, /\A *- /, /\A *\d+\. /, /\A: /].freeze
      ESCAPE = /\A\\(?=[-#\d|`\\!:])/
      SEPARATOR = /(?<!\\)\|/

      attr_reader :blocks

      def initialize(body)
        @blocks = split(body.lines(chomp: true)).map.with_index(1) do |(kind, text), number|
          Block.new(number:, kind:, text:)
        end
      end

      def translated_blocks
        blocks.select { |block| block.kind == :text }
      end

      def code_numbers
        blocks.select { |block| block.kind == :code }.map(&:number)
      end

      private

      def split(lines)
        found = []
        found << (code(lines) || line(lines.shift)) until lines.empty?
        found
      end

      # 本文が上限で切れると、囲みが終わらないことがある。
      def code(lines)
        return unless FENCE.match?(lines.first)

        last = lines.drop(1).index(lines.first)
        [:code, lines.shift(last ? last + 2 : lines.size).join("\n")]
      end

      def line(text)
        [text.match?(/\p{L}/) && !text.match?(Crawling::ReadableBlock::IMAGE) ? :text : :symbol, text]
      end
    end
  end
end
