RSpec.describe ExcludedSite::Domain do
  {
    "https://www.nytimes.com/" => "nytimes.com",
    "http://user@NYTimes.com:8080/2026/a?b#c" => "nytimes.com",
    " www.nytimes.com. " => "nytimes.com",
    "nytimes.com/section" => "nytimes.com",
    "cooking.nytimes.com" => "cooking.nytimes.com",
    "www.com" => "www.com",
    "https://日本語.jp/a" => "xn--wgv71a119e.jp",
    "https://mobile.twitter.com/a" => "x.com"
  }.each do |value, domain|
    it "「#{value}」を #{domain} にすること" do
      expect(described_class.call(value)).to eq(domain)
    end
  end

  [nil, " ", "com", "https://", "*.nytimes.com", "ny times.com", "a..com", "http://[::1]/",
   "#{'a' * 250}.com"].each do |value|
    it "#{value.inspect.truncate(30)} を断ること" do
      expect { described_class.call(value) }.to raise_error(ArgumentError, /ドメイン/)
    end
  end
end
