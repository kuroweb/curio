RSpec.describe LlmCall::Aggregation::DailyUsage do
  before { travel_to(Time.utc(2026, 1, 10, 3)) }

  def llm_call(purpose, cost_usd, created_at: Time.current, **attributes)
    LlmCall.create!(purpose:, cost_usd:, created_at:, model: "a", prompt_version: "a", **attributes)
  end

  it "呼び出しがなくても、今日から新しい順に7日分を0回で返すこと" do
    result = described_class.call

    expect(result.pluck(:date)).to eq((4..10).map { |day| Date.new(2026, 1, day) }.reverse)
    expect(result).to all(include(call_count: 0, cost_usd: 0.0, purposes: []))
  end

  it "1日の合計と、用途ごとの内訳を金額の大きい順に返すこと" do
    edition = Edition.create!(issued_on: Edition.today, status: :composing)
    llm_call("article_digest", 0.01)
    llm_call("article_digest", 0.02)
    llm_call("edition", 0.1, edition:)

    expect(described_class.call.first).to eq(
      date: Date.new(2026, 1, 10), call_count: 3, cost_usd: 0.13,
      purposes: [{ purpose: "edition", call_count: 1, cost_usd: 0.1 },
                 { purpose: "article_digest", call_count: 2, cost_usd: 0.03 }]
    )
  end

  it "失敗した呼び出しと終わっていない呼び出しも数え、金額が分からなければ0ドルとすること" do
    llm_call("article_translation", 0.01, error: "形が違います", finished_at: Time.current)
    llm_call("article_translation", nil, error: "時間切れ", finished_at: Time.current)
    llm_call("article_digest", nil)

    expect(described_class.call.first).to include(
      call_count: 3, cost_usd: 0.01,
      purposes: [{ purpose: "article_translation", call_count: 2, cost_usd: 0.01 },
                 { purpose: "article_digest", call_count: 1, cost_usd: 0.0 }]
    )
  end

  it "日本時間の日付で分け、7日より前の呼び出しは含めないこと" do
    llm_call("article_digest", 0.01, created_at: Time.utc(2026, 1, 9, 15))
    llm_call("article_digest", 0.02, created_at: Time.utc(2026, 1, 9, 14, 59, 59))
    llm_call("article_digest", 0.04, created_at: Time.utc(2026, 1, 3, 15))
    llm_call("article_digest", 0.08, created_at: Time.utc(2026, 1, 3, 14, 59, 59))

    expect(described_class.call.pluck(:cost_usd)).to eq([0.01, 0.02, 0.0, 0.0, 0.0, 0.0, 0.04])
  end
end
