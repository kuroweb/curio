class Article
  module Aggregation
    # 除外したタグと、LLM に渡さないタグも含めた、すべてのタグ。
    class ManagedFields
      def self.call
        new.call
      end

      def call
        active_ids = Field.active.ids.to_set
        article_counts = ArticleField.group(:field_id).count
        Field.order(:normalized_name).map do |field|
          { id: field.id, name: field.name, active: active_ids.include?(field.id),
            excluded: field.excluded, article_count: article_counts.fetch(field.id, 0) }
        end
      end
    end
  end
end
