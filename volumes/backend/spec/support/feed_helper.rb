module FeedHelper
  PUBLIC_ADDRESS = "93.184.215.14".freeze

  def stub_resolver(addresses = {})
    allow(Resolv).to receive(:getaddresses) { |host| Array(addresses.fetch(host, PUBLIC_ADDRESS)) }
  end

  PROXY_ENDPOINT = Source::Crawling::Proxy::Endpoint.new(
    host: "proxy.example", port: 8080, username: "u", password: "p"
  )

  def stub_proxies(*endpoints)
    endpoints = [PROXY_ENDPOINT] if endpoints.empty?
    list = instance_double(Source::Crawling::Proxy::List, expire_soon: nil)
    allow(list).to receive(:sample) { |count| endpoints.first(count) }
    allow(Source::Crawling::Proxy::List).to receive(:instance).and_return(list)
    list
  end

  def create_source(attributes = {})
    Source.create!({ name: "情報源", url: "https://example.com/feed.xml", next_fetch_at: Time.current }.merge(attributes))
  end

  def create_article(*sources, **attributes)
    Article.create!({ title: "記事", first_seen_at: Time.current }.merge(attributes)).tap do |article|
      sources.each do |source|
        source.entries.create!(article:, identifier: "id:#{article.id}", url: "https://example.com/#{article.id}",
                               title: article.title, first_seen_at: article.first_seen_at)
      end
    end
  end

  def create_edition_topic(*articles, section: "main", issued_on: Edition.today)
    edition = Edition.create_with(status: :published).find_or_create_by!(issued_on:)
    attributes = { section:, position: edition.topics.count + 1, headline: "見出し", summary: "要約", reason: "理由" }
    edition.topics.create!(attributes).tap do |edition_topic|
      articles.each.with_index(1) do |article, position|
        edition.edition_articles.create!(article:, edition_topic:, position:)
      end
    end
  end

  # 相手サイトへの最短間隔を待たずに、続けて取得できるようにする。
  def open_sites
    Site.update_all(next_available_at: 1.second.ago, leased_until: nil) # rubocop:disable Rails/SkipsModelValidations
  end

  def rss(*items)
    body = items.map do |item|
      "<item>#{item.map { |name, value| "<#{name}>#{ERB::Util.html_escape(value)}</#{name}>" }.join}</item>"
    end
    %(<?xml version="1.0" encoding="UTF-8"?><rss version="2.0"><channel><title>t</title>#{body.join}</channel></rss>)
  end

  def rss_item(number, attributes = {})
    { guid: "id-#{number}", title: "記事#{number}", link: "https://example.com/#{number}",
      pubDate: "Mon, 01 Jun 2026 00:00:00 +0000", description: "<p>本文#{number}</p>" }.merge(attributes)
  end

  def x_post_embed(text)
    html = %(<blockquote class="twitter-tweet"><p lang="ja">#{text}</p>&mdash; 著者</blockquote>)
    { author_name: "著者", html: }.to_json
  end

  def hacker_news(*hits)
    { hits: }.to_json
  end

  def hacker_news_hit(number, attributes = {})
    { objectID: number.to_s, title: "投稿#{number}", url: "https://example.com/#{number}",
      created_at_i: Time.utc(2026, 6, 1).to_i - number }.merge(attributes)
  end
end

RSpec.configure { |config| config.include FeedHelper }
