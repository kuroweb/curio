class Source
  module Crawling
    class RssParser < Parser
      IMAGE_EXTENSION = /\.(jpe?g|png|gif|webp)(\?|\z)/i
      FEED_PARSERS = (Feedjira.parsers - [Feedjira::Parser::JSONFeed]).freeze

      private

      def entries
        parser = FEED_PARSERS.find { |candidate| candidate.able_to_parse?(@document.body) }
        raise Error, "RSS か Atom として読み取れませんでした" unless parser

        xml_errors = []
        feed_entries = parser.parse(@document.body) { |message| xml_errors << message }.entries
        raise Error, "RSS か Atom の書式が壊れています" if feed_entries.empty? && xml_errors.any?

        feed_entries
      end

      def build_item(entry)
        url = entry_url(entry)
        html = entry.content.presence || entry.summary
        body = text(html).presence
        title = title(entry, body, url)
        return unless title

        normalized_url = normalize_url(url)
        identifier = identifier(entry.entry_id.presence, normalized_url, title, body)
        Item.new(identifier:, url:, normalized_url:, title:, body:, body_html: body_html(html, body, url),
                 **metadata(entry))
      end

      def metadata(entry)
        { image_url: image_url(entry), published_at: published_at(entry),
          social_counts: social_counts("hatena_bookmark", entry.hatena_bookmark_count) }
      end

      # 短いものは要約のことが多く、本文と見分けられない。
      def body_html(html, body, url)
        return if body.nil? || body.length < ArticlePreview::MIN_BODY_LENGTH

        Article::Crawling::BodyHtml.parse(html, base: url || @document.url)
      end

      def entry_url(entry)
        absolute_url(entry.try(:alternate_url) || entry.url)
      end

      def title(entry, body, url)
        (text(entry.title).presence || body || url)&.truncate(MAX_TITLE_LENGTH)
      end

      def identifier(guid, normalized_url, title, body)
        return "hash:#{Digest::SHA256.hexdigest([title, body].join("\n"))}" unless guid || normalized_url

        guid ? shorten_identifier("guid:#{guid.scrub.delete("\u0000")}") : url_identifier(normalized_url)
      end

      # 音声や動画のファイルが、同じ要素で示されることがある。
      def image_url(entry)
        media_types = [entry.media_content_medium, entry.media_content_type]
        ImageUrl.call(entry.media_thumbnail_url, base: @document.url) ||
          image_file_url(entry.media_content_url, media_types) ||
          image_file_url(entry.enclosure_url, [entry.enclosure_type])
      end

      def image_file_url(value, types)
        url = ImageUrl.call(value, base: @document.url)
        # Zenn は、画像の enclosure に type="false" を付ける。
        types = types.compact.grep(%r{\Aimage\z|/})
        url if types.any? { |type| type.start_with?("image") } || (types.empty? && url&.match?(IMAGE_EXTENSION))
      end

      def published_at(entry)
        entry.published if entry.published && PublishedDate::YEARS.cover?(entry.published.year)
      end
    end
  end
end
