RSpec.describe Source::XPostUrl do
  %w[
    https://twitter.com/example/status/20
    https://x.com/Example/status/20?s=20&t=a
    http://www.x.com/example/status/20/
    https://mobile.twitter.com/example/status/20/photo/1
    https://x.com/i/status/20
    https://x.com/i/web/status/20
  ].each do |url|
    it "#{url} を、ポストの ID だけの URL に揃えること" do
      expect(described_class.call(url)).to eq("https://x.com/i/status/20")
    end
  end

  %w[
    https://x.com/example
    https://x.com/example/status/abc
    https://x.com/example/status/20abc
    https://x.com/i/lists/20
    https://example.com/example/status/20
    https://notx.com/example/status/20
    https://x.com.example.com/example/status/20
    https://example.com/?u=https://x.com/example/status/20
  ].each do |url|
    it "#{url} は、ポストとみなさないこと" do
      expect(described_class.call(url)).to be_nil
    end
  end
end
