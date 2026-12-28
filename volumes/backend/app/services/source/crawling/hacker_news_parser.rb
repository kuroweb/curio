class Source
  module Crawling
    class HackerNewsParser < Parser
      ITEM_URL = "https://news.ycombinator.com/item?id=".freeze

      private

      def entries
        hits = JSON.parse(@document.body.dup.force_encoding(Encoding::UTF_8).scrub).fetch("hits")
        raise TypeError unless hits.all? { |hit| hit["objectID"] && hit["created_at_i"].is_a?(Integer) }

        hits
      rescue JSON::ParserError, KeyError, NoMethodError, TypeError
        raise Error, "Hacker News の検索結果として読み取れませんでした"
      end

      def build_item(hit)
        title = hit["title"].to_s.delete("\u0000").squish.truncate(MAX_TITLE_LENGTH)
        return if title.empty?

        linked_url = absolute_url(hit["url"])
        url = linked_url || "#{ITEM_URL}#{hit['objectID']}"
        # リンクに添えた文は投稿者の紹介で、リンク先の記事の本文ではない。
        Item.new(identifier: "guid:#{hit['objectID']}", url:, normalized_url: normalize_url(url), title:,
                 **(linked_url ? { body: nil } : story_bodies(hit)), image_url: nil, **metadata(hit))
      end

      def metadata(hit)
        { published_at: Time.zone.at(hit["created_at_i"]),
          social_counts: social_counts("hacker_news_point", hit["points"]) }
      end

      # 最初の段落には <p> が付かない。
      def story_bodies(hit)
        html = hit["story_text"].to_s
        { body: text(html.gsub("<p>", "<br>")).presence,
          body_html: Article::Crawling::BodyHtml.parse(html, base: ITEM_URL) }
      end
    end
  end
end
