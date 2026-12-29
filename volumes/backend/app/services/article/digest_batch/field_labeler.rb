class Article
  module DigestBatch
    # LLM が書いた名前の分野を、記事に付ける。
    class FieldLabeler
      def self.call(...)
        new(...).call
      end

      def initialize(article, names, registered:)
        @article = article
        @names = names.map { |name| Field.normalize(name) } & registered.keys
      end

      # 外した分野は、戻したときにまた出せるよう、上限に数えずに後ろに残す。
      def call
        Field.lock_names_shared
        excluded, shown = @article.article_fields.preload(:field).map(&:field).partition(&:excluded?)
        fields = (named_fields | shown).first(Output::MAX_FIELDS) + excluded
        ArticleField.where(article: @article).delete_all
        fields.each.with_index(1) { |field, position| ArticleField.create!(article: @article, field:, position:) }
      end

      private

      # 名前を揃えたあとに、利用者が分野をまとめたり外したりしていることがあるので、引き直す。
      def named_fields
        Field.named(@names).values_at(*@names).compact.reject(&:excluded?)
      end
    end
  end
end
