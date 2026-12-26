RSpec.describe Feedback::Reaction::Writer do
  let(:article) { create_article }

  before { freeze_time }

  def react(kind)
    described_class.call(article_id: article.id, kind:)
    article.reload
  end

  it "反応を上書きせずに残し、最後の反応で既読かどうかを決めること" do
    expect(react("opened").read_at).to eq(Time.current)
    expect(react("unread").read_at).to be_nil
    expect(react("read").read_at).to eq(Time.current)
    expect(article.reactions.order(:id).pluck(:kind)).to eq(%w[opened unread read])
  end

  it "既読の記事を開き直しても、既読にした日時を変えないこと" do
    react("read")
    travel 1.hour

    expect(react("opened").read_at).to eq(1.hour.ago)
  end
end
