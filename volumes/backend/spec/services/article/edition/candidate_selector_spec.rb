RSpec.describe Article::Edition::CandidateSelector do
  let(:source) { create_source }

  before { freeze_time }

  def select_candidates(issued_on: Edition.today, base_time: Time.current)
    described_class.call(issued_on:, base_time:)
  end

  it "24時間以内の記事のうち、まだ紙面の候補にしていないものを、既読も含めて古い順に選ぶこと" do
    newer = create_article(source, published_at: 1.hour.ago, read_at: Time.current)
    older = create_article(source, published_at: 24.hours.ago)
    create_article(source, published_at: 24.hours.ago - 1.second)
    used = create_article(source, published_at: 1.hour.ago)
    edition = Edition.create!(issued_on: 1.day.ago, status: :published)
    edition.edition_articles.create!(article: used)

    expect(select_candidates).to have_attributes(articles: [older, newer], omitted_ids: [])
  end

  it "公開日時のない記事は、初めて見た日時で比べること" do
    create_article(source, first_seen_at: 3.days.ago)
    create_article(source, first_seen_at: 2.days.ago)
    found_yesterday = create_article(source, first_seen_at: 2.hours.ago)

    expect(select_candidates.articles).to eq([found_yesterday])
  end

  it "公開日時のない記事のうち、情報源の初めての取得で見つけたものは選ばないこと" do
    first_fetched_at = 2.hours.ago
    2.times { create_article(source, first_seen_at: first_fetched_at) }
    found_later = create_article(source, first_seen_at: 1.hour.ago)

    expect(select_candidates.articles).to eq([found_later])
  end

  context "トレンドの情報源があるとき" do
    let(:trending) { create_source(url: "https://example.org/trending", trending: true) }

    before { create_article(trending, published_at: 10.days.ago, first_seen_at: 5.days.ago) }

    it "公開が古くても、その情報源で見つけてから24時間以内の記事を選ぶこと" do
      found = create_article(trending, published_at: 3.days.ago, first_seen_at: 24.hours.ago)
      create_article(trending, published_at: 3.days.ago, first_seen_at: 24.hours.ago - 1.second)
      create_article(source, published_at: 3.days.ago, first_seen_at: 1.hour.ago)

      expect(select_candidates.articles).to eq([found])
    end

    it "ふつうの情報源で前から見つけていた記事も、トレンドに載ってから24時間以内なら選ぶこと" do
      article = create_article(source, published_at: 3.days.ago, first_seen_at: 3.days.ago)
      trending.entries.create!(article:, identifier: "a", title: "記事", first_seen_at: 1.hour.ago)

      expect(select_candidates.articles).to eq([article])
    end

    it "トレンドで見つけたのが24時間より前でも、公開から24時間以内なら1回だけ選ぶこと" do
      article = create_article(source, trending, published_at: 24.hours.ago, first_seen_at: 25.hours.ago)
      article.update!(first_seen_at: 1.hour.ago)

      expect(select_candidates.articles).to eq([article])
    end

    it "初めての取得で見つけた記事は、公開から24時間以内のものだけを選ぶこと" do
      registered = create_source(url: "https://example.org/registered", trending: true)
      create_article(registered, published_at: 3.days.ago, first_seen_at: 1.hour.ago)
      create_article(registered, first_seen_at: 1.hour.ago)
      recent = create_article(registered, published_at: 2.hours.ago, first_seen_at: 1.hour.ago)

      expect(select_candidates.articles).to eq([recent])
    end

    it "前の日の紙面で候補にした記事は、見つけてから24時間以内でも選ばないこと" do
      article = create_article(trending, published_at: 3.days.ago, first_seen_at: 1.hour.ago)
      Edition.create!(issued_on: Edition.today - 1, status: :published).edition_articles.create!(article:)

      expect(select_candidates.articles).to be_empty
    end

    it "基準の時刻を過去にすると、その時刻までの24時間に見つけた記事を選ぶこと" do
      base_time = 2.days.ago
      create_article(trending, published_at: 9.days.ago, first_seen_at: base_time + 1.second)
      newest = create_article(trending, published_at: 8.days.ago, first_seen_at: base_time)
      oldest = create_article(trending, published_at: 9.days.ago, first_seen_at: base_time - 24.hours)
      create_article(trending, published_at: 9.days.ago, first_seen_at: base_time - 24.hours - 1.second)

      expect(select_candidates(issued_on: Edition.today - 2, base_time:).articles).to eq([oldest, newest])
    end
  end

  it "多すぎるときは、情報源ごとに新しいものから順番に取り、残りを別に返すこと" do
    stub_const("#{described_class}::SIZE", 3)
    quiet = create_source(url: "https://example.org/feed")
    busy_articles = [1, 2, 3].map { |hours| create_article(source, published_at: hours.hours.ago) }
    quiet_article = create_article(quiet, published_at: 5.hours.ago)

    selection = select_candidates

    expect(selection.articles).to eq([quiet_article, busy_articles[1], busy_articles[0]])
    expect(selection.omitted_ids).to eq([busy_articles[2].id])
  end

  it "複数の情報源に載った記事を、1回だけ選ぶこと" do
    article = create_article(source, create_source(url: "https://example.org/feed"), published_at: 1.hour.ago)

    expect(select_candidates.articles).to eq([article])
  end

  it "基準の時刻を過去にすると、あとから取得した記事も含めて、それまでの24時間に公開された記事を選ぶこと" do
    base_time = 3.days.ago
    create_article(source, published_at: base_time + 1.second)
    newest = create_article(source, published_at: base_time)
    oldest = create_article(source, published_at: base_time - 24.hours)
    create_article(source, published_at: base_time - 24.hours - 1.second)

    expect(select_candidates(issued_on: Edition.today - 3, base_time:).articles).to eq([oldest, newest])
  end

  it "前の日付の紙面の候補だけを除き、同じ日付と後の日付の紙面の候補は除かないこと" do
    before, same, after = [-1, 0, 1].map do |days|
      create_article(source, published_at: 1.hour.ago).tap do |article|
        Edition.create!(issued_on: Edition.today + days, status: :published).edition_articles.create!(article:)
      end
    end

    expect(select_candidates.articles).to contain_exactly(same, after)
    expect(select_candidates.articles).not_to include(before)
  end
end
