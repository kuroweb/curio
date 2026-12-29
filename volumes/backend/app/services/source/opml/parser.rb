class Source
  module Opml
    # 入れ子のフォルダはたどるだけで、フィードの outline だけを上から順に取り出す。
    class Parser
      # nginx と Ingress が受ける本文は既定で1MBまで。JSON にすると、引用符や改行で最大2倍に増える。
      MAX_BYTES = 500.kilobytes
      MAX_FEEDS = 300

      Feed = Data.define(:name, :url, :type)

      def self.call(...)
        new(...).call
      end

      def initialize(opml)
        @opml = opml.to_s
      end

      def call
        raise ArgumentError, "OPML ファイルの中身がありません" if @opml.empty?
        raise ArgumentError, "OPML ファイルは#{MAX_BYTES / 1.kilobyte}KB以内にしてください" if @opml.bytesize > MAX_BYTES

        feeds = document.xpath("//outline[@xmlUrl]").map { |outline| build_feed(outline) }
        raise ArgumentError, "OPML ファイルにフィードが見つかりません" if feeds.empty?
        raise ArgumentError, "一度に取り込めるのは#{MAX_FEEDS}件までです（#{feeds.size}件ありました）" if feeds.size > MAX_FEEDS

        feeds
      end

      private

      # 実体の展開や外部の読み込みは文書型宣言でしか定義できず、OPML には要らないので、解析する前に断る。
      def document
        raise ArgumentError, "文書型宣言（DOCTYPE）のある OPML ファイルは取り込めません" if @opml.include?("<!DOCTYPE")

        # 壊れた箇所を補わせると、途中で切れた URL を登録してしまう。
        Nokogiri::XML(@opml, nil, "UTF-8") { |config| config.strict.nonet }
      rescue Nokogiri::XML::SyntaxError
        raise ArgumentError, "OPML ファイルの書式が壊れています"
      end

      def build_feed(outline)
        Feed.new(name: outline["text"].presence || outline["title"].to_s, url: outline["xmlUrl"], type: outline["type"])
      end
    end
  end
end
