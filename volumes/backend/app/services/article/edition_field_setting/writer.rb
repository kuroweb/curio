class Article
  module EditionFieldSetting
    class Writer
      MAX_NAME_LENGTH = DigestBatch::Output::MAX_FIELD_LENGTH
      MAX_NAMES = 10

      def self.call(...)
        new(...).call
      end

      def initialize(names)
        @names = names
      end

      def call
        ::EditionFieldSetting.upsert({ id: ::EditionFieldSetting::SINGLETON_ID, names: normalized_names }) # rubocop:disable Rails/SkipsModelValidations -- 検証はここで済ませる
      end

      private

      def normalized_names
        valid = @names.is_a?(Array) && @names.all?(String)
        raise ArgumentError, "重視する分野を、名前の並びで指定してください" unless valid

        names = @names.map(&:squish).reject(&:empty?).uniq { |name| Field.normalize(name) }
        validate_added(names - ::EditionFieldSetting.names, total: names.size)
        names
      end

      # 1つの文だった頃の指定は上限を超えていることがあるので、足すときだけ確かめ、残すことと外すことは妨げない。
      def validate_added(added, total:)
        if added.any? { |name| name.length > MAX_NAME_LENGTH }
          raise ArgumentError, "分野の名前は、1つ#{MAX_NAME_LENGTH}文字以内で入力してください"
        end
        raise ArgumentError, "重視する分野は#{MAX_NAMES}個まで指定できます" if added.any? && total > MAX_NAMES
      end
    end
  end
end
