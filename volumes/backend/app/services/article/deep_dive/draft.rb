class Article
  module DeepDive
    # LLM の出力を検査し、保存できる形にする。
    class Draft
      class InvalidError < StandardError; end

      SECTIONS = %i[what_happened what_changes who_is_affected].freeze
      PARAGRAPH_LIMIT = 6
      # 指示した文字数を少し超えただけで捨てないよう、指示より長くする。
      MAX_LENGTH = 400
      URL = %r{[a-z]://|(?<![a-z0-9])www\.}i

      def initialize(output, article_ids:)
        raise InvalidError, "出力の形が違います" unless output.is_a?(Hash)

        @output = output
        @article_ids = article_ids
        @sections = SECTIONS.index_with { |name| paragraphs(name) }
        @differences = items(:differences).map { |item| difference(item) }
        validate_sections
        validate_differences
      end

      def to_h
        { **@sections, differences: @differences }
      end

      private

      def items(name)
        items = @output[name]
        raise InvalidError, "出力の形が違います" unless items.is_a?(Array) && items.all?(Hash)

        items
      end

      def paragraphs(name)
        items(name).map { |item| paragraph(item) }.uniq { |paragraph| paragraph[:text] }
      end

      def paragraph(item)
        ids = item[:article_ids]
        raise InvalidError, "もとになった記事のない段落があります" unless ids.is_a?(Array) && ids.any?

        { text: text_of(item), article_ids: ids.uniq.each { |id| validate_id(id) } }
      end

      def difference(item)
        { article_id: validate_id(item[:article_id]), text: text_of(item) }
      end

      def validate_id(id)
        raise InvalidError, "渡していない記事があります" unless @article_ids.include?(id)

        id
      end

      def text_of(item)
        raise InvalidError, "文章がありません" unless item[:text].is_a?(String) && item[:text].present?

        text = item[:text].squish
        raise InvalidError, "文章が長すぎます" if text.length > MAX_LENGTH
        raise InvalidError, "文章に使えない文字があります" if Edition::Layout::BROKEN_TEXT.match?(text)
        raise InvalidError, "文章に URL があります" if URL.match?(text)

        text
      end

      def validate_sections
        raise InvalidError, "要約より詳しく書けることがありません" if @sections[:what_happened].empty?
        raise InvalidError, "段落が多すぎます" if @sections.values.any? { |paragraphs| paragraphs.size > PARAGRAPH_LIMIT }
      end

      def validate_differences
        ids = @differences.pluck(:article_id)
        raise InvalidError, "同じ記事の違いが2つあります" if ids.uniq.size != ids.size
        raise InvalidError, "比べる記事がないのに、違いがあります" if ids.any? && @article_ids.one?
      end
    end
  end
end
