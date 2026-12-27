RSpec.describe ArticleContent do
  it "取得した応答の本文と記事のページの本文のうち、長いほうを返すこと" do
    expect(described_class.new(body: "短い", page_body: "長い本文").longest_body).to eq("長い本文")
    expect(described_class.new(body: "長い本文", page_body: "短い").longest_body).to eq("長い本文")
  end

  it "片方しかなければ、ある方を返すこと" do
    expect(described_class.new(body: "本文").longest_body).to eq("本文")
    expect(described_class.new(page_body: "本文").longest_body).to eq("本文")
  end
end
