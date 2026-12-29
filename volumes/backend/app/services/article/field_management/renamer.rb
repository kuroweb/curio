class Article
  module FieldManagement
    class Renamer
      MAX_NAME_LENGTH = DigestBatch::Output::MAX_FIELD_LENGTH
      BROKEN_TEXT = DigestBatch::Output::BROKEN_TEXT

      def self.call(...)
        new(...).call
      end

      def initialize(field, name)
        @field = field
        @name = name.to_s.squish
        @normalized_name = Field.normalize(@name)
      end

      def call
        validate_name
        Field.transaction do
          Field.lock_names
          @field.reload
          validate_field
          rename unless @field.name == @name
        end
      end

      private

      def validate_name
        raise ArgumentError, "分野の名前を入力してください" if @name.empty?
        raise ArgumentError, "分野の名前は#{MAX_NAME_LENGTH}文字以内で入力してください" if @name.length > MAX_NAME_LENGTH
        raise ArgumentError, "分野の名前に使えない文字があります" if BROKEN_TEXT.match?(@name)
      end

      def validate_field
        raise ArgumentError, "外した分野の名前は変えられません。先に戻してください" if @field.excluded?

        same = Field.where.not(id: @field.id).find_by(normalized_name: @normalized_name)
        return unless same

        raise ArgumentError, "「#{same.name}」は外した分野にあります。先に戻してください" if same.excluded?

        raise ArgumentError, "「#{same.name}」はすでにあります。1つにするには、まとめてください"
      end

      # LLM が前の名前を書いても元に戻らないよう、前の名前をこの分野の別名にする。
      def rename
        previous = @field.slice(:name, :normalized_name)
        # ほかの分野の別名だった名前でも、利用者があとから付けたほうに従う。
        FieldAlias.where(normalized_name: @normalized_name).delete_all
        @field.update!(name: @name, normalized_name: @normalized_name)
        @field.aliases.create!(previous) unless previous[:normalized_name] == @normalized_name
        EditionFieldSetting::Renamer.call(from: previous[:name], to: @name)
      end
    end
  end
end
