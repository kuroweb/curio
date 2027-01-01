require "rspec/core"
require_relative "../support/feed_helper"

# SQL のログが続くと、失敗したときに例外が埋もれる。
Rails.logger.level = :info

data = Object.new.extend(FeedHelper)
first_seen_at = Time.zone.local(2026, 6, 1, 9)

source = data.create_source(name: "E2E の情報源")

topic_article = data.create_article(source, title: "紙面に載せる記事", first_seen_at:)
data.create_edition_topic(topic_article, section: "front", issued_on: first_seen_at.to_date)

data.create_article(source, title: "「あとで読む」に入れる記事", first_seen_at:)
