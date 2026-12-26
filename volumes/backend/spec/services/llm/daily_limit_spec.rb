RSpec.describe Llm::DailyLimit do
  it "米ドルの額を返すこと" do
    stub_llm_env(limit: "0.5")

    expect(described_class.usd).to eq(BigDecimal("0.5"))
  end

  it "未設定、数でない値、0以下なら、nil を返すこと" do
    [nil, "", "1ドル", "0", "-1", "NaN", "Infinity"].each do |limit|
      stub_llm_env(limit:)

      expect(described_class.usd).to be_nil
    end
  end
end
