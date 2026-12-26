RSpec.describe Article::DailyPick::FillJob do
  it "今日の分を選ぶこと" do
    article = create_article(create_source)

    described_class.perform_now

    expect(DailyPick.sole).to have_attributes(article:, picked_on: DailyPick.today)
  end

  it "選んだ直後に記事が消されたら、失敗を残さずに終えること" do
    create_source
    allow(Article::DailyPick::Selector).to receive(:call).and_return([0])

    expect { described_class.perform_now }.not_to raise_error
  end
end
