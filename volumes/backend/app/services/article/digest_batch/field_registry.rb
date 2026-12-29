class Article
  module DigestBatch
    # LLM が書いた分野の名前を、いまある分野に揃える。
    class FieldRegistry
      LIMIT = 30
      MIN_ARTICLES = 2
      # 外した分野は増え続けるので、LLM に渡す量を抑える。渡さなかった名前も、書かれたら捨てる。
      EXCLUDED_NAMES_LIMIT = 30

      def self.call(...)
        new(...).call
      end

      # LLM に渡す名前。
      def self.names
        excluded = Field.excluded.order(excluded_at: :desc, id: :desc).limit(EXCLUDED_NAMES_LIMIT)
        { field_names: Field.active.order(:id).pluck(:name), excluded_field_names: excluded.pluck(:name) }
      end

      def initialize(items)
        @names = items.map(&:fields)
      end

      # 書かれた名前を正規化したものごとに、付けてよい分野を返す。
      def call
        Field.transaction do
          Field.lock_names
          @targets = targets
          fields = active_fields.merge(additions)
          @targets.transform_values { |target| fields[target] }.compact
        end
      end

      private

      # 名前が指す分野。まだない分野は、最初に書かれたとおりの名前にする。
      def targets
        names = @names.flatten
        known = Field.named(names)
        names.group_by { |name| Field.normalize(name) }.to_h { |key, same| [key, known[key] || same.first] }
      end

      def active_fields
        @active_fields ||= Field.active.index_by(&:itself)
      end

      # 1つの記事にしか合わない名前や、記事に仕込まれた名前で一覧が増えないよう、2記事以上に付いた名前だけを足す。
      # 使われなくなった分野も、新しい分野と同じ条件で戻す。外した分野は戻さない。
      def additions
        room = [LIMIT - active_fields.size, 0].max
        counts = article_counts.select { |target, count| count >= MIN_ARTICLES && addable?(target) }
        counts.sort_by { |_, count| -count }.first(room).to_h { |target, _| [target, find_or_create(target)] }
      end

      # 前の名前といまの名前を1つの記事に付けても、1回と数える。
      def article_counts
        @names.flat_map { |names| names.map { |name| @targets.fetch(Field.normalize(name)) }.uniq }.tally
      end

      def addable?(target)
        target.is_a?(String) || !(active_fields.key?(target) || target.excluded?)
      end

      def find_or_create(target)
        target.is_a?(Field) ? target : Field.create!(name: target, normalized_name: Field.normalize(target))
      end
    end
  end
end
