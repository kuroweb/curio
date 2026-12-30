class Article
  module DigestBatch
    # LLM が書いたタグの名前を、いまあるタグに揃える。
    class FieldRegistry
      LIMIT = 30
      MIN_ARTICLES = 2

      def self.call(...)
        new(...).call
      end

      def initialize(items)
        @names = items.flat_map(&:fields)
      end

      def call
        existing = Field.active.index_by(&:normalized_name)
        existing.merge(additions(existing).to_h { |key, name| [key, find_or_create(key, name)] })
      end

      private

      # 1つの記事にしか合わない名前や、記事に仕込まれた名前で一覧が増えないよう、2記事以上に付いた名前だけを足す。
      def additions(existing)
        room = [LIMIT - existing.size, 0].max
        excluded = Field.where(excluded: true).pluck(:normalized_name)
        shared_names.except(*existing.keys, *excluded).first(room).to_h { |key, names| [key, names.first] }
      end

      def shared_names
        groups = @names.group_by { |name| Field.normalize(name) }
        groups.select { |_, names| names.size >= MIN_ARTICLES }.sort_by { |_, names| -names.size }.to_h
      end

      # 使われなくなったタグも、新しいタグと同じ条件で戻す。
      def find_or_create(normalized_name, name)
        Field.create_with(name:).find_or_create_by!(normalized_name:)
      end
    end
  end
end
