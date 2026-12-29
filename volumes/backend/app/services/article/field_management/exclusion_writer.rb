class Article
  module FieldManagement
    # 分野を外すか、戻す。戻したときにまた出せるよう、外すときは記事に付けた記録を消さない。
    class ExclusionWriter
      def self.call(...)
        new(...).call
      end

      def initialize(field, excluded:)
        @field = field
        @excluded = excluded
      end

      def call
        Field.transaction do
          Field.lock_names
          @field.reload
          next if @field.excluded? == @excluded

          @field.update!(excluded_at: @excluded ? Time.current : nil)
          remove_from_full_articles unless @excluded
        end
      end

      private

      # 外している間に、別の分野が上限まで付いた記事がある。
      def remove_from_full_articles
        shown = ArticleField.where(field: Field.shown, article_id: @field.article_fields.select(:article_id))
        full = shown.group(:article_id).having("COUNT(*) > ?", DigestBatch::Output::MAX_FIELDS)
        @field.article_fields.where(article_id: full.select(:article_id)).delete_all
      end
    end
  end
end
