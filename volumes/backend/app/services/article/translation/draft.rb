class Article
  module Translation
    # LLM の出力を検査し、原文と同じ形の HTML にする。
    class Draft
      LINE = /\A\[(\d+)\] ?(.*)\z/
      URL = %r{https?://[\w./?=&%#~+-]*[\w/]}
      ESCAPED_AT_SIGN = '\u0040'.freeze
      # 日本語訳は原文より短くなる。これより長いブロックには、原文にない文が足されている。
      MAX_LENGTH_RATIO = 2
      LENGTH_MARGIN = 50

      def initialize(output, source:)
        @source = source
        pairs = parse(output.to_s)
        validate_numbers(pairs.map(&:first))
        @translations = restore_at_signs(pairs.to_h)
        validate_translations
      end

      def to_h
        @source.blocks.each { |block| MarkedText.new(@translations.fetch(block.number), block:).replace }
        { body: @source.fragment.to_html }
      end

      private

      def invalid(message)
        ReadingAid::InvalidError.new(message)
      end

      def parse(output)
        output.lines(chomp: true).compact_blank.map do |line|
          number, text = LINE.match(line)&.captures
          raise invalid("訳の行が原文と合いません") unless number

          [number.to_i, text.gsub(Edition::Layout::BROKEN_TEXT, "").strip]
        end
      end

      def validate_numbers(numbers)
        expected = @source.blocks.map(&:number)
        raise invalid("訳していない行があります") if (expected - numbers).any?
        raise invalid("訳の行が原文と合いません") if numbers != expected
      end

      # Prompt が「@」を書き換えた \u0040 を、LLM が戻さずに返すことがある。原文に元からあるブロックは、そのまま残す。
      def restore_at_signs(translations)
        escaped = @source.blocks.select { |block| block.text.include?(ESCAPED_AT_SIGN) }.map(&:number)
        translations.to_h do |number, text|
          [number, escaped.include?(number) ? text : text.gsub(ESCAPED_AT_SIGN, "@")]
        end
      end

      def validate_translations
        @source.blocks.each { |block| validate_block(block, @translations.fetch(block.number)) }
        raise invalid("原文にない URL があります") if added_urls.any?
        raise invalid("日本語になっていません") unless Prompt.japanese?(@translations.values.join)
      end

      def validate_block(block, text)
        raise invalid("訳していない行があります") if text.gsub(SourceText::MARK, "").blank?
        raise invalid("原文にない文があります") if text.length > (block.text.length * MAX_LENGTH_RATIO) + LENGTH_MARGIN
        raise invalid("リンクや太字の位置が原文と合いません") unless MarkedText.new(text, block:).valid?
      end

      def added_urls
        @translations.values.join("\n").scan(URL) - @source.blocks.map(&:text).join("\n").scan(URL)
      end
    end
  end
end
