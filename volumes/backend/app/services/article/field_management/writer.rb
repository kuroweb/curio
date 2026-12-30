class Article
  module FieldManagement
    class Writer
      MAX_NAME_LENGTH = DigestBatch::Output::MAX_FIELD_LENGTH

      def self.call(...)
        new(...).call
      end

      def initialize(field, attributes)
        @field = field
        @attributes = attributes.to_h.symbolize_keys
      end

      def call
        write_name if @field.new_record? || @attributes.key?(:name)
        write_excluded if @attributes.key?(:excluded)
        @field.save!
        @field
      end

      private

      def write_name
        name = @attributes[:name].to_s.squish
        raise ArgumentError, "分野の名前を入力してください" if name.empty?
        raise ArgumentError, "分野の名前は#{MAX_NAME_LENGTH}文字以内で入力してください" if name.length > MAX_NAME_LENGTH
        raise ArgumentError, "分野の名前に使えない文字があります" if DigestBatch::Output::BROKEN_TEXT.match?(name)
        raise ArgumentError, "「#{name}」は記事の種類の名前なので、分野には使えません" if Kind.name?(name)

        @field.assign_attributes(name:, normalized_name: Field.normalize(name))
      end

      def write_excluded
        raise ArgumentError, "除外するかどうかを指定してください" unless [true, false].include?(@attributes[:excluded])

        @field.excluded = @attributes[:excluded]
        @field.tab_position = nil if @field.excluded
      end
    end
  end
end
