class Article
  module DigestBatch
    # LLM の出力を検査する。使えない要点だけを除き、ほかの記事の要点は使う。
    class Output
      class InvalidError < StandardError; end

      Item = Data.define(:article_id, :title, :summary)

      # 指示した文字数を少し超えただけで捨てないよう、指示より長くする。
      MAX_LENGTHS = { title: 150, summary: 160 }.freeze
      BROKEN_TEXT = Edition::Layout::BROKEN_TEXT
      KANA = /[\p{Hiragana}\p{Katakana}]/

      attr_reader :items, :rejected_ids

      def initialize(output, articles:)
        @titles = articles.to_h { |article| [article.id, article.title] }
        digests = digests_of(output)
        valid, invalid = digests.partition { |digest| valid?(digest) }
        @items = valid.map { |digest| build_item(digest) }
        @rejected_ids = invalid.pluck(:id) + (@titles.keys - digests.pluck(:id))
      end

      private

      # 番号がおかしい出力は、ほかの記事の要点と取り違えているおそれがあるので、全部捨てる。
      def digests_of(output)
        digests = output[:digests] if output.is_a?(Hash)
        raise InvalidError, "出力の形が違います" unless digests.is_a?(Array) && digests.all?(Hash)

        ids = digests.pluck(:id)
        raise InvalidError, "渡していない記事があります" if (ids - @titles.keys).any?
        raise InvalidError, "同じ記事が2回あります" if ids.uniq.size != ids.size

        digests
      end

      def valid?(digest)
        title, summary = digest.values_at(:title, :summary)
        return title.nil? if summary.nil?

        valid_text?(:summary, summary) && KANA.match?(summary) && (title.nil? || valid_text?(:title, title))
      end

      def valid_text?(name, text)
        text.is_a?(String) && text.present? && text.length <= MAX_LENGTHS.fetch(name) && !BROKEN_TEXT.match?(text)
      end

      def build_item(digest)
        title = digest[:title]&.strip
        title = nil if title == @titles.fetch(digest[:id])
        Item.new(article_id: digest[:id], title:, summary: digest[:summary]&.strip)
      end
    end
  end
end
