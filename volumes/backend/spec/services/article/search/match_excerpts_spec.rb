RSpec.describe Article::Search::MatchExcerpts do
  let(:article) { create_article(title: "題名") }

  def excerpt_of(*words)
    described_class.call([article.reload], words.map { |word| Article::SearchText::Normalizer.call(word) })[article.id]
  end

  it "一覧に出す文章のどこにもない言葉だけ、本文から前後を抜き出すこと" do
    ArticlePreview.create!(article:, excerpt: "冒頭の文章")
    ArticleContent.create!(article:, body: "題名と冒頭と索引の話")

    expect(excerpt_of("題名", "冒頭")).to be_nil
    expect(excerpt_of("題名", "索引")).to eq("題名と冒頭と索引の話")
  end

  it "長い本文は、言葉の少し前から100文字を切り出し、続きがある側に「…」を付けること" do
    ArticleContent.create!(article:, body: "#{'あ' * 200}検索#{'い' * 200}")

    expect(excerpt_of("検索")).to eq("…#{'あ' * 30}検索#{'い' * 68}…")
  end

  it "全角と半角、大文字と小文字、改行によらず、元の文章のまま抜き出すこと" do
    ArticleContent.create!(article:, body: "#{'①ｶﾞ' * 50}\n　ＲＵＢＹ　の話")

    expect(excerpt_of("ruby")).to end_with(" ＲＵＢＹ の話").and start_with("…")
    expect(excerpt_of("ガ")).to start_with("①ｶﾞ")
  end

  it "英数字の言葉は、単語の先頭に合ったところを抜き出し、前の単語を途中で切らないこと" do
    ArticleContent.create!(article:, body: "He said #{'a' * 20} maintained the available AI tools")

    expect(excerpt_of("ai")).to eq("… maintained the available AI tools")
  end

  it "要点があって一覧に出ない冒頭の文章だけに合ったら、冒頭の文章から抜き出すこと" do
    ArticlePreview.create!(article:, excerpt: "冒頭の文章")
    ArticleDigest.create!(article:, summary: "要点")

    expect(excerpt_of("冒頭")).to eq("冒頭の文章")
  end
end
