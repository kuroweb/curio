RSpec.describe Source::Opml::Importer do
  def import(*outlines)
    described_class.call("<opml><body>#{outlines.join}</body></opml>")
  end

  def outline(text: "a", url: "https://example.com/a", type: "rss")
    %(<outline type="#{type}" text="#{text}" xmlUrl="#{url}"/>)
  end

  it "1件ずつ登録したときと同じ値で、すぐに取得する予定で登録すること" do
    travel_to(now = Time.utc(2026, 1, 1))

    result = import(outline(text: " A ", url: "https://example.com/a#top"),
                    outline(text: "B", url: "http://example.com/b", type: "atom"),
                    outline(text: "C", url: "https://example.com/c", type: ""))

    expect(result).to eq(imported_count: 3, skipped: [])
    expect(Source.order(:id).pluck(:name, :url)).to eq([%w[A https://example.com/a], %w[B http://example.com/b],
                                                        %w[C https://example.com/c]])
    expect(Source.all).to all(have_attributes(fetch_method: "rss", enabled: true, fetch_interval_minutes: nil,
                                              read_article_pages: true, trending: false, next_fetch_at: now))
  end

  it "登録済みの URL、ファイルの中の重複、不正なフィードは理由を付けて飛ばし、残りを登録すること" do
    existing = create_source(name: "元の名前", url: "https://example.com/a")

    result = import(outline,
                    outline(text: "b", url: "https://example.com/b"),
                    outline(text: "bb", url: "https://example.com/b"),
                    outline(text: "", url: "https://example.com/c"),
                    outline(text: "d", url: "javascript:alert(1)"),
                    outline(text: "e", url: "https://example.com/e", type: "HTML+XPath"),
                    outline(text: "f", url: "https://example.com/f"),
                    outline(text: "g", url: "https://example.com/g", type: "rss+xpath"))

    expect(result).to eq(
      imported_count: 2,
      skipped: [
        { name: "a", url: "https://example.com/a", reason: "すでに登録されています" },
        { name: "bb", url: "https://example.com/b", reason: "すでに登録されています" },
        { name: "", url: "https://example.com/c", reason: "名前を入力してください" },
        { name: "d", url: "javascript:alert(1)", reason: "URL は http:// か https:// で始めてください" },
        { name: "e", url: "https://example.com/e", reason: "RSS か Atom のフィードではありません" },
        { name: "g", url: "https://example.com/g", reason: "RSS か Atom のフィードではありません" }
      ]
    )
    expect(Source.order(:id).pluck(:name)).to eq(%w[元の名前 b f])
    expect(existing.reload.name).to eq("元の名前")
  end

  it "同じファイルをもう一度取り込んでも、増えないこと" do
    import(outline)

    expect { expect(import(outline)[:imported_count]).to eq(0) }.not_to change(Source, :count)
  end
end
