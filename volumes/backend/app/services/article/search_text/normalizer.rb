class Article
  module SearchText
    class Normalizer
      NON_ASCII = /[^[:ascii:]]/
      ALPHANUMERICS = /[a-z0-9]+/

      def self.call(...)
        new(...).call
      end

      def initialize(text)
        @text = text
      end

      # pg_trgm の索引は3文字からしか効かないので、日本語は1文字を2つにし、2文字の言葉でも効かせる。
      # 英数字は、「ai」で「said」を拾わないよう、前に空白を入れて単語の先頭からだけ一致させる。
      def call
        @text.unicode_normalize(:nfkc).downcase.gsub(NON_ASCII, '\0\0').gsub(ALPHANUMERICS, ' \0')
      end
    end
  end
end
