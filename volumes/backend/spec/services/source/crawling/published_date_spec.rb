RSpec.describe Source::Crawling::PublishedDate do
  ["2026-12-05", "2026-12-05T00:00:00Z", "2026-12-05T09:00:00+09:00", "2026年12月5日", "2026.12.05", "2026/12/5",
   "Dec 5, 2026", "Dec. 5, 2026", "December 5, 2026", " 5 December\u00a02026 "].each do |value|
    it "#{value} を読み取ること" do
      expect(described_class.call(value)).to eq(Time.utc(2026, 12, 5))
    end
  end

  [nil, "", "2026", "2026年2月30日", "2026-13-01", "0001-01-01T00:00:00Z", "12/5/2026", "Room 5, 2026",
   "2026年12月5日に公開", "3 days ago"].each do |value|
    it "#{value.inspect} は読み取らないこと" do
      expect(described_class.call(value)).to be_nil
    end
  end
end
