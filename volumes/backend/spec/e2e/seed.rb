require "rspec/core"
require_relative "../support/feed_helper"
require_relative "../support/field_helper"

# SQL のログが続くと、失敗したときに例外が埋もれる。
Rails.logger.level = :info

data = Object.new.extend(FeedHelper, FieldHelper)
first_seen_at = Time.zone.local(2026, 6, 3, 9)
latest_issued_on = first_seen_at.to_date

source = data.create_source(name: "E2E の情報源")

# 一覧は50件ずつ出すので、続きの読み込みには51件以上が要る。
older_articles = Array.new(60) do |index|
  data.create_article(source, title: "前からある記事 #{index + 1}", first_seen_at: first_seen_at - (index + 1).hours,
                              read_at: (first_seen_at if index.even?))
end
data.create_article(source, title: "読み進めた先の記事", first_seen_at: first_seen_at - 30.days)

older_articles.first(3).each.with_index do |article, index|
  data.create_edition_topic(article, section: "front", issued_on: latest_issued_on - index)
end
%w[desktop mobile].each do |project|
  article = data.create_article(source, title: "話題から開く記事（#{project}）", first_seen_at:)
  ArticleContent.create!(article:, body_html: "<p>話題から開いた記事の本文</p>")
  data.create_edition_topic(article, issued_on: latest_issued_on).update!(headline: "開く話題（#{project}）")
end

translated_article = data.create_article(source, title: "日本語訳のある記事", first_seen_at:)
original_body = "<p>#{'This is the original text. ' * 20}</p>"
ArticleContent.create!(article: translated_article, body_html: original_body)
{ translation: { body: "<p>日本語に訳した本文</p>" },
  detailed_digest: { points: ["詳しい要点の1つ目"] } }.each do |kind, content|
  translated_article.reading_aids.create!(kind:, content:, source_digest: ArticleReadingAid.digest_of(original_body),
                                          started_at: first_seen_at, finished_at: first_seen_at)
end

data.create_article(source, title: "既読と未読を切り替える記事", first_seen_at:)
data.create_article(source, title: "「あとで読む」に入れる記事", first_seen_at:)

tab_source = data.create_source(name: "タブに選ぶ情報源", url: "https://example.com/tab.xml")
data.create_article(tab_source, title: "情報源でタブに入る記事", first_seen_at:)
data.create_field("タブに選ぶタグ", data.create_article(source, title: "タグでタブに入る記事", first_seen_at:))

deleted_source = data.create_source(name: "削除する情報源", url: "https://example.com/deleted.xml")
2.times { |index| data.create_article(deleted_source, title: "情報源と消える記事 #{index + 1}", first_seen_at:) }

data.create_article(source, title: "除外するサイトの記事", first_seen_at:,
                            normalized_url: "https://excluded.example.com/1")

Article.find_each { |article| Article::SearchText::Writer.call(article) }
