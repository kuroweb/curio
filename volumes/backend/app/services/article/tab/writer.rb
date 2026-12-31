class Article
  module Tab
    class Writer
      MAX_NAME_LENGTH = 20
      BROKEN_TEXT = DigestBatch::Output::BROKEN_TEXT

      def self.call(...)
        new(...).call
      end

      def initialize(tabs)
        @tabs = tabs
      end

      def call
        raise ArgumentError, "タブを、出す順に並べて指定してください" unless @tabs.is_a?(Array)

        ids = validate_ids(@tabs.pluck(:id).compact, ArticleTab, "タブ")
        ArticleTab.transaction do
          ArticleTab.where.not(id: ids).destroy_all
          @tabs.each.with_index(1) { |tab, position| write(tab, position) }
        end
      end

      private

      def write(tab, position)
        ArticleTab.find_or_initialize_by(id: tab[:id]).update!(attributes_of(tab, position))
      end

      def attributes_of(tab, position)
        { name: normalize_name(tab[:name]), position:,
          field_ids: validate_ids(tab[:field_ids], Field.where(excluded: false), "タグ"),
          source_ids: validate_ids(tab[:source_ids], Source, "情報源") }
      end

      def normalize_name(value)
        name = value.to_s.squish
        raise ArgumentError, "タブの名前を入力してください" if name.empty?
        raise ArgumentError, "タブの名前は#{MAX_NAME_LENGTH}文字以内で入力してください" if name.length > MAX_NAME_LENGTH
        raise ArgumentError, "タブの名前に使えない文字があります" if BROKEN_TEXT.match?(name)

        name
      end

      def validate_ids(ids, records, label)
        valid = ids.is_a?(Array) && ids.all?(Integer) && ids.uniq.size == ids.size
        raise ArgumentError, "#{label}を、重複のない ID の並びで指定してください" unless valid
        return ids if records.where(id: ids).count == ids.size

        raise ArgumentError, "選んだ中に、なくなった#{label}があります。画面を開き直してください"
      end
    end
  end
end
