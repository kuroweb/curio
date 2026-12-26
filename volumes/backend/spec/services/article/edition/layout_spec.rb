RSpec.describe Article::Edition::Layout do
  def layout(output, candidate_ids: [1, 2, 3, 4])
    described_class.new(output.is_a?(String) ? output : output.to_json, candidate_ids:)
  end

  def valid_output(**)
    edition_output(front: edition_topic(1), main: [edition_topic(2)], briefs: [{ headline: "短信", article_ids: [3] }],
                   dropped: [4], **)
  end

  it "一面、主な話題、短信の順に並べ、短信には見出しだけを持たせること" do
    result = layout(valid_output)

    expect(result.topics.map(&:section)).to eq(%w[front main brief])
    expect(result.topics.last).to have_attributes(headline: "短信", summary: nil, reason: nil, article_ids: [3])
    expect(result.dropped_ids).to eq([4])
  end

  it "一面がなくてもよいこと" do
    expect(layout(valid_output(front: nil, dropped: [1, 4])).topics.map(&:section)).to eq(%w[main brief])
  end

  it "形、必須項目、文字数、記事の番号がおかしければ、理由を付けて拒むこと" do
    {
      '{"front": null' => /JSON/,
      "[]" => /形/,
      valid_output.except(:front) => /形/,
      valid_output(main: nil) => /形/,
      valid_output(front: "a") => /形/,
      valid_output(main: Array.new(5) { edition_topic(2) }) => /多すぎ/,
      valid_output(front: edition_topic) => /記事のない/,
      valid_output(front: edition_topic(1, headline: " ")) => /headline がありません/,
      valid_output(front: edition_topic(1).except(:reason)) => /reason がありません/,
      valid_output(front: edition_topic(1, headline: "あ" * 61)) => /headline が長すぎ/,
      valid_output(front: edition_topic(1, summary: "あ" * 201)) => /summary が長すぎ/,
      valid_output(front: edition_topic(1, reason: "あ" * 101)) => /reason が長すぎ/,
      valid_output(front: edition_topic(1, summary: "文字\u{FFFD}け")) => /使えない文字/,
      valid_output(dropped: [4, 5]) => /候補にない/,
      valid_output(dropped: ["4"]) => /候補にない/,
      valid_output(dropped: [4, 1]) => /2か所/,
      valid_output(dropped: []) => /抜けた/
    }.each do |output, message|
      expect { layout(output) }.to raise_error(described_class::InvalidError, message)
    end
  end
end
