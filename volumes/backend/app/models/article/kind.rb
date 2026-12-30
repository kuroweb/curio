class Article
  # 種類は、LLM への指示の意味と一体なので、分野のような DB の一覧ではなく、ここで定義する。
  module Kind
    Definition = Data.define(:key, :name, :meaning, :boundary) do
      def initialize(boundary: nil, **) = super
    end

    ALL = [
      Definition.new(key: "release", name: "リリース",
                     meaning: "製品、ライブラリ、モデル、機能を、作った側が公開した知らせ"),
      Definition.new(key: "incident", name: "障害・脆弱性",
                     meaning: "障害、脆弱性、攻撃、不正な侵入が、起きた、または見つかったことを伝える知らせ",
                     boundary: "脆弱性を直した版の公開もこれにする。" \
                               "それを受けた会社の対応、処分、業界の動きを伝える記事は「ニュース」、論評は「意見」にする"),
      Definition.new(key: "news", name: "ニュース", meaning: "会社、業界、法律、社会の動きや、催しの知らせ"),
      Definition.new(key: "guide", name: "解説", meaning: "仕組み、使い方、作り方、進め方を教える記事"),
      Definition.new(key: "experience", name: "体験談",
                     meaning: "書き手が使った、作った、移行した、参加したことと、その結果"),
      Definition.new(key: "opinion", name: "意見", meaning: "書き手の主張、論評、問題提起"),
      Definition.new(key: "research", name: "研究・調査", meaning: "論文、実験、測定、比較の結果"),
      Definition.new(key: "tool", name: "ツール・作品", meaning: "道具、ライブラリ、作品の紹介",
                     boundary: "新しい版の知らせは「リリース」にする")
    ].freeze
    KEYS = ALL.map(&:key).freeze
    WORDS = ALL.flat_map { |kind| kind.name.split("・") }.freeze

    def self.instructions
      ALL.map { |kind| "  - #{kind.key}: #{[kind.name, kind.meaning, kind.boundary].compact.join('。')}" }.join("\n")
    end

    # 分野の名前に、種類の名前か、その中の語が使われているかを確かめる。
    def self.name?(text)
      [*ALL.map(&:name), *WORDS].any? { |word| Field.normalize(word) == Field.normalize(text) }
    end
  end
end
