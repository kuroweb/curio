RSpec.describe Article::Crawling::XPostParser do
  def parse(body)
    url = described_class.url_for("https://x.com/i/status/20")
    described_class.call(Source::Crawling::Crawler::Document.new(url:, headers: {}, body: body.b))
  end

  it "ポストの URL から、oEmbed の URL を作ること" do
    expect(described_class.url_for("https://x.com/i/status/20"))
      .to eq("https://publish.x.com/oembed?omit_script=1&url=https%3A%2F%2Fx.com%2Fi%2Fstatus%2F20")
  end

  it "著者の名前を付けて本文を取り出し、短縮 URL と、本文の外の署名を除くこと" do
    text = '1行目 &amp; <a href="https://x.com/hashtag/a?src=hash">#タグ</a><br><br>2行目 ' \
           '<a href="https://t.co/a">https://t.co/a</a> <a href="https://t.co/b">pic.twitter.com/b</a>'

    expect(parse(x_post_embed(text))).to have_attributes(text: "著者: 1行目 & #タグ 2行目", image_url: nil)
  end

  it "画面に出す本文には、発言者、@ID、日時、短縮 URL も残すこと" do
    html = '<blockquote class="twitter-tweet"><p>本文 <a href="https://t.co/b">pic.twitter.com/b</a></p>' \
           '&mdash; 著者 (@a) <a href="https://x.com/a/status/20">December 25, 2026</a></blockquote>'

    expect(parse({ author_name: "著者", html: }.to_json).html)
      .to eq('<article><header><strong>著者</strong> <a href="https://x.com/a">@a</a> ' \
             '<a href="https://x.com/a/status/20">December 25, 2026</a></header>' \
             '<p>本文 <a href="https://t.co/b">pic.twitter.com/b</a></p></article>')
  end

  it "リンクだけのポストには、本文がないこと" do
    expect(parse(x_post_embed('<a href="https://t.co/a">https://t.co/a</a>')).text).to be_nil
  end

  it "保存できない NUL を除くこと" do
    expect(parse(x_post_embed("本\u0000文")).text).to eq("著者: 本文")
  end

  ["<html></html>", "[]", "{}", '{"author_name":"a","html":null}',
   '{"author_name":null,"html":"<blockquote><p>a</p></blockquote>"}',
   '{"author_name":"a","html":"<a>Posts by a</a>"}'].each do |body|
    it "#{body} は、ポストでないとして失敗すること" do
      expect { parse(body) }.to raise_error(Source::Crawling::Error, /X のポスト/)
    end
  end
end
