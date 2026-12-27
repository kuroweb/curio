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
    2.times do
      described_class.perform_now(preview.id)
      open_sites
    end
    expect(preview.reload).to have_attributes(next_fetch_at: nil, last_error: nil)
    expect(ArticleThumbnail.sole.article).to eq(article)
    expect(ArticleSearchText.containing([Article::SearchText::Normalizer.call("本文")])).to exist
    expect(a_request(:get, article.url)).to have_been_made.once
  end

  it "公開日時のない記事だけ、記事のページの公開日時を補うこと" do
    dated = create_article(source, published_at: now - 1.day)
    page = { body: %(<meta property="article:published_time" content="2026-05-20">#{html}),
             headers: { "Content-Type" => "text/html" } }
    [article, dated].each { |item| stub_request(:get, item.url).to_return(page) }

    described_class.perform_now(preview.id)
    open_sites
    described_class.perform_now(ArticlePreview.create!(article: dated, attempt_count: 1).id)

    expect(article.reload).to have_attributes(published_at: Time.utc(2026, 5, 20), posted_at: Time.utc(2026, 5, 20))
    expect(dated.reload.published_at).to eq(now - 1.day)
  end

  it "記事のページを読む間に、別の情報源が決めた公開日時を上書きしないこと" do
    stub_request(:get, article.url).to_return do
      Article.find(article.id).update!(published_at: now - 1.day)
      { body: %(<meta property="article:published_time" content="2026-05-20">#{html}),
        headers: { "Content-Type" => "text/html" } }
    end

    described_class.perform_now(preview.id)

    expect(article.reload.published_at).to eq(now - 1.day)
  end

  it "RSS から作った冒頭の文章と画像の URL を、記事のページのもので書き換えないこと" do
    preview.update!(excerpt: "RSS の冒頭")
    stub_page

    described_class.perform_now(preview.id)

    expect(preview.reload).to have_attributes(excerpt: "RSS の冒頭", image_url:)
  end

  it "記事のページの本文を、RSS の本文と検索用のテキストを変えずに、上限の長さまで残すこと" do
    stub_const("Article::Crawling::PageBodyWriter::MAX_LENGTH", 50)
    ArticleContent.create!(article:, body: "RSS の本文")
    preview.update!(excerpt: "RSS の冒頭")
    Article::SearchText::Writer.call(article)
    stub_page

    expect { described_class.perform_now(preview.id) }.not_to(change { ArticleSearchText.sole.attributes })
    expect(ArticleContent.sole).to have_attributes(body: "RSS の本文", page_body: "本文" * 25)
  end

  it "RSS に本文がなくても、記事のページの本文を残すこと" do
    stub_page

    described_class.perform_now(preview.id)

    expect(ArticleContent.sole).to have_attributes(article:, body: nil, page_body: "本文" * 30,
                                                   page_body_html: "<p>#{'本文' * 30}</p>")
  end

  context "すでに読んだページの読み直しを頼まれたとき" do
    before do
      preview.update!(reread_requested: true, page_read_at: now - 1.day, excerpt: "冒頭", image_url:, next_fetch_at: nil)
      ArticleContent.create!(article:, page_body: "前の本文")
    end

    it "画面に出す本文の HTML だけを入れ、LLM に渡す本文、冒頭の文章、公開日時を変えず、画像を取りに行かないこと" do
      stub_page(body: %(<meta property="article:published_time" content="2026-05-20">#{html}),
                headers: { "Content-Type" => "text/html" })

      expect { described_class.perform_now(preview.id) }
        .not_to(change { [article.reload.attributes, SolidQueue::Job.count] })
      expect(ArticleContent.sole).to have_attributes(page_body: "前の本文",
                                                     page_body_html: "<p>#{'本文' * 30}</p>")
      expect(preview.reload).to have_attributes(reread_requested: false, excerpt: "冒頭", image_url:, next_fetch_at: nil)
    end

    it "本文を1つも保存していない記事にも、画面に出す本文の HTML を入れること" do
      ArticleContent.delete_all
      stub_page

      described_class.perform_now(preview.id)

      expect(ArticleContent.sole).to have_attributes(article:, body: nil, page_body: nil,
                                                     page_body_html: "<p>#{'本文' * 30}</p>")
    end

    it "取れなければ、前の本文を残してあきらめること" do
      stub_page(status: 404)

      described_class.perform_now(preview.id)

      expect(ArticleContent.sole).to have_attributes(page_body: "前の本文", page_body_html: nil)
      expect(preview.reload).to have_attributes(reread_requested: false, last_error: /HTTP 404/, next_fetch_at: nil)
    end
  end

  context "続きのページがあるとき" do
    let(:next_page_url) { "https://togetter.com/li/1?page=2" }

    def matome_page(text, next_page: nil)
      link = %(<link rel="next" href="/li/1?page=#{next_page}">) if next_page
      { headers: { "Content-Type" => "text/html" },
        body: %(#{link}<meta property="og:image" content="#{image_url}">
                <section class="tweet_box"><div class="list_box">
                <a class="user_link"><strong>名前</strong><span class="status_name">@a</span></a>
                <p class="tweet">#{text}</p></div></section>) }
    end

    before { article.entries.sole.update!(url: "https://togetter.com/li/1") }

    it "1ページずつ読んで画面に出す本文にだけ足し、最後に画像を取ること" do
      stub_page(matome_page("一" * 40, next_page: 2))
      stub_request(:get, next_page_url).to_return(matome_page("二" * 40))
      stub_request(:get, image_url).to_return(body: png)

      described_class.perform_now(preview.id)
      expect(preview.reload).to have_attributes(next_page_url:, page_read_at: now, next_fetch_at: now)

      2.times do
        open_sites
        described_class.perform_now(preview.id)
      end
      expect(preview.reload).to have_attributes(next_page_url: nil, next_fetch_at: nil, last_error: nil)
      expect(ArticleContent.sole.page_body).to eq("一" * 40)
      expect(ArticleContent.sole.page_body_html).to match(%r{<p>一{40}</p></article><article>.*<p>二{40}</p></article>\z})
      expect(ArticleThumbnail.count).to eq(1)
    end

    it "読み直しでは、続きのページを足し終えても、画像を取りに行かないこと" do
      preview.update!(page_read_at: now, image_url:, reread_requested: true)
      ArticleContent.create!(article:, page_body: "前の本文")
      stub_page(matome_page("一" * 40, next_page: 2))
      stub_request(:get, next_page_url).to_return(matome_page("二" * 40))

      described_class.perform_now(preview.id)
      expect(preview.reload).to have_attributes(reread_requested: true, next_page_url:, next_fetch_at: now)

      open_sites
      described_class.perform_now(preview.id)
      expect(preview.reload).to have_attributes(reread_requested: false, next_page_url: nil, next_fetch_at: nil)
      expect(ArticleContent.sole).to have_attributes(page_body: "前の本文", page_body_html: /一{40}.*二{40}/)
    end

    it "続きのページが最初のページへリダイレクトされたら、そこで読み終えること" do
      preview.update!(page_read_at: now, image_url:, next_page_url:)
      ArticleContent.create!(article:, page_body: "一", page_body_html: "<p>一</p>")
      stub_request(:get, next_page_url).to_return(status: 302, headers: { "Location" => "https://togetter.com/li/1" })
      stub_page(matome_page("一" * 40, next_page: 2))

      described_class.perform_now(preview.id)

      expect(preview.reload).to have_attributes(next_page_url: nil, next_fetch_at: now)
    end

    it "最後の回でも続きを取れなければ、読めた分を残し、画像を取ること" do
      preview.update!(page_read_at: now, image_url:, next_page_url:, attempt_count: 2, next_fetch_at: nil)
      ArticleContent.create!(article:, page_body: "一", page_body_html: "<p>一</p>")
      stub_request(:get, next_page_url).to_return(status: 404)

      lines = capture_json_log { described_class.perform_now(preview.id) }

      expect(preview.reload).to have_attributes(next_page_url: nil, last_error: /HTTP 404/, next_fetch_at: now,
                                                attempt_count: 0)
      expect(ArticleContent.sole.page_body_html).to eq("<p>一</p>")
      expect(lines.first[:msg]).to start_with("記事の続きのページを読めませんでした")
    end
  end

  it "記事のページに本文の段落がなければ、本文を残さないこと" do
    stub_page(body: "<p>短い</p>", headers: { "Content-Type" => "text/html" })

    described_class.perform_now(preview.id)

    expect(preview.reload.page_read_at).to eq(now)
    expect(ArticleContent.count).to eq(0)
  end

  it "冒頭の文章と画像の URL と、材料に足りる長さの本文が RSS にあれば、記事のページを読まないこと" do
    preview.update!(excerpt: "冒頭", image_url:)
    ArticleContent.create!(article:, body: "あ" * 1000)
    stub_request(:get, image_url).to_return(body: png)

    described_class.perform_now(preview.id)

    expect(ArticleThumbnail.count).to eq(1)
    expect(ArticleContent.sole.page_body).to be_nil
    expect(a_request(:get, article.url)).not_to have_been_made
  end

  it "RSS の本文が短ければ、冒頭の文章と画像の URL があっても、記事のページを1回だけ読むこと" do
    preview.update!(excerpt: "冒頭", image_url:)
    ArticleContent.create!(article:, body: "あ" * 999)
    stub_page
    stub_request(:get, image_url).to_return(body: png)

    2.times do
      described_class.perform_now(preview.id)
      open_sites
    end

    expect(ArticleContent.sole.page_body).to eq("本文" * 30)
    expect(preview.reload).to have_attributes(excerpt: "冒頭", image_url:, next_fetch_at: nil)
    expect(ArticleThumbnail.count).to eq(1)
    expect(a_request(:get, article.url)).to have_been_made.once
  end

  it "取れなければ理由だけを残し、情報源の取得の状況を変えないこと" do
    stub_page(status: 404)

    expect { described_class.perform_now(preview.id) }.not_to(change { source.reload.attributes })
    expect(preview.reload).to have_attributes(last_error: /HTTP 404/, next_fetch_at: now + 1.hour, page_read_at: nil)
  end

  it "記事のページが示す画像の URL を使えなければ、本文を残し、理由も残すこと" do
    stub_page(body: html.sub(image_url, "data:image/png;base64,AAAA"), headers: { "Content-Type" => "text/html" })

    described_class.perform_now(preview.id)

    expect(preview.reload).to have_attributes(excerpt: "本文" * 30, image_url: nil, page_read_at: now, next_fetch_at: nil,
                                              last_error: "記事のページが示す画像の URL を使えません")
  end

  it "記事のページが HTML でなければ、理由を残すこと" do
    stub_page(body: "%PDF", headers: { "Content-Type" => "application/pdf" })

    described_class.perform_now(preview.id)

    expect(preview.reload).to have_attributes(last_error: "記事のページが HTML ではありません", page_read_at: nil)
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

  context "X のポストのとき" do
    let(:embed_url) { Article::Crawling::XPostParser.url_for(article.normalized_url) }

    before do
      source.update!(read_article_pages: false)
      article.update!(normalized_url: "https://x.com/i/status/20")
      preview.update!(next_fetch_at: nil)
    end

    it "ポストのページの代わりに oEmbed を1回だけ読み、本文を残すこと" do
      stub_request(:get, embed_url).to_return(body: x_post_embed("本文" * 30))

      2.times do
        described_class.perform_now(preview.id)
        open_sites
      end

      expect(preview.reload).to have_attributes(excerpt: "著者: #{'本文' * 30}", page_read_at: now, next_fetch_at: nil)
      expect(ArticleContent.sole).to have_attributes(article:, page_body: "著者: #{'本文' * 30}")
      expect(a_request(:get, embed_url)).to have_been_made.once
      expect(a_request(:get, article.url)).not_to have_been_made
    end

    it "読めなければ、題名だけの記事のまま残し、取り直さないこと" do
      stub_request(:get, embed_url).to_return(status: 404)

      described_class.perform_now(preview.id)

      expect(preview.reload).to have_attributes(last_error: /HTTP 404/, page_read_at: now, next_fetch_at: nil)
      expect(ArticleContent.count).to eq(0)
    end
  end

  it "プロキシを使えなければ、試した回数に数えずに、10分後に取り直すこと" do
    allow(Source::Crawling::Proxy::List.instance).to receive(:sample)
      .and_raise(Source::Crawling::ProxyError, "プロキシが未設定です")

    described_class.perform_now(preview.id)

    expect(preview.reload).to have_attributes(attempt_count: 0, next_fetch_at: now + 10.minutes, page_read_at: nil,
                                              last_error: "プロキシが未設定です")
  end

  it "使えない画像なら、もう一度取りに行かないこと" do
    preview.update!(image_url:, page_read_at: now)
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
    preview.update!(image_url:, page_read_at: now)
    stub_request(:get, image_url).to_return do
      Source::Remover.call(Source.find(source.id))
      { body: png }
    end

    expect { described_class.perform_now(preview.id) }.not_to raise_error
    expect([Article, ArticlePreview, ArticleThumbnail].map(&:count)).to all(eq(0))
  end

  describe "ログ", :json_log do
    def capture_log
      capture_json_log { described_class.perform_now(preview.id) }
    end

    it "記事のページを取れなければ、理由を warn で1行だけ出すこと" do
      stub_page(status: 500)

      lines = capture_log

      expect(lines.pluck(:level)).to eq(%w[warn info])
      expect(lines.first).to include(
        job: described_class.name,
        msg: "記事のページを読めませんでした（article_id: #{article.id}）: 相手サイトがエラーを返しました（HTTP 500）"
      )
    end

    it "相手サイトが断ったか、使えるものがなければ、理由を info で1行だけ出すこと" do
      pdf = { body: "%PDF", headers: { "Content-Type" => "application/pdf" } }
      stub_request(:get, article.url).to_return({ status: 401 }, { status: 403 }, { status: 404 }, pdf)

      [/HTTP 401/, /HTTP 403/, /HTTP 404/, /HTML ではありません/].each do |reason|
        lines = capture_log
        open_sites

        expect(lines.pluck(:level)).to eq(%w[info info])
        expect(lines.first[:msg]).to start_with("記事のページを読めませんでした（article_id: #{article.id}）").and match(reason)
      end
    end

    it "最後の回で記事のページをあきらめても、理由を1行だけ出すこと" do
      preview.update!(attempt_count: 2, next_fetch_at: nil)
      stub_page(status: 403)

      expect(capture_log.pluck(:level, :msg)).to match([["info", /\A記事のページを読めませんでした.*HTTP 403/], ["info", /succeeded/]])
    end

    it "画像を取れなければ warn で、画像を使えなければ info で、理由を1行だけ出すこと" do
      preview.update!(image_url:, page_read_at: now)
      stub_request(:get, image_url).to_return({ status: 500 }, { body: "<svg/>" })

      { /HTTP 500/ => "warn", /対応していない形式の画像です/ => "info" }.each do |reason, level|
        lines = capture_log
        open_sites

        expect(lines.pluck(:level)).to eq([level, "info"])
        expect(lines.first[:msg]).to start_with("サムネイルを作れませんでした（article_id: #{article.id}）").and match(reason)
      end
    end

    it "画像を時間内に処理できなければ、理由を warn で出すこと" do
      preview.update!(excerpt: "冒頭", image_url:, page_read_at: now)
      stub_request(:get, image_url).to_return(body: png)
      allow(Article::Thumbnail::Converter).to receive(:call)
        .and_raise(Article::Thumbnail::Converter::TimeoutError, "画像を時間内に処理できませんでした")

      expect(capture_log.pluck(:level)).to eq(%w[warn info])
    end

    it "取れたとき、画像の指定がないとき、相手サイトを待つときは、失敗として出さないこと" do
      stub_page(body: "<article><p>#{'本文' * 30}</p></article>", headers: { "Content-Type" => "text/html" })

      expect(capture_log.pluck(:level)).to eq(%w[info])
      expect(preview.reload).to have_attributes(page_read_at: now, image_url: nil)

      preview.update!(page_read_at: nil, excerpt: nil)
      expect(capture_log.pluck(:level)).to eq(%w[info])
      expect(a_request(:get, article.url)).to have_been_made.once
    end

    # WebMock を外し、手元のプロキシに実際に接続して、本物の例外の文言で確かめる。
    context "プロキシで失敗したとき" do
      before { WebMock.allow_net_connect! }

      after { WebMock.disable_net_connect! }

      {
        "接続できない" => [nil, "プロキシに接続できませんでした"],
        "認証に失敗する" => ["407 Proxy Authentication Required", "プロキシの認証に失敗しました"],
        "中継を断る" => ["403 Forbidden", "プロキシが中継を断りました（HTTP 403）"],
        "相手サイトにつながらない" => ["502 Bad Gateway", "相手サイトに接続できませんでした（プロキシの応答: HTTP 502）"]
      }.each do |situation, (status, reason)|
        it "#{situation}場合も、理由だけを出し、接続情報を出さないこと" do
          proxy = FakeProxy.new("HTTP/1.1 #{status}\r\nX-Detail: proxy-user:proxy-pass\r\nContent-Length: 0\r\n\r\n")
          proxy.stop unless status
          stub_proxies(proxy.endpoint)

          lines = [{}, { image_url:, page_read_at: now }].flat_map do |attributes|
            preview.update!(attributes)
            capture_log.tap { open_sites }
          end

          expect(lines.pluck(:level)).to eq(%w[warn info warn info])
          expect(lines.pluck(:msg).values_at(0, 2)).to all(end_with("）: #{reason}"))
          expect(lines.to_json).not_to match(/proxy-user|proxy-pass|127\.0\.0\.1|#{proxy.endpoint.port}/)
        ensure
          proxy&.stop
        end
      end
    end
  end
end
