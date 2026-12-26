class CreateEditions < ActiveRecord::Migration[8.1]
  def change
    create_table :editions, comment: "「今日」の1日分の紙面" do |t|
      t.date :issued_on, null: false, index: { unique: true }, comment: "日本時間の日付"
      t.string :status, null: false,
                        comment: "composing は組んでいる途中、published は組み終えた、not_configured は API キーか上限額が未設定、limit_reached は1日の上限額に届く、failed は決めた回数だけ失敗した"
      t.timestamps
    end

    create_table :edition_topics, comment: "紙面に載せた話題" do |t|
      t.references :edition, null: false, foreign_key: true, index: false, comment: "話題を載せた紙面"
      t.string :section, null: false, comment: "front は一面、main は主な話題、brief は短信"
      t.integer :position, null: false, comment: "紙面の中での順番。1から始まる"
      t.text :headline, null: false, comment: "LLM が書いた見出し"
      t.text :summary, comment: "LLM が書いた要約。NULL は短信"
      t.text :reason, comment: "LLM が書いた、重要と見た理由。NULL は短信"
      t.datetime :created_at, null: false

      t.index %i[edition_id position], unique: true
    end

    # 古い版の情報源の削除はこの表を知らないので、記事と一緒に DB に消させる。
    create_table :edition_articles, comment: "紙面の候補にした記事" do |t|
      t.references :edition, null: false, foreign_key: true, index: false, comment: "候補にした紙面"
      t.references :article, null: false, foreign_key: { on_delete: :cascade }, comment: "候補の記事"
      t.references :edition_topic, foreign_key: true, comment: "記事を載せた話題。NULL は載せていない"
      t.integer :position, comment: "話題の中での順番。1は代表の記事。NULL は載せていない"
      t.boolean :omitted, null: false, default: false, comment: "候補が多すぎて、LLM に渡さなかったか"
      t.datetime :created_at, null: false

      t.index %i[edition_id article_id], unique: true
    end

    create_table :llm_calls, comment: "LLM の呼び出しの1回ごとの記録" do |t|
      t.references :edition, null: false, foreign_key: true, comment: "組もうとした紙面"
      t.string :model, null: false, comment: "モデルの ID"
      t.string :prompt_version, null: false, comment: "指示文と出力の形の SHA-256（16進）の先頭12文字"
      t.decimal :reserved_usd, null: false, precision: 10, scale: 6, comment: "呼ぶ前に確保した、費用の最大の見積もり（米ドル）"
      t.decimal :cost_usd, precision: 10, scale: 6, comment: "トークン数から計算した費用（米ドル）。NULL は分からないので、確保した額を使ったとみなす"
      t.integer :input_tokens, comment: "入力のトークン数。NULL は応答がない"
      t.integer :output_tokens, comment: "出力のトークン数。考えた分も含む。NULL は応答がない"
      t.text :error, comment: "紙面にできなかった理由。NULL は失敗していない"
      t.datetime :finished_at, comment: "NULL は終わっていないか、途中で止まった"
      t.timestamps
    end
  end
end
