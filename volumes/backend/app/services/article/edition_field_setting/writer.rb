class Article
  module EditionFieldSetting
    class Writer
      MAX_LENGTH = 200

      def self.call(...)
        new(...).call
      end

      def initialize(fields)
        @fields = fields
      end

      def call
        ::EditionFieldSetting.upsert({ id: ::EditionFieldSetting::SINGLETON_ID, fields: normalized_fields }) # rubocop:disable Rails/SkipsModelValidations -- 検証はここで済ませる
      end

      private

      def normalized_fields
        raise ArgumentError, "重視する分野を文字で指定してください" unless @fields.is_a?(String)

        fields = @fields.squish
        raise ArgumentError, "重視する分野は#{MAX_LENGTH}文字以内で入力してください" if fields.length > MAX_LENGTH

        fields.presence
      end
    end
  end
end
