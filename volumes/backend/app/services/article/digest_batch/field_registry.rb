class Article
  module DigestBatch
    # LLM が書いた分野の名前を、いまある分野に揃える。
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
        existing = Field.all.index_by(&:normalized_name)
        added = additions(existing).to_h { |key, name| [key, Field.create!(name:, normalized_name: key)] }
        existing.merge(added)
      end

      private

      # 1つの記事にしか合わない名前や、記事に仕込まれた名前で一覧が増えないよう、2記事以上に付いた名前だけを足す。
      def additions(existing)
        groups = @names.group_by { |name| Field.normalize(name) }.except(*existing.keys)
        shared = groups.select { |_, names| names.size >= MIN_ARTICLES }.sort_by { |_, names| -names.size }
        shared.first(room).to_h { |key, names| [key, names.first] }
      end

      def room
        [LIMIT - Field.active.count, 0].max
      end
    end
  end
end
