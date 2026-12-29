class Article
  module Aggregation
    # 外した分野と、最近の記事にない分野も含めた、すべての分野。
    class ManagedFields
      def self.call
        new.call
      end

      def call
        active_ids = Field.active.ids.to_set
        article_counts = ArticleField.group(:field_id).count
        Field.order(:normalized_name).preload(:aliases).map do |field|
          { id: field.id, name: field.name, state: state_of(field, active_ids),
            article_count: article_counts.fetch(field.id, 0), aliases: field.aliases.map(&:name) }
        end
      end

      private

      def state_of(field, active_ids)
        return "excluded" if field.excluded?

        active_ids.include?(field.id) ? "active" : "inactive"
      end
    end
  end
end
