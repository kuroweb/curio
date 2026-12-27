RSpec.describe Article::EditionRecomposition::RunJob do
  it "日付が違っても、同時に1つだけ動かすこと" do
    keys = [1, 2].map { |id| described_class.new(id).concurrency_key }

    expect(keys.uniq.size).to eq(1)
    expect(described_class.concurrency_limit).to eq(1)
  end
end
