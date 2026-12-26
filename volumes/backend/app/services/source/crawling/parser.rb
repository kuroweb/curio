class Source
  module Crawling
    class Parser
      MAX_ITEMS = 300
      MAX_TITLE_LENGTH = 500
      MAX_URL_LENGTH = 2000
      MAX_IDENTIFIER_LENGTH = 500
      PUBLISHED_YEARS = (1970..2100)
      TRACKING_PARAMETER = /\A(utm_\w+|fbclid|gclid)(=|\z)/i
      BLOCK_ELEMENTS = "p, br, div, li, dt, dd, h1, h2, h3, h4, h5, h6, tr, td, th, pre, blockquote".freeze
      IMAGE_EXTENSION = /\.(jpe?g|png|gif|webp)(\?|\z)/i
      FEED_PARSERS = (Feedjira.parsers - [Feedjira::Parser::JSONFeed]).freeze

      Item = Data.define(:identifier, :url, :normalized_url, :title, :body, :image_url, :published_at)

      def self.call(...)
        new(...).call
      end

      def initialize(document)
        @document = document
      end

      def call
        newest(feed_entries.filter_map { |entry| build_item(entry) }.uniq(&:identifier)).first(MAX_ITEMS)
      end

      private

      def feed_entries
        parser = FEED_PARSERS.find { |candidate| candidate.able_to_parse?(@document.body) }
        raise Error, "RSS か Atom として読み取れませんでした" unless parser

        xml_errors = []
        entries = parser.parse(@document.body) { |message| xml_errors << message }.entries
        raise Error, "RSS か Atom の書式が壊れています" if entries.empty? && xml_errors.any?

        entries
      end

      # 並びの決まりはないので、日付が揃っているときだけ新しい順にしてから上限で切る。
      def newest(items)
        return items unless items.all?(&:published_at)

        items.sort_by.with_index { |item, index| [-item.published_at.to_f, index] }
      end

      def build_item(entry)
        url = entry_url(entry)
        body = text(entry.content.presence || entry.summary).presence
        title = title(entry, body, url)
        return unless title

        normalized_url = normalize_url(url)
        identifier = identifier(entry.entry_id.presence, normalized_url, title, body)
        Item.new(identifier:, url:, normalized_url:, title:, body:, image_url: image_url(entry),
                 published_at: published_at(entry))
      end

      def entry_url(entry)
        absolute_url(entry.try(:alternate_url) || entry.url)
      end

      def title(entry, body, url)
        (text(entry.title).presence || body || url)&.truncate(MAX_TITLE_LENGTH)
      end

      def text(html)
        fragment = Nokogiri::HTML5.fragment(html.to_s.scrub.delete("\u0000"))
        fragment.css("script, style").remove
        fragment.css(BLOCK_ELEMENTS).each { |node| node.add_next_sibling(Nokogiri::XML::Text.new("\n", fragment.document)) }
        fragment.text.squish
      rescue ArgumentError
        # 入れ子が深すぎる HTML は Nokogiri が解析を断る。
        html.gsub(/<[^>]*>/, " ").squish
      end

      def absolute_url(value)
        return if value.blank?

        uri = Addressable::URI.join(@document.url, value.strip)
        url = uri.normalize.to_s
        url if %w[http https].include?(uri.normalized_scheme) && uri.host.present? && url.length <= MAX_URL_LENGTH
      rescue Addressable::URI::InvalidURIError
        nil
      end

      def normalize_url(url)
        return if url.nil?

        uri = Addressable::URI.parse(url)
        parameters = uri.query.to_s.split("&").grep_v(TRACKING_PARAMETER)
        uri.query = parameters.join("&").presence
        uri.to_s
      end

      def identifier(guid, normalized_url, title, body)
        return "hash:#{Digest::SHA256.hexdigest([title, body].join("\n"))}" unless guid || normalized_url

        value = guid ? "guid:#{guid.scrub.delete("\u0000")}" : "url:#{normalized_url}"
        value.length > MAX_IDENTIFIER_LENGTH ? "#{value[/\A\w+:/]}#{Digest::SHA256.hexdigest(value)}" : value
      end

      # 音声や動画のファイルが、同じ要素で示されることがある。
      def image_url(entry)
        media_types = [entry.media_content_medium, entry.media_content_type]
        absolute_url(entry.media_thumbnail_url) ||
          image_file_url(entry.media_content_url, media_types) ||
          image_file_url(entry.enclosure_url, [entry.enclosure_type])
      end

      def image_file_url(value, types)
        url = absolute_url(value)
        # Zenn は、画像の enclosure に type="false" を付ける。
        types = types.compact.grep(%r{\Aimage\z|/})
        url if types.any? { |type| type.start_with?("image") } || (types.empty? && url&.match?(IMAGE_EXTENSION))
      end

      def published_at(entry)
        entry.published if entry.published && PUBLISHED_YEARS.cover?(entry.published.year)
      end
    end
  end
end
