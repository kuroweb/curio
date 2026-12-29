class Article
  module FieldManagement
    # 分野を別の分野にまとめ、元の分野を消す。
    class Merger
      def self.call(...)
        new(...).call
      end

      def initialize(field, into:)
        @field = field
        @into = into
      end

      def call
        raise ArgumentError, "同じ分野にはまとめられません" if @field == @into

        Field.transaction do
          Field.lock_names
          [@field, @into].each(&:reload)
          raise ArgumentError, "外した分野はまとめられません。先に戻してください" if @field.excluded? || @into.excluded?

          move_articles
          move_names
          @field.destroy!
          EditionFieldSetting::Renamer.call(from: @field.name, to: @into.name)
        end
      end

      private

      # 両方が付いた記事には、先にあったほうの順番で1つだけ残す。
      def move_articles
        links = ArticleField.where(field: @field).index_by(&:article_id)
        @into.article_fields.where(article_id: links.keys).find_each do |kept|
          link = links.fetch(kept.article_id)
          kept.update!(position: [kept.position, link.position].min)
          link.destroy!
        end
        @field.article_fields.update_all(field_id: @into.id) # rubocop:disable Rails/SkipsModelValidations -- 重なる記事は上で除いてある
      end

      # LLM が元の名前を書いても元に戻らないよう、元の名前をまとめた先の別名にする。
      def move_names
        @field.aliases.update_all(field_id: @into.id) # rubocop:disable Rails/SkipsModelValidations -- 検証する項目を変えない
        @into.aliases.create!(@field.slice(:name, :normalized_name))
      end
    end
  end
end
