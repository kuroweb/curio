RSpec.describe ExcludedSite::Matcher do
  before { ExcludedSite.create!(domain: "nytimes.com") }

  # 取り込みで落とす記事と、登録のときに消す記事が食い違わないことを確かめる。
  {
    "https://nytimes.com/a" => true,
    "https://www.nytimes.com/a" => true,
    "http://user:pass@cooking.nytimes.com:8080?a" => true,
    "https://notnytimes.com/a" => false,
    "https://nytimes.com.example.com/a" => false,
    "https://example.com/nytimes.com" => false,
    "https://example.com?u=//nytimes.com" => false,
    nil => false
  }.each do |url, matched|
    it "#{url.inspect} に当てはま#{matched ? 'る' : 'らない'}こと" do
      Article.create!(title: "記事", normalized_url: url, first_seen_at: Time.current)

      expect([described_class.new.match?(url), Article.in_domain("nytimes.com").exists?]).to eq([matched, matched])
    end
  end
end
