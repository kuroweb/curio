RSpec.describe LlmCall do
  let(:attributes) { { model: "a", prompt_version: "a" } }

  it "用途を指定しなければ紙面の呼び出しとし、紙面がなければ保存しないこと" do
    edition = Edition.create!(issued_on: Edition.today, status: :composing)

    expect(edition.llm_calls.create!(attributes).purpose).to eq("edition")
    expect(described_class.new(attributes)).not_to be_valid
    expect { described_class.new(attributes).save!(validate: false) }.to raise_error(ActiveRecord::CheckViolation)
  end

  it "紙面を組む以外の呼び出しは、紙面がなくても保存できること" do
    %w[article_digest topic_deep_dive edition_recomposition recomposed_topic_deep_dive article_translation
       article_detailed_digest article_field_discovery].each do |purpose|
      expect(described_class.create!(purpose:, **attributes)).to be_persisted
    end
  end
end
