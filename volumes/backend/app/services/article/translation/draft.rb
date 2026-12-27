class Article
  module Translation
    # LLM の出力を検査し、原文と同じ行の並びの訳文にする。
    class Draft
      LINE = /\A\[(\d+)\] ?(.*)\z/
      URL = %r{https?://[\w./?=&%#~+-]*[\w/]}
      ESCAPED_AT_SIGN = '\u0040'.freeze
      # 日本語訳は原文より短くなる。これより長い行には、原文にない文が足されている。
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
        { body: @source.blocks.map { |block| translated(block) }.join("\n") }
      end

      private

      def invalid(message)
        ReadingAid::InvalidError.new(message)
      end

      # コードは原文のものを使うので、LLM が返しても読み飛ばす。
      def parse(output)
        codes = @source.code_numbers
        in_code = false
        output.lines(chomp: true).compact_blank.filter_map do |line|
          number, text = LINE.match(line)&.captures
          in_code = codes.include?(number.to_i) if number
          next if in_code
          raise invalid("訳の行が原文と合いません") unless number

          [number.to_i, text.gsub(Edition::Layout::BROKEN_TEXT, "").strip]
        end
      end

      def validate_numbers(numbers)
        expected = @source.translated_blocks.map(&:number)
        raise invalid("訳していない行があります") if (expected - numbers).any?
        raise invalid("訳の行が原文と合いません") if numbers != expected
      end

      # Prompt が「@」を書き換えた \u0040 を、LLM が戻さずに返すことがある。原文に元からある行は、そのまま残す。
      def restore_at_signs(translations)
        escaped = @source.translated_blocks.select { |block| block.text.include?(ESCAPED_AT_SIGN) }.map(&:number)
        translations.to_h do |number, text|
          [number, escaped.include?(number) ? text : text.gsub(ESCAPED_AT_SIGN, "@")]
        end
      end

      def validate_translations
        @source.translated_blocks.each { |block| validate_block(block, @translations.fetch(block.number)) }
        raise invalid("原文にない URL があります") if added_urls.any?
        raise invalid("日本語になっていません") unless Prompt.japanese?(@translations.values.join)
      end

      def validate_block(block, text)
        raise invalid("訳していない行があります") if text.empty?
        raise invalid("表の列が原文と合いません") if block.table? && !same_columns?(block, text)
        raise invalid("原文にない文があります") if text.length > (block.text.length * MAX_LENGTH_RATIO) + LENGTH_MARGIN
      end

      def added_urls
        @translations.values.join("\n").scan(URL) - @source.blocks.map(&:text).join("\n").scan(URL)
      end

      def same_columns?(block, text)
        text.match?(/\A\|.*\|\z/) && text.scan(SourceText::SEPARATOR).size == block.column_count
      end

      # 見出しと箇条書きの記号は、LLM が落としても崩れないよう、原文のものを使う。
      def translated(block)
        return block.text unless block.kind == :text

        text = @translations.fetch(block.number)
        return text if block.table?

        pattern = block.mark_pattern
        pattern ? "#{block.text[pattern]}#{text.sub(pattern, '')}" : paragraph(text)
      end

      # 訳すと行の始まりが変わるので、行頭の \ は、訳文が印と見分けられないときに付け直す。余ると画面に出る。
      def paragraph(text)
        text.match?(Crawling::ReadableBlock::MARKUP_START) ? "\\#{text}" : text
      end
    end
  end
end
