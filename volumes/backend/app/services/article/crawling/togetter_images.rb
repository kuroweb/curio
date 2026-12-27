class Article
  module Crawling
    # Togetter は、画像の URL を script の一覧に短く書き、画像の要素には一覧の番号だけを書く。
    class TogetterImages
      LIST = /var usedImages = (\[.*?\]);/
      # 先頭の m は X のポストの写真を表す。ほかは、投稿者の写真や別のまとめのサムネイルである。
      PHOTO = /\Am([\w-]+\.\w+:\w+)\z/

      def self.call(...)
        new(...).call
      end

      def initialize(html)
        @html = html
      end

      def call
        images = @html.css(".list_photo img[data-s]")
        return if images.empty?

        list = photos
        images.each { |image| image["data-src"] = list[image["data-s"].to_i] }
      end

      private

      def photos
        script = @html.css("script").find { |node| node.text.match?(LIST) }
        JSON.parse(script ? script.text[LIST, 1] : "[]").map do |value|
          name = value.to_s[PHOTO, 1]
          "https://pbs.twimg.com/media/#{name}" if name
        end
      rescue JSON::ParserError
        []
      end
    end
  end
end
