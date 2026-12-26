# feedjira の url は、type のない rel="alternate" より先に書かれた rel="self" などを選ぶことがある。
Feedjira::Feed.add_common_feed_entry_element(:link, as: :alternate_url, value: :href, with: { rel: "alternate" })
