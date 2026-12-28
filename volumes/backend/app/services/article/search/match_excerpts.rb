class Article
  module Search
    # 一覧に出す文章には検索の言葉がない記事で、どこに合ったのかが分かるように、本文から前後を抜き出す。
    class MatchExcerpts
      LENGTH = 100
      LEAD_LENGTH = 30

      def self.call(...)
        new(...).call
      end

      def initialize(articles, words)
        @articles = articles
        @words = words
      end

      def call
        return {} if @words.empty?

        hidden_words = @articles.index_with { |article| hidden_word(article) }.compact
        bodies = ArticleContent.where(article: hidden_words.keys).pluck(:article_id, :body).to_h
        hidden_words.to_h { |article, word| [article.id, excerpt(article, bodies[article.id], word)] }
      end

      private

      def hidden_word(article)
        digest = article.digest
        shown = [article.title, digest&.title, digest&.summary || article.preview&.excerpt].compact.join("\n")
        normalized = SearchText::Normalizer.call(shown)
        @words.find { |word| normalized.exclude?(word) }
      end

      def excerpt(article, body, word)
        cut(body, word) || cut(article.preview&.excerpt, word)
      end

      def cut(text, word)
        text = text.to_s.squish
        position = position_of(word, text)
        return unless position

        from = head_of(text, position)
        "#{'…' if from.positive?}#{text[from, LENGTH].lstrip}#{'…' if from + LENGTH < text.length}"
      end

      # 検索の言葉は空白をまたがないので、空白で区切った範囲ごとに探す。本文の全体で探し直すと、長い本文では遅い。
      def position_of(word, text)
        text.each_line(" ").inject(0) do |offset, part|
          index = SearchText::Normalizer.call(part).index(word)
          return offset + original_index(part, index) if index

          offset + part.length
        end
        nil
      end

      # 正規化すると文字数が変わるので、元の文章での位置を、先頭からの長さで探し直す。
      def original_index(part, index)
        (1..part.length).bsearch { |size| SearchText::Normalizer.call(part[0, size]).length > index } - 1
      end

      # 単語の途中で切ると、残りが別の単語の先頭に見え、検索の言葉に合ったように印が付くことがある。
      def head_of(text, position)
        from = [position - LEAD_LENGTH, 0].max
        from += 1 while from.positive? && from < position && text[from - 1, 2].match?(/\A[a-z0-9]{2}\z/i)
        from
      end
    end
  end
end
