RSpec.describe Source::Crawling::ImageUrl do
  def call(value)
    described_class.call(value, base: "https://example.com/a/")
  end

  it "正しい URL は、エスケープを変えずに絶対 URL にすること" do
    expect(call(" ../https%3A%2F%2Fa.png?t=a%2Cb%7e ")).to eq("https://example.com/https%3A%2F%2Fa.png?t=a%2Cb%7e")
    expect(call("//cdn.example.com/a.png")).to eq("https://cdn.example.com/a.png")
  end

  it "そのままでは接続できない URL は、エスケープを補うこと" do
    expect(call("b c.png")).to eq("https://example.com/a/b%20c.png")
    expect(call("/画像.png")).to eq("https://example.com/%E7%94%BB%E5%83%8F.png")
    expect(call("/100%.png")).to eq("https://example.com/100%25.png")
  end

  it "2,000文字を超える URL は使い、8,000文字を超える URL は捨てること" do
    url = "https://example.com/"

    expect(call(url + ("a" * 7980))).to eq(url + ("a" * 7980))
    expect(call(url + ("a" * 7981))).to be_nil
  end

  it "URL がないか、http と https 以外なら nil にすること" do
    [nil, " ", "data:image/png;base64,AAAA", "javascript:alert(1)", "http://["].each do |value|
      expect(call(value)).to be_nil
    end
  end
end
