RSpec.describe Article::Crawling::SyncPreviewJob do
  let(:now) { Time.utc(2026, 6, 1) }
  let(:source) { create_source }
  let(:article) { create_article(source) }
  let(:preview) { ArticlePreview.create!(article:, attempt_count: 1, next_fetch_at: now + 1.hour) }
  let(:image_url) { "https://example.com/og.png" }
  let(:html) { %(<meta property="og:image" content="#{image_url}"><article><p>#{'本文' * 30}</p></article>) }

  before do
    stub_resolver
    stub_proxies
    travel_to(now)
  end

  def stub_page(response = { body: html, headers: { "Content-Type" => "text/html" } })
    stub_request(:get, article.url).to_return(response)
  end

  it "記事のページから冒頭の文章と画像の URL を補い、次に画像を取って縮小すること" do
    stub_page
    stub_request(:get, image_url).to_return(body: png)

    described_class.perform_now(preview.id)
    expect(preview.reload).to have_attributes(excerpt: "本文" * 30, image_url:, page_read_at: now, attempt_count: 0,
                                              next_fetch_at: now)

    open_sites
    2.times { described_class.perform_now(preview.id) && open_sites }
    expect(preview.reload).to have_attributes(next_fetch_at: nil, last_error: nil)
    expect(ArticleThumbnail.sole).to have_attributes(article:, original_digest: Digest::SHA256.hexdigest(png))
    expect(a_request(:get, article.url)).to have_been_made.once
  end

  it "RSS から作った冒頭の文章と画像の URL を、記事のページのもので書き換えないこと" do
    preview.update!(excerpt: "RSS の冒頭")
    stub_page

    described_class.perform_now(preview.id)

    expect(preview.reload).to have_attributes(excerpt: "RSS の冒頭", image_url:)
  end

  it "冒頭の文章と画像の URL が RSS にあれば、記事のページを読まないこと" do
    preview.update!(excerpt: "冒頭", image_url:)
    stub_request(:get, image_url).to_return(body: png)

    described_class.perform_now(preview.id)

    expect(ArticleThumbnail.count).to eq(1)
    expect(a_request(:get, article.url)).not_to have_been_made
  end

  it "取れなければ理由だけを残し、情報源の取得の状況を変えないこと" do
    stub_page(status: 404)

    expect { described_class.perform_now(preview.id) }.not_to(change { source.reload.attributes })
    expect(preview.reload).to have_attributes(last_error: /HTTP 404/, next_fetch_at: now + 1.hour, page_read_at: nil)
  end

  it "最後の回でも記事のページを取れなければ、RSS が示した画像だけを取ること" do
    preview.update!(image_url:, attempt_count: 2, next_fetch_at: nil)
    stub_page(status: 403)
    stub_request(:get, image_url).to_return(body: png)

    described_class.perform_now(preview.id)
    expect(preview.reload).to have_attributes(last_error: /HTTP 403/, page_read_at: now, attempt_count: 0,
                                              next_fetch_at: now)

    open_sites
    described_class.perform_now(preview.id)
    expect(ArticleThumbnail.sole.article).to eq(article)
  end

  it "プロキシを使えなければ、試した回数に数えずに、10分後に取り直すこと" do
    allow(Source::Crawling::Proxy::List.instance).to receive(:sample)
      .and_raise(Source::Crawling::ProxyError, "プロキシが未設定です")

    described_class.perform_now(preview.id)

    expect(preview.reload).to have_attributes(attempt_count: 0, next_fetch_at: now + 10.minutes, page_read_at: nil,
                                              last_error: "プロキシが未設定です")
  end

  it "使えない画像なら、もう一度取りに行かないこと" do
    preview.update!(excerpt: "冒頭", image_url:)
    stub_request(:get, image_url).to_return(body: "<svg/>")

    described_class.perform_now(preview.id)

    expect(preview.reload).to have_attributes(last_error: "対応していない形式の画像です", next_fetch_at: nil)
    expect(ArticleThumbnail.count).to eq(0)
  end

  it "相手サイトを待つなら、試した回数に数えずに、接続できる時刻まで延ばすこと" do
    Site.create!(host: "example.com", next_available_at: now + 2.hours)

    described_class.perform_now(preview.id)

    expect(preview.reload).to have_attributes(attempt_count: 0, next_fetch_at: now + 2.hours)
    expect(a_request(:any, /.*/)).not_to have_been_made
  end

  it "取りに行っている間に情報源ごと消されたら、何も残さずに終えること" do
    preview.update!(excerpt: "冒頭", image_url:)
    stub_request(:get, image_url).to_return do
      Source::Remover.call(Source.find(source.id))
      { body: png }
    end

    expect { described_class.perform_now(preview.id) }.not_to raise_error
    expect([Article, ArticlePreview, ArticleThumbnail].map(&:count)).to all(eq(0))
  end
end
