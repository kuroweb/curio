RSpec.describe Article::DetailedDigest::SourceText do
  it "ブロックごとに行を分け、文の中のタグでは分けないこと" do
    html = "<h2>題</h2><p>A <a href=\"https://example.com/\">link</a> and <code>x</code>.<br>次</p>" \
           "<ul><li>一</li><li>二</li></ul><table><tr>\n  <th>名前</th>\n  <td>値</td>\n</tr></table>"

    expect(described_class.call(html)).to eq("題\nA link and x.\n次\n一\n二\n 名前  値")
  end

  it "画像と埋め込みを除き、図の説明とコードの字下げを残すこと" do
    html = "<figure><img src=\"https://example.com/a.png\" alt=\"代替\"><figcaption>図の説明</figcaption></figure>" \
           "<p data-kind=\"embed\"><a href=\"https://example.com/v\">動画</a></p><pre><code>if a\n  b\nend</code></pre>"

    expect(described_class.call(html)).to eq("図の説明\nif a\n  b\nend")
  end
end
