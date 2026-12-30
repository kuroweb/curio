class Article
  module DigestBatch
    # LLM の出力を検査する。使えない要点だけを除き、ほかの記事の要点は使う。
    class Output
      class InvalidError < StandardError; end

      Item = Data.define(:article_id, :title, :summary, :kind, :fields)

      # 指示した文字数を少し超えただけで捨てないよう、指示より長くする。
      MAX_LENGTHS = { title: 150, summary: 160 }.freeze
      MAX_FIELDS = 2
      MAX_FIELD_LENGTH = 20
      BROKEN_TEXT = Edition::Layout::BROKEN_TEXT
      KANA = /[\p{Hiragana}\p{Katakana}]/

      attr_reader :items, :rejected_ids

      def initialize(output, articles:)
        @articles = articles.index_by(&:id)
        digests = digests_of(output).map { |digest| drop_unused(digest) }
        valid, invalid = digests.partition { |digest| valid?(digest) }
        @items = valid.map { |digest| build_item(digest) }
        @rejected_ids = invalid.pluck(:id) + (@articles.keys - digests.pluck(:id))
      end

      private

      # 番号がおかしい出力は、ほかの記事の要点と取り違えているおそれがあるので、全部捨てる。
      def digests_of(output)
        digests = output[:digests] if output.is_a?(Hash)
        raise InvalidError, "出力の形が違います" unless digests.is_a?(Array) && digests.all?(Hash)

        ids = digests.pluck(:id)
        raise InvalidError, "渡していない記事があります" if (ids - @articles.keys).any?
        raise InvalidError, "同じ記事が2回あります" if ids.uniq.size != ids.size

        digests
      end

      # 要点を書き終えた記事では、ラベルだけを使う。題名しか渡していない記事の要点は、推測で書かれている。日本語の題名は、訳ではなく言い換えが返ることがある。
      def drop_unused(digest)
        article = @articles.fetch(digest[:id])
        return digest.merge(title: nil, summary: nil) if article.digest&.finished_at

        digest = digest.merge(title: nil) if KANA.match?(article.title)
        article.longest_text ? digest : digest.merge(summary: nil)
      end

      def valid?(digest)
        title, summary = digest.values_at(:title, :summary)
        (title.nil? || valid_text?(:title, title)) &&
          (summary.nil? || (valid_text?(:summary, summary) && KANA.match?(summary)))
      end

      def valid_text?(name, text)
        text.is_a?(String) && text.present? && text.length <= MAX_LENGTHS.fetch(name) && !BROKEN_TEXT.match?(text)
      end

      def build_item(digest)
        title = digest[:title]&.strip
        title = nil if title == @articles.fetch(digest[:id]).title
        Item.new(article_id: digest[:id], title:, summary: digest[:summary]&.strip, **labels_of(digest))
      end

      # ラベルが使えなくても、要点は使う。
      def labels_of(digest)
        kind = digest[:kind] if Kind::KEYS.include?(digest[:kind])
        names = Array(digest[:fields]).select { |name| valid_field?(name) }.map(&:squish)
        { kind:, fields: names.uniq { |name| Field.normalize(name) }.first(MAX_FIELDS) }
      end

      def valid_field?(name)
        name.is_a?(String) && name.present? && name.length <= MAX_FIELD_LENGTH && !BROKEN_TEXT.match?(name) &&
          !Kind.name?(name)
      end
    end
  end
end
