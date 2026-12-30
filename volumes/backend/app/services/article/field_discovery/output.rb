class Article
  module FieldDiscovery
    # LLM の出力を検査し、分野ごとの記事を、記事ごとの分野の名前に直す。
    class Output
      class InvalidError < StandardError; end

      Item = Data.define(:article_id, :fields)

      MAX_FIELDS = DigestBatch::Output::MAX_FIELDS
      MAX_FIELD_LENGTH = DigestBatch::Output::MAX_FIELD_LENGTH
      BROKEN_TEXT = DigestBatch::Output::BROKEN_TEXT

      attr_reader :items

      def initialize(output, article_ids:)
        @article_ids = article_ids
        fields = fields_of(output).select { |field| valid_name?(field[:name]) }
        @items = fields.flat_map { |field| field[:article_ids] }.uniq.map { |id| build_item(id, fields) }
      end

      private

      # 番号がおかしい出力は、ほかの記事と取り違えているおそれがあるので、全部捨てる。
      def fields_of(output)
        fields = output[:fields] if output.is_a?(Hash)
        raise InvalidError, "出力の形が違います" unless fields.is_a?(Array) && fields.all? { |field| valid_shape?(field) }
        raise InvalidError, "渡していない記事があります" if (fields.pluck(:article_ids).flatten - @article_ids).any?

        fields
      end

      def valid_shape?(field)
        field.is_a?(Hash) && field[:article_ids].is_a?(Array)
      end

      def valid_name?(name)
        name.is_a?(String) && name.present? && name.length <= MAX_FIELD_LENGTH && !BROKEN_TEXT.match?(name) &&
          !Kind.name?(name)
      end

      def build_item(article_id, fields)
        names = fields.select { |field| field[:article_ids].include?(article_id) }.map { |field| field[:name].squish }
        Item.new(article_id:, fields: names.uniq { |name| Field.normalize(name) }.first(MAX_FIELDS))
      end
    end
  end
end
