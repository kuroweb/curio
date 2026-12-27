RSpec.describe Article::Translation::SourceText do
  def kinds(body)
    described_class.new(body).blocks.map { |block| [block.kind, block.text] }
  end

  it "文字のある行を訳す行にし、コードと、表の区切りのような記号だけの行は訳さないこと" do
    body = "## Usage\n```\nbundle add a\n\n# note\n```\n| Name | Speed |\n| --- | --- |\n| 1 | 2 |"

    expect(kinds(body)).to eq([[:text, "## Usage"], [:code, "```\nbundle add a\n\n# note\n```"],
                               [:text, "| Name | Speed |"], [:symbol, "| --- | --- |"], [:symbol, "| 1 | 2 |"]])
  end

  it "コードの中の短い囲みで、コードを終わらせないこと" do
    expect(kinds("````\n```\na\n```\n````\nb")).to eq([[:code, "````\n```\na\n```\n````"], [:text, "b"]])
  end

  it "本文が切れて囲みが終わらなければ、最後までコードとすること" do
    expect(kinds("a\n```\nb\nc")).to eq([[:text, "a"], [:code, "```\nb\nc"]])
  end
end
