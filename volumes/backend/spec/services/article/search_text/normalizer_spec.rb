RSpec.describe Article::SearchText::Normalizer do
  it "全角と半角、大文字と小文字を揃え、日本語は1文字を2つにし、英数字の並びの前に空白を入れること" do
    expect(described_class.call("最新ＡＩﾂｰﾙ Next.js")).to eq("最最新新 aiツツーールル  next. js")
  end
end
