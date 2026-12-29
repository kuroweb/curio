RSpec.describe Source::Opml::Parser do
  def opml(body)
    %(<?xml version="1.0" encoding="UTF-8"?>\n<opml version="2.0"><head/><body>#{body}</body></opml>)
  end

  def outline(number)
    %(<outline type="rss" text="#{number}" xmlUrl="https://example.com/#{number}"/>)
  end

  it "入れ子のフォルダから、フィードだけを上から順に取り出すこと" do
    feeds = described_class.call(opml(<<~XML))
      <outline text="技術"><outline text="Ruby"><outline type="rss" text="A" title="a" xmlUrl="https://example.com/a?x=1&amp;y=2"/></outline></outline>
      <outline title="B" xmlUrl="https://example.com/b"/>
      <outline text="ページ" type="link" url="https://example.com"/>
      <outline xmlUrl=""/>
    XML

    expect(feeds.map(&:to_h)).to eq([
                                      { name: "A", url: "https://example.com/a?x=1&y=2", type: "rss" },
                                      { name: "B", url: "https://example.com/b", type: nil },
                                      { name: "", url: "", type: nil }
                                    ])
  end

  it "宣言された文字コードによらず、UTF-8 として読むこと" do
    feeds = described_class.call(opml(outline("記事")).sub("UTF-8", "Shift_JIS"))

    expect(feeds.sole.name).to eq("記事")
  end

  it "上限ちょうどの大きさと件数は受け付け、超えたら断ること" do
    xml = opml(outline(1))
    padding = " " * (described_class::MAX_BYTES - xml.bytesize)

    expect(described_class.call(xml + padding).size).to eq(1)
    expect { described_class.call("#{xml}#{padding} ") }.to raise_error(ArgumentError, /500KB以内/)
    expect(described_class.call(opml((1..300).map { outline(it) }.join)).size).to eq(300)
    expect { described_class.call(opml((1..301).map { outline(it) }.join)) }
      .to raise_error(ArgumentError, /300件まで.*301件/)
  end

  it "文書型宣言があれば、解析せずに断ること" do
    allow(Nokogiri).to receive(:XML)
    doctypes = [%([<!ENTITY a SYSTEM "file:///etc/passwd">]), %([<!ENTITY a "aaaa"><!ENTITY b "&a;&a;">]),
                %(SYSTEM "http://example.com/opml.dtd")]

    doctypes.each do |doctype|
      xml = %(<!DOCTYPE opml #{doctype}><opml><body><outline text="&a;" xmlUrl="https://example.com"/></body></opml>)
      expect { described_class.call(xml) }.to raise_error(ArgumentError, /DOCTYPE/)
    end
    expect(Nokogiri).not_to have_received(:XML)
  end

  {
    nil => /中身がありません/,
    "" => /中身がありません/,
    "OPML ではない" => /書式が壊れています/,
    %(<opml><body><outline xmlUrl="https://example.com/?a=1&b=2"/></body></opml>) => /書式が壊れています/,
    %(<opml><body><outline xmlUrl="https://example.com"/>) => /書式が壊れています/,
    "<opml>\u0000</opml>" => /書式が壊れています/,
    "<opml>#{'<outline>' * 1000}#{'</outline>' * 1000}</opml>" => /書式が壊れています/,
    %(<opml><body><outline text="フォルダ"/></body></opml>) => /フィードが見つかりません/,
    "<rss><channel/></rss>" => /フィードが見つかりません/
  }.each do |xml, message|
    it "#{xml.inspect.truncate(60)} は断ること" do
      expect { described_class.call(xml) }.to raise_error(ArgumentError, message)
    end
  end
end
