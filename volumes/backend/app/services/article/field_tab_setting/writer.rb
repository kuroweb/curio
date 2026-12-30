class Article
  module FieldTabSetting
    class Writer
      def self.call(...)
        new(...).call
      end

      def initialize(field_ids)
        @field_ids = field_ids
      end

      def call
        validate
        Field.update_all(["tab_position = array_position(ARRAY[?]::bigint[], id)", @field_ids]) # rubocop:disable Rails/SkipsModelValidations -- 検証はここで済ませる
      end

      private

      def validate
        valid = @field_ids.is_a?(Array) && @field_ids.all?(Integer) && @field_ids.uniq.size == @field_ids.size
        raise ArgumentError, "タブに出すタグを、重複のない ID の並びで指定してください" unless valid
        return if Field.where(id: @field_ids, excluded: false).count == @field_ids.size

        raise ArgumentError, "選んだタグに、除外したか、なくなったタグがあります"
      end
    end
  end
end
