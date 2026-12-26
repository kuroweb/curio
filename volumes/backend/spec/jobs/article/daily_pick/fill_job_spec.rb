RSpec.describe Article::DailyPick::FillJob do
  it "今日の分を選ぶこと" do
    article = create_article(create_source)

    described_class.perform_now

    expect(DailyPick.sole).to have_attributes(article:, picked_on: DailyPick.today)
  end

  it "選んだ直後に記事が消されたら、残った記事だけを足すこと" do
    article = create_article(create_source)
    allow(Article::DailyPick::Selector).to receive(:call).and_return([0, article.id])

    described_class.perform_now

    expect(DailyPick.sole).to have_attributes(article:, position: 1)
  end
end
