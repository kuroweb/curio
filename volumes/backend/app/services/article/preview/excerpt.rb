class Article
  module Preview
    class Excerpt
      MAX_LENGTH = 200
      # 「Comments」「続きを読む」のような定型文だけの要約は、これより短い。
      MIN_LENGTH = 20
      # 結合文字を並べた長い1文字が来ても、処理と保存の量を抑える。
      MAX_CODE_POINTS = 1000

      def self.call(...)
        new(...).call
      end

      def initialize(text, title:)
        @text = text.to_s.squish
        @title = title
      end

      # 絵文字や結合文字の途中で切らないよう、見た目の1文字ずつ数える。
      def call
        return if @text.length < MIN_LENGTH || @text == @title

        characters = @text[0, MAX_CODE_POINTS].grapheme_clusters
        return @text if characters.size <= MAX_LENGTH && @text.length <= MAX_CODE_POINTS

        "#{characters.first(MAX_LENGTH - 1).join.rstrip}…"
      end
    end
  end
end
