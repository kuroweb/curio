# feedjira の url は、type のない rel="alternate" より先に書かれた rel="self" などを選ぶことがある。
Feedjira::Feed.add_common_feed_entry_element(:link, as: :alternate_url, value: :href, with: { rel: "alternate" })

Feedjira::Feed.add_common_feed_entry_element("hatena:bookmarkcount", as: :hatena_bookmark_count)

{
  "media:thumbnail": { media_thumbnail_url: :url },
  "media:content": { media_content_url: :url, media_content_type: :type, media_content_medium: :medium },
  enclosure: { enclosure_url: :url, enclosure_type: :type }
}.each do |element, attributes|
  attributes.each { |name, value| Feedjira::Feed.add_common_feed_entry_element(element, as: name, value:) }
end
