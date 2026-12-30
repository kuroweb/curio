RSpec.describe Article::Kind do
  it "キーが、DB の制約と一致すること" do
    constraint = ActiveRecord::Base.connection.check_constraints("article_digests")
                                   .find { |check| check.name == "article_digests_kind_defined" }

    expect(constraint.expression.scan(/'(\w+)'/).flatten).to match_array(described_class::KEYS)
  end

  it "DB が、定義にあるキーと NULL だけを受け付けること" do
    digest = ArticleDigest.create!(article: create_article)
    write = ->(kind) { ArticleDigest.where(id: digest.id).update_all(["kind = ?", kind]) } # rubocop:disable Rails/SkipsModelValidations -- DB の制約を確かめる

    [*described_class::KEYS, nil].each { |kind| expect(write.call(kind)).to eq(1) }
    expect { write.call("unknown") }.to raise_error(ActiveRecord::CheckViolation)
  end

  # frontend の表示名は、この説明から作った型と突き合わせる。
  it "キーと名前が、API スキーマと一致すること" do
    schema = YAML.load_file(Rails.root.join("../api-schema/generated/openapi.yaml"))
                 .dig("components", "schemas", "Article.ArticleKind")

    expect(schema["enum"]).to eq(described_class::KEYS)
    expect(schema["description"]).to eq(described_class::ALL.map { |kind| "#{kind.key} は#{kind.name}" }.join("、"))
  end

  it "種類の名前と、「・」で並べた語を、表記の違いを除いて見分けること" do
    ["ニュース", "障害・脆弱性", "脆弱性", " ﾆｭｰｽ ", "ツ ー ル"].each { |name| expect(described_class.name?(name)).to be(true) }
    %w[料理 料理ニュース 障害対応].each { |name| expect(described_class.name?(name)).to be(false) }
  end
end
