class Article
  module DetailedDigest
    # LLM の出力を検査し、保存できる形にする。
    class Draft
      POINT_COUNTS = (3..5)
      MAX_TERMS = 3
      # 指示した文字数を少し超えただけで捨てないよう、指示より長くする。
      MAX_LENGTHS = { point: 200, novelty: 200, term: 60, description: 120 }.freeze
      URL = %r{[a-z]://|(?<![a-z0-9])www\.}i

      def initialize(output)
        raise invalid("出力の形が違います") unless output.is_a?(Hash) && output.values_at(:points, :terms).all?(Array)

        points, novelty, terms = output.values_at(:points, :novelty, :terms)
        @points = points.map { |point| text_of(:point, point) }
        @novelty = novelty.presence && text_of(:novelty, novelty)
        @terms = terms.first(MAX_TERMS).map { |term| term_of(term) }
        validate_point_count
      end

      def to_h
        { points: @points, novelty: @novelty, terms: @terms }
      end

      private

      def invalid(message)
        ReadingAid::InvalidError.new(message)
      end

      def validate_point_count
        raise invalid("要点より詳しく書けることがありません") if @points.size < POINT_COUNTS.min
        raise invalid("箇条書きが多すぎます") if @points.size > POINT_COUNTS.max
      end

      def term_of(term)
        raise invalid("出力の形が違います") unless term.is_a?(Hash)

        { term: text_of(:term, term[:term]), description: text_of(:description, term[:description]) }
      end

      def text_of(name, value)
        raise invalid("文章がありません") unless value.is_a?(String) && value.present?

        text = value.squish
        raise invalid("文章が長すぎます") if text.length > MAX_LENGTHS.fetch(name)
        raise invalid("文章に使えない文字があります") if Edition::Layout::BROKEN_TEXT.match?(text)
        raise invalid("文章に URL があります") if URL.match?(text)

        text
      end
    end
  end
end
