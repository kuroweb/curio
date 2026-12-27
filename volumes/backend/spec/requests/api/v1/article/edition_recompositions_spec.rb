RSpec.describe "/api/v1/article/edition_recompositions", type: :request do
  let(:path) { "/api/v1/article/edition_recompositions" }
  let(:headers) { { "Sec-Fetch-Site" => "same-origin" } }

  before { travel_to(Edition.opening_time(Date.new(2026, 1, 2))) }

  def request_recomposition(issued_on)
    post path, params: { issued_on: }, headers:, as: :json
  end

  def error_message
    assert_response_schema_confirm(400)
    response.parsed_body.dig("error", "message")
  end

  it "POST は、組み直しを記録してジョブを積み、順番待ちとして返すこと" do
    request_recomposition("2026-01-02")

    assert_schema_conform(202)
    expect(response.parsed_body).to include("issued_on" => "2026-01-02", "status" => "queued", "error" => nil)
    expect(SolidQueue::Job.sole).to have_attributes(class_name: "Article::EditionRecomposition::RunJob",
                                                    queue_name: "llm")
  end

  it "POST は、日付でない値、今日より後、6時より前の今日なら、理由とともに 400 を返すこと" do
    messages = ["abc", "2026-02-30", nil, "2026-01-03"].map do |issued_on|
      request_recomposition(issued_on)
      error_message
    end
    travel_to(1.second.ago)
    request_recomposition("2026-01-02")

    expect(messages).to eq((["日付の指定が正しくありません"] * 3) + ["今日より後の日付は指定できません"])
    expect(error_message).to eq("今日の紙面は、朝6時を過ぎてから組めます")
    expect(EditionRecomposition.count).to eq(0)
  end

  it "POST は、同じ日付を組んでいる途中なら 400 を返し、ほかの日付なら受け付けること" do
    2.times { request_recomposition("2026-01-01") }
    expect(error_message).to eq("この日付の紙面は、いま組んでいます")

    request_recomposition("2025-12-31")
    assert_schema_conform(202)
  end

  it "POST は、朝の定期実行がその日付を組んでいる途中なら 400 を返すこと" do
    edition = Edition.create!(issued_on: Edition.today, status: :composing)
    edition.llm_calls.create!(model: "a", prompt_version: "a")

    request_recomposition("2026-01-02")

    expect(error_message).to eq("この日付の紙面は、いま組んでいます")
  end

  it "POST は、今日の分を5回使い切っていたら 400 を返すこと" do
    5.times { LlmCall.create!(purpose: "edition_recomposition", model: "a", prompt_version: "a") }

    request_recomposition("2026-01-01")

    expect(error_message).to include("1日5回まで")
  end

  it "途中で止まったまま30分が過ぎた組み直しは、失敗として返し、同じ日付をもう一度組めること" do
    EditionRecomposition.create!(issued_on: "2026-01-01", started_at: Time.current)
    travel_to(31.minutes.from_now)
    get path
    expect(response.parsed_body["recompositions"].sole).to include("status" => "failed", "error" => "途中で止まりました")

    request_recomposition("2026-01-01")

    assert_schema_conform(202)
    expect(EditionRecomposition.order(:id).map(&:status)).to eq(%w[failed queued])
  end

  it "順番を長く待ってから始まった組み直しは、受け付けてから30分が過ぎても、止まったとみなさないこと" do
    EditionRecomposition.create!(issued_on: "2026-01-01", started_at: 29.minutes.from_now)
    travel_to(31.minutes.from_now)

    request_recomposition("2026-01-01")

    expect(error_message).to eq("この日付の紙面は、いま組んでいます")
    expect(EditionRecomposition.sole.status).to eq("running")
  end

  it "GET は、新しい順に10件と、残りの回数を返すこと" do
    EditionRecomposition.create!(issued_on: "2025-12-01", error: "失敗", finished_at: Time.current)
    9.times { |n| EditionRecomposition.create!(issued_on: Date.new(2025, 12, 2) + n, finished_at: Time.current) }
    EditionRecomposition.create!(issued_on: "2026-01-01", started_at: Time.current)
    LlmCall.create!(purpose: "edition_recomposition", model: "a", prompt_version: "a")

    get path

    assert_schema_conform(200)
    expect(response.parsed_body["remaining_count"]).to eq(4)
    expect(response.parsed_body["recompositions"].pluck("status")).to eq(["running"] + (["succeeded"] * 9))
  end
end
