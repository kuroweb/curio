RSpec.describe Article::Preview::Excerpt do
  def excerpt(text, title: "題名")
    described_class.call(text, title:)
  end

  it "200文字までの文章は、空白を整えてそのまま使うこと" do
    expect(excerpt(" #{'あ' * 100}\n\n  #{'い' * 99} ")).to eq("#{'あ' * 100} #{'い' * 99}")
  end

  it "200文字を超えたら、「…」を含めて200文字にすること" do
    expect(excerpt("あ" * 201)).to eq("#{'あ' * 199}…")
  end

  it "絵文字や結合文字の途中で切らないこと" do
    family = "👨‍👩‍👧"
    voiced = "か\u3099"

    expect(excerpt(family * 201)).to eq("#{family * 199}…")
    expect(excerpt(voiced * 201)).to eq("#{voiced * 199}…")
  end

  it "結合文字が並ぶ長い1文字でも、長さを抑えること" do
    expect(excerpt("あ#{"\u3099" * 100_000}").length).to be <= 1001
  end

  it "本文がないときと、定型文だけのときと、題名と同じときは、使わないこと" do
    expect([nil, "", "Comments", "続きを読む"].map { |text| excerpt(text) }).to all(be_nil)
    expect(excerpt("a" * 30, title: "a" * 30)).to be_nil
  end
end
