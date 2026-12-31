# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_31_000010) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "pg_trgm"

  create_table "article_contents", comment: "記事の本文", force: :cascade do |t|
    t.bigint "article_id", null: false, comment: "本文を抜き出した記事"
    t.text "body", comment: "取得した応答にあった本文か要約。HTML のタグを除いたテキスト。NULL は応答になかった"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "page_body", comment: "記事のページから抜き出した本文。長いページでは途中まで。NULL は、読んでいないか、本文が見つかっていない"
    t.text "body_html", comment: "取得した応答にあった本文を、許可したタグと属性だけで組み立て直した HTML。文字の数で20,000文字まで。NULL は、応答になかったか、要約とみなした"
    t.text "page_body_html", comment: "記事のページの本文を、body_html と同じ形で書いたもの。続きのページの分も含む。文字の数で20,000文字まで。NULL は、読んでいないか、本文が見つかっていない"
    t.index ["article_id"], name: "index_article_contents_on_article_id", unique: true
  end

  create_table "article_digests", comment: "記事に何が書いてあるかを、LLM が日本語でまとめた要点", force: :cascade do |t|
    t.bigint "article_id", null: false, comment: "まとめた記事"
    t.text "title", comment: "日本語に訳した題名。NULL は、書き終えていないか、元の題名が日本語か、訳さずに残す題名"
    t.text "summary", comment: "要点。NULL は、書き終えていないか、材料が足りずに書けない"
    t.integer "attempt_count", default: 0, null: false, comment: "LLM に渡した回数"
    t.datetime "finished_at", comment: "書けるかどうかが決まった日時。NULL は決まっていない"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "labeled_at", comment: "タグを付けるかどうかが決まった日時。NULL は決まっていない"
    t.index ["article_id"], name: "index_article_digests_on_article_id", unique: true
  end

  create_table "article_fields", comment: "記事に付けたタグ", force: :cascade do |t|
    t.bigint "article_id", null: false, comment: "タグを付けた記事"
    t.bigint "field_id", null: false, comment: "付けたタグ"
    t.integer "position", null: false, comment: "記事の中での順番。1は最も当てはまるタグ"
    t.datetime "created_at", null: false
    t.index ["article_id", "field_id"], name: "index_article_fields_on_article_id_and_field_id", unique: true
    t.index ["field_id"], name: "index_article_fields_on_field_id"
  end

  create_table "article_images", comment: "本文の画像のうち、元のページに大きさが書かれていないものと、調べた大きさ", force: :cascade do |t|
    t.bigint "article_id", null: false, comment: "本文にこの画像がある記事"
    t.text "url", null: false, comment: "本文の HTML に書いてある画像の URL"
    t.integer "width", comment: "画像の幅（ピクセル）。NULL は、調べていないか、分からなかった"
    t.integer "height", comment: "画像の高さ（ピクセル）。NULL は、調べていないか、分からなかった"
    t.datetime "next_fetch_at", comment: "次に大きさを調べに行く時刻。NULL は調べに行く予定がない"
    t.integer "attempt_count", default: 0, null: false, comment: "調べに行った回数"
    t.text "last_error", comment: "最後に調べられなかった理由。NULL は失敗していない"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "article_id, md5(url)", name: "index_article_images_on_article_id_and_url", unique: true
    t.index ["next_fetch_at"], name: "index_article_images_on_next_fetch_at"
  end

  create_table "article_previews", comment: "記事の冒頭の文章と、サムネイルを取るための状況", force: :cascade do |t|
    t.bigint "article_id", null: false, comment: "冒頭の文章を出す記事"
    t.text "excerpt", comment: "冒頭の文章。HTML のタグを除いたテキスト。NULL は取れていない"
    t.text "image_url", comment: "RSS か記事のページが示した画像の URL。NULL は見つかっていない"
    t.datetime "page_read_at", comment: "記事のページを読み終えた日時。読み取れずにあきらめたときも入る。NULL は読み終えていない"
    t.datetime "next_fetch_at", comment: "次に記事のページか画像を取りに行く時刻。NULL は取りに行くものがない"
    t.integer "attempt_count", default: 0, null: false, comment: "いま取りに行っている記事のページか画像を試した回数"
    t.text "last_error", comment: "最後に記事のページか画像を取れなかった理由。NULL は失敗していない"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "next_page_url", comment: "まだ読んでいない、記事の続きのページの URL。NULL は続きがない"
    t.text "page_error", comment: "記事のページを読めずにあきらめた理由。続きのページは含まない。NULL はあきらめていない"
    t.index ["article_id"], name: "index_article_previews_on_article_id", unique: true
    t.index ["next_fetch_at"], name: "index_article_previews_on_next_fetch_at"
  end

  create_table "article_reading_aids", comment: "記事を読む助けとして、頼まれてから LLM が書いた日本語訳か詳しい要点", force: :cascade do |t|
    t.bigint "article_id", null: false, comment: "読む記事"
    t.string "kind", null: false, comment: "translation は日本語訳、detailed_digest は詳しい要点"
    t.string "source_digest", null: false, comment: "材料にした本文の SHA-256（16進）。いまの本文と違えば、本文が変わる前に書いたもの"
    t.jsonb "content", comment: "LLM が書いたもの。translation は訳した本文（body）、detailed_digest は書いてあること（points）、新しいこと（novelty）、言葉の補足（terms）。NULL は書き終えていない"
    t.text "error", comment: "書けなかった理由。NULL は失敗していない"
    t.datetime "started_at", comment: "NULL は始まっていない"
    t.datetime "finished_at", comment: "NULL は終わっていないか、途中で止まった"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["article_id", "kind"], name: "index_article_reading_aids_on_article_id_and_kind", unique: true
  end

  create_table "article_search_texts", comment: "記事を言葉で探すためのテキスト", force: :cascade do |t|
    t.bigint "article_id", null: false, comment: "探す記事"
    t.text "body", null: false, comment: "題名、冒頭の文章、本文を改行でつなぎ、NFKC で正規化して小文字にし、ASCII でない文字を2つずつ並べ、英数字の並びの前に空白を入れたもの"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["article_id"], name: "index_article_search_texts_on_article_id", unique: true
    t.index ["body"], name: "index_article_search_texts_on_body", opclass: :gin_trgm_ops, using: :gin
  end

  create_table "article_social_counts", comment: "記事に相手のサービスで付いた、いいねやブックマークの数。種類ごとに1行", force: :cascade do |t|
    t.bigint "article_id", null: false, comment: "数が付いた記事"
    t.string "kind", null: false, comment: "zenn_like は Zenn のいいね、qiita_like は Qiita のいいね、hatena_bookmark は、はてなブックマークの数、hacker_news_point は Hacker News のポイント"
    t.integer "count", comment: "最後に受け取った数。NULL は、まだ受け取っていない"
    t.datetime "counted_at", comment: "count を最後に受け取った日時。NULL は、まだ受け取っていない"
    t.datetime "next_fetch_at", comment: "次に数を取りに行く時刻。NULL は、取りに行く予定がないか、情報源の応答に数が入っている種類"
    t.text "last_error", comment: "最後に数を取れなかった理由。NULL は失敗していない"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["article_id", "kind"], name: "index_article_social_counts_on_article_id_and_kind", unique: true
    t.index ["next_fetch_at"], name: "index_article_social_counts_on_next_fetch_at"
  end

  create_table "article_tab_fields", comment: "タブに選んだタグ", force: :cascade do |t|
    t.bigint "article_tab_id", null: false, comment: "タグを選んだタブ"
    t.bigint "field_id", null: false, comment: "選んだタグ"
    t.datetime "created_at", null: false
    t.index ["article_tab_id", "field_id"], name: "index_article_tab_fields_on_article_tab_id_and_field_id", unique: true
    t.index ["field_id"], name: "index_article_tab_fields_on_field_id"
  end

  create_table "article_tab_sources", comment: "タブに選んだ情報源", force: :cascade do |t|
    t.bigint "article_tab_id", null: false, comment: "情報源を選んだタブ"
    t.bigint "source_id", null: false, comment: "選んだ情報源"
    t.datetime "created_at", null: false
    t.index ["article_tab_id", "source_id"], name: "index_article_tab_sources_on_article_tab_id_and_source_id", unique: true
    t.index ["source_id"], name: "index_article_tab_sources_on_source_id"
  end

  create_table "article_tabs", comment: "名前を付けた記事の集まり。選んだタグか情報源の、どれかに当たる記事が入る", force: :cascade do |t|
    t.text "name", null: false, comment: "利用者が付けた名前"
    t.integer "position", null: false, comment: "並べる順番。1から始まる"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "article_thumbnails", comment: "記事のサムネイル", force: :cascade do |t|
    t.bigint "article_id", null: false, comment: "画像を示した記事"
    t.binary "image", null: false, comment: "縮小した WebP の画像"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["article_id"], name: "index_article_thumbnails_on_article_id", unique: true
  end

  create_table "articles", comment: "同じ URL の掲載を1つに束ねた記事", force: :cascade do |t|
    t.text "normalized_url", comment: "表記の揺れと計測用のパラメータを除いた URL。NULL は URL のない記事"
    t.text "title", null: false, comment: "最後に取得したときの題名"
    t.datetime "published_at", comment: "相手サイトが示した公開日時。間違っていることもある。NULL は不明"
    t.datetime "first_seen_at", null: false, comment: "curio が初めて見た日時"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.virtual "posted_at", type: :datetime, null: false, comment: "新着順の並びに使う日時。公開日時が不明か、初めて見た日時より後なら、初めて見た日時", as: "LEAST(published_at, first_seen_at)", stored: true
    t.datetime "read_at", comment: "既読にした日時。reactions の最後の記録と揃える。NULL は未読"
    t.datetime "saved_at", comment: "「あとで読む」に取っておいた日時。NULL は取っておいていない"
    t.index ["normalized_url"], name: "index_articles_on_normalized_url", unique: true
    t.index ["posted_at", "id"], name: "index_articles_on_posted_at_and_id"
    t.index ["posted_at", "id"], name: "index_articles_on_posted_at_and_id_unread", where: "(read_at IS NULL)"
    t.index ["saved_at", "id"], name: "index_articles_on_saved_at_and_id", where: "(saved_at IS NOT NULL)"
  end

  create_table "edition_articles", comment: "紙面の候補にした記事", force: :cascade do |t|
    t.bigint "edition_id", null: false, comment: "候補にした紙面"
    t.bigint "article_id", null: false, comment: "候補の記事"
    t.bigint "edition_topic_id", comment: "記事を載せた話題。NULL は載せていない"
    t.integer "position", comment: "話題の中での順番。1は代表の記事。NULL は載せていない"
    t.boolean "omitted", default: false, null: false, comment: "候補が多すぎて、LLM に渡さなかったか"
    t.datetime "created_at", null: false
    t.index ["article_id"], name: "index_edition_articles_on_article_id"
    t.index ["edition_id", "article_id"], name: "index_edition_articles_on_edition_id_and_article_id", unique: true
    t.index ["edition_topic_id"], name: "index_edition_articles_on_edition_topic_id"
  end

  create_table "edition_field_settings", comment: "紙面の重要度を判断するときに重視するタグの、画面での指定。1行だけを持つ", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "names", default: [], null: false, comment: "重視するタグの名前。足した順。空は指定していない", array: true
  end

  create_table "edition_recompositions", comment: "紙面の手動の組み直しの1回ごとの記録", force: :cascade do |t|
    t.date "issued_on", null: false, comment: "組む紙面の日付。日本時間"
    t.text "error", comment: "組めなかった理由。NULL は失敗していない"
    t.datetime "started_at", comment: "NULL は始まっていない"
    t.datetime "finished_at", comment: "NULL は終わっていないか、途中で止まった"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["issued_on"], name: "index_edition_recompositions_on_issued_on", unique: true, where: "(finished_at IS NULL)"
  end

  create_table "edition_topics", comment: "紙面に載せた話題", force: :cascade do |t|
    t.bigint "edition_id", null: false, comment: "話題を載せた紙面"
    t.string "section", null: false, comment: "front は一面、main は主な話題、brief はその他の話題"
    t.integer "position", null: false, comment: "紙面の中での順番。1から始まる"
    t.text "headline", null: false, comment: "LLM が書いた見出し"
    t.text "summary", comment: "LLM が書いた要約。NULL はその他の話題"
    t.text "reason", comment: "LLM が書いた、重要と見た理由。NULL はその他の話題"
    t.datetime "created_at", null: false
    t.index ["edition_id", "position"], name: "index_edition_topics_on_edition_id_and_position", unique: true
  end

  create_table "editions", comment: "「今日」の1日分の紙面", force: :cascade do |t|
    t.date "issued_on", null: false, comment: "日本時間の日付"
    t.string "status", null: false, comment: "composing は組んでいる途中、published は組み終えた、no_candidates は候補の記事がまだない、not_configured は Claude のトークンが未設定、failed は決めた回数だけ失敗した"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["issued_on"], name: "index_editions_on_issued_on", unique: true
  end

  create_table "entries", comment: "情報源への記事の掲載。同じ記事が複数の情報源に載ることがある", force: :cascade do |t|
    t.bigint "source_id", null: false, comment: "記事を載せた情報源"
    t.bigint "article_id", null: false, comment: "掲載を束ねた記事"
    t.string "identifier", null: false, comment: "guid:<GUID>、なければ url:<正規化した URL>、それもなければ hash:<内容の SHA-256>。長い値は SHA-256 にする"
    t.text "url", comment: "掲載された元の URL。NULL は URL のない掲載"
    t.text "title", null: false, comment: "この情報源に載った題名"
    t.datetime "published_at", comment: "相手サイトが示した公開日時。NULL は不明"
    t.datetime "first_seen_at", null: false, comment: "この情報源で curio が初めて見た日時"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["article_id"], name: "index_entries_on_article_id"
    t.index ["source_id", "article_id"], name: "index_entries_on_source_id_and_article_id"
    t.index ["source_id", "identifier"], name: "index_entries_on_source_id_and_identifier", unique: true
  end

  create_table "excluded_sites", comment: "記事を取り込まないサイト", force: :cascade do |t|
    t.string "domain", null: false, comment: "ドメイン。サブドメインも含めて当てはめる。小文字で、先頭の「www.」と末尾の「.」は除く"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["domain"], name: "index_excluded_sites_on_domain", unique: true
  end

  create_table "fetch_histories", comment: "取得の1回ごとの結果", force: :cascade do |t|
    t.bigint "source_id", null: false, comment: "取得した情報源"
    t.string "result", null: false, comment: "changed は本文が変わった、unchanged は変わらなかった、failed は失敗した"
    t.integer "item_count", comment: "読み取れた件数。変わらなかったときは前回の件数。NULL は読み取れなかった"
    t.integer "new_item_count", comment: "新着の件数。NULL は読み取れなかった"
    t.boolean "all_items_new", default: false, null: false, comment: "全件が新着で、取りこぼした疑いがあるか"
    t.integer "duration_ms", null: false, comment: "取得の開始から保存の直前までの時間（ミリ秒）"
    t.text "error", comment: "失敗の理由。NULL は失敗していない"
    t.datetime "created_at", null: false
    t.index ["source_id"], name: "index_fetch_histories_on_source_id"
  end

  create_table "fetch_results", comment: "取得した応答。同じ情報源の同じ本文は1行にまとめる", force: :cascade do |t|
    t.bigint "source_id", null: false, comment: "取得した情報源"
    t.text "url", null: false, comment: "リダイレクトをたどった後の URL"
    t.binary "body", null: false, comment: "圧縮を解いた応答の本文"
    t.string "content_digest", null: false, comment: "本文の SHA-256（16進）"
    t.jsonb "headers", default: {}, null: false, comment: "応答のヘッダー。名前は小文字。Set-Cookie は除く"
    t.datetime "fetched_at", null: false, comment: "この本文を最後に受け取った日時"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["fetched_at"], name: "index_fetch_results_on_fetched_at"
    t.index ["source_id", "content_digest"], name: "index_fetch_results_on_source_id_and_content_digest", unique: true
  end

  create_table "fields", comment: "記事が何についてのものかを表すタグ", force: :cascade do |t|
    t.text "name", null: false, comment: "LLM が最初に書いたとおりの名前か、利用者が付けた名前"
    t.text "normalized_name", null: false, comment: "全角と半角、大文字と小文字、空白の違いを除いた名前"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "excluded", default: false, null: false, comment: "利用者が除外したタグ。記事と絞り込みに出さず、LLM が書いても付けない"
    t.integer "tab_position", comment: "利用者が選んだ、タブに並べる順番。1から始まる。NULL はタブに出さない"
    t.index ["normalized_name"], name: "index_fields_on_normalized_name", unique: true
  end

  create_table "llm_calls", comment: "LLM の呼び出しの1回ごとの記録", force: :cascade do |t|
    t.bigint "edition_id", comment: "組もうとした紙面。NULL は定期の実行で紙面を組む呼び出しではない"
    t.string "model", null: false, comment: "モデルの ID"
    t.string "prompt_version", null: false, comment: "system prompt と JSON Schema の SHA-256（16進）の先頭12文字"
    t.decimal "cost_usd", precision: 10, scale: 6, comment: "Claude Code が見積もった金額（米ドル）。請求される額ではない。NULL は応答がない"
    t.integer "input_tokens", comment: "入力のトークン数。キャッシュの分も含む。NULL は応答がない"
    t.integer "output_tokens", comment: "出力のトークン数。考えた分も含む。NULL は応答がない"
    t.text "error", comment: "結果を使えなかった理由。NULL は失敗していない"
    t.datetime "finished_at", comment: "NULL は終わっていないか、途中で止まった"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "purpose", default: "edition", null: false, comment: "edition は紙面、article_digest は記事の要点、topic_deep_dive は話題の深掘り、edition_recomposition は紙面の手動の組み直し、recomposed_topic_deep_dive は組み直した紙面の話題の深掘り、article_translation は記事の日本語訳、article_detailed_digest は記事の詳しい要点、article_field_discovery は新しいタグを探す呼び出し"
    t.index ["edition_id"], name: "index_llm_calls_on_edition_id"
    t.check_constraint "purpose::text <> 'edition'::text OR edition_id IS NOT NULL", name: "llm_calls_edition_id_required_for_edition"
  end

  create_table "reactions", comment: "記事への反応の1回ごとの記録。上書きせずに追記する", force: :cascade do |t|
    t.bigint "article_id", null: false, comment: "反応を付けた記事"
    t.string "kind", null: false, comment: "opened は元のページを開いた、read は開かずに既読にした、unread は未読に戻した"
    t.datetime "created_at", null: false
    t.index ["article_id"], name: "index_reactions_on_article_id"
  end

  create_table "sites", comment: "接続の間隔を守る相手サイト。同じホストの情報源が共有する", force: :cascade do |t|
    t.string "host", null: false, comment: "ホスト名。小文字にし、末尾の「.」は除く"
    t.datetime "next_available_at", null: false, comment: "次に接続してよい時刻"
    t.datetime "leased_until", comment: "接続中の処理が使える期限。NULL は接続中でない"
    t.datetime "last_turn_at", comment: "接続を待つ処理に最後に割り当てた順番の時刻。NULL は割り当てたことがない"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["host"], name: "index_sites_on_host", unique: true
  end

  create_table "solid_queue_batch_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.bigint "batch_id", null: false
    t.datetime "created_at", null: false
    t.index ["batch_id"], name: "index_solid_queue_batch_executions_on_batch_id"
    t.index ["job_id"], name: "index_solid_queue_batch_executions_on_job_id", unique: true
  end

  create_table "solid_queue_batches", force: :cascade do |t|
    t.string "active_job_batch_id"
    t.string "description"
    t.text "on_finish"
    t.text "on_success"
    t.text "on_failure"
    t.text "metadata"
    t.integer "total_jobs", default: 0, null: false
    t.integer "completed_jobs", default: 0, null: false
    t.integer "failed_jobs", default: 0, null: false
    t.datetime "enqueued_at"
    t.datetime "finished_at"
    t.datetime "failed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["active_job_batch_id"], name: "index_solid_queue_batches_on_active_job_batch_id", unique: true
    t.index ["finished_at"], name: "index_solid_queue_batches_on_finished_at"
  end

  create_table "solid_queue_blocked_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.string "concurrency_key", null: false
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.index ["concurrency_key", "priority", "job_id"], name: "index_solid_queue_blocked_executions_for_release"
    t.index ["expires_at", "concurrency_key"], name: "index_solid_queue_blocked_executions_for_maintenance"
    t.index ["job_id"], name: "index_solid_queue_blocked_executions_on_job_id", unique: true
  end

  create_table "solid_queue_claimed_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.bigint "process_id"
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_claimed_executions_on_job_id", unique: true
    t.index ["process_id", "job_id"], name: "index_solid_queue_claimed_executions_on_process_id_and_job_id"
  end

  create_table "solid_queue_failed_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.text "error"
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_failed_executions_on_job_id", unique: true
  end

  create_table "solid_queue_jobs", force: :cascade do |t|
    t.string "queue_name", null: false
    t.string "class_name", null: false
    t.text "arguments"
    t.integer "priority", default: 0, null: false
    t.string "active_job_id"
    t.datetime "scheduled_at"
    t.datetime "finished_at"
    t.string "concurrency_key"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "batch_id"
    t.index ["active_job_id"], name: "index_solid_queue_jobs_on_active_job_id"
    t.index ["batch_id"], name: "index_solid_queue_jobs_on_batch_id"
    t.index ["class_name"], name: "index_solid_queue_jobs_on_class_name"
    t.index ["finished_at"], name: "index_solid_queue_jobs_on_finished_at"
    t.index ["queue_name", "finished_at"], name: "index_solid_queue_jobs_for_filtering"
    t.index ["scheduled_at", "finished_at"], name: "index_solid_queue_jobs_for_alerting"
  end

  create_table "solid_queue_pauses", force: :cascade do |t|
    t.string "queue_name", null: false
    t.datetime "created_at", null: false
    t.index ["queue_name"], name: "index_solid_queue_pauses_on_queue_name", unique: true
  end

  create_table "solid_queue_processes", force: :cascade do |t|
    t.string "kind", null: false
    t.datetime "last_heartbeat_at", null: false
    t.bigint "supervisor_id"
    t.integer "pid", null: false
    t.string "hostname"
    t.text "metadata"
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.index ["last_heartbeat_at"], name: "index_solid_queue_processes_on_last_heartbeat_at"
    t.index ["name", "supervisor_id"], name: "index_solid_queue_processes_on_name_and_supervisor_id", unique: true
    t.index ["supervisor_id"], name: "index_solid_queue_processes_on_supervisor_id"
  end

  create_table "solid_queue_ready_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_ready_executions_on_job_id", unique: true
    t.index ["priority", "job_id"], name: "index_solid_queue_poll_all"
    t.index ["queue_name", "priority", "job_id"], name: "index_solid_queue_poll_by_queue"
  end

  create_table "solid_queue_recurring_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "task_key", null: false
    t.datetime "run_at", null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_recurring_executions_on_job_id", unique: true
    t.index ["task_key", "run_at"], name: "index_solid_queue_recurring_executions_on_task_key_and_run_at", unique: true
  end

  create_table "solid_queue_recurring_tasks", force: :cascade do |t|
    t.string "key", null: false
    t.string "schedule", null: false
    t.string "command", limit: 2048
    t.string "class_name"
    t.text "arguments"
    t.string "queue_name"
    t.integer "priority", default: 0
    t.boolean "static", default: true, null: false
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_solid_queue_recurring_tasks_on_key", unique: true
    t.index ["static"], name: "index_solid_queue_recurring_tasks_on_static"
  end

  create_table "solid_queue_scheduled_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.datetime "scheduled_at", null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_scheduled_executions_on_job_id", unique: true
    t.index ["scheduled_at", "priority", "job_id"], name: "index_solid_queue_dispatch_all"
  end

  create_table "solid_queue_semaphores", force: :cascade do |t|
    t.string "key", null: false
    t.integer "value", default: 1, null: false
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["expires_at"], name: "index_solid_queue_semaphores_on_expires_at"
    t.index ["key", "value"], name: "index_solid_queue_semaphores_on_key_and_value"
    t.index ["key"], name: "index_solid_queue_semaphores_on_key", unique: true
  end

  create_table "sources", comment: "記事を集める情報源", force: :cascade do |t|
    t.string "name", null: false, comment: "利用者が付けた名前"
    t.text "url", null: false, comment: "取得する URL。フラグメントは除く。Hacker News では、検索の条件から作る"
    t.string "fetch_method", default: "rss", null: false, comment: "取得方法。rss は RSS と Atom の両方、html は記事の一覧の Web ページ、hacker_news は Hacker News の投稿の検索"
    t.integer "fetch_interval_minutes", comment: "固定した取得間隔（分）。NULL は投稿頻度から自動で決める"
    t.boolean "enabled", default: true, null: false, comment: "false は休止中"
    t.datetime "next_fetch_at", null: false, comment: "次に取得する予定の時刻。休止中は、再開したときにこの時刻から予定に戻る"
    t.datetime "fetch_queued_at", comment: "終わっていない取得のジョブが動く予定の時刻。NULL は待っている取得がない"
    t.datetime "last_succeeded_at", comment: "いまの URL で最後に取得に成功した時刻。変更がなかった取得も含む"
    t.integer "item_count", comment: "最後に読み取れた件数。NULL は、いまの URL で読み取れたことがない"
    t.integer "new_item_count", comment: "最後に読み取れた取得での新着の件数。変更がなければ 0"
    t.boolean "all_items_new", default: false, null: false, comment: "最後に読み取れた取得が全件新着で、取りこぼした疑いがあるか"
    t.integer "failure_count", default: 0, null: false, comment: "連続で失敗した回数。プロキシの失敗は数えない"
    t.integer "empty_count", default: 0, null: false, comment: "0件が連続した回数"
    t.text "last_error", comment: "最後の取得が失敗した理由。NULL は失敗していない"
    t.text "etag", comment: "相手サイトが最後に返した ETag"
    t.text "last_modified", comment: "相手サイトが最後に返した Last-Modified の値そのまま"
    t.string "content_digest", comment: "最後に読み取れた応答の本文の SHA-256（16進）"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "read_article_pages", default: true, null: false, comment: "取得した応答で足りないときに、記事のページも読むか"
    t.string "search_query", comment: "Hacker News の投稿を探す検索語。NULL は、検索語で絞らないか、Hacker News でない"
    t.integer "min_points", comment: "Hacker News の投稿のポイントの下限。NULL は Hacker News でない"
    t.string "search_attribute", default: "title", null: false, comment: "検索語を探す場所。title は投稿の題名、url は投稿のリンク先の URL。Hacker News でなければ使わない"
    t.string "link_selector", comment: "一覧のページで、記事へのリンクに当てはまる CSS セレクター。NULL は Web ページでない"
    t.boolean "trending", default: false, null: false, comment: "話題になってから記事が載る、トレンドの情報源か"
    t.index ["next_fetch_at"], name: "index_sources_on_next_fetch_at", where: "enabled"
    t.index ["url"], name: "index_sources_on_url", unique: true
  end

  create_table "trial_fetches", comment: "情報源を登録する前の試し取得", force: :cascade do |t|
    t.text "url", null: false, comment: "取得する URL。フラグメントは除く。Hacker News では、検索の条件から作る"
    t.datetime "finished_at", comment: "NULL は終わっていない"
    t.integer "item_count", comment: "読み取れた件数。NULL は終わっていないか、失敗した"
    t.jsonb "titles", default: [], null: false, comment: "読み取れた記事の題名。先頭の一部だけを持つ"
    t.text "error", comment: "失敗の理由。NULL は失敗していない"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "fetch_method", default: "rss", null: false, comment: "取得方法。値は sources と同じ"
    t.string "link_selector", comment: "一覧のページで、記事へのリンクに当てはまる CSS セレクター。NULL は Web ページでない"
    t.index ["created_at"], name: "index_trial_fetches_on_created_at"
  end

  create_table "worker_heartbeats", comment: "worker の稼働の記録。全ワーカーで1行だけを持つ", force: :cascade do |t|
    t.datetime "processed_at", null: false, comment: "いずれかの worker が最後に定期タスクを処理した時刻"
  end

  add_foreign_key "article_contents", "articles"
  add_foreign_key "article_digests", "articles", on_delete: :cascade
  add_foreign_key "article_fields", "articles", on_delete: :cascade
  add_foreign_key "article_fields", "fields"
  add_foreign_key "article_images", "articles", on_delete: :cascade
  add_foreign_key "article_previews", "articles", on_delete: :cascade
  add_foreign_key "article_reading_aids", "articles"
  add_foreign_key "article_search_texts", "articles", on_delete: :cascade
  add_foreign_key "article_social_counts", "articles", on_delete: :cascade
  add_foreign_key "article_tab_fields", "article_tabs", on_delete: :cascade
  add_foreign_key "article_tab_fields", "fields"
  add_foreign_key "article_tab_sources", "article_tabs", on_delete: :cascade
  add_foreign_key "article_tab_sources", "sources", on_delete: :cascade
  add_foreign_key "article_thumbnails", "articles", on_delete: :cascade
  add_foreign_key "edition_articles", "articles", on_delete: :cascade
  add_foreign_key "edition_articles", "edition_topics"
  add_foreign_key "edition_articles", "editions"
  add_foreign_key "edition_topics", "editions"
  add_foreign_key "entries", "articles"
  add_foreign_key "entries", "sources"
  add_foreign_key "fetch_histories", "sources"
  add_foreign_key "fetch_results", "sources"
  add_foreign_key "llm_calls", "editions"
  add_foreign_key "reactions", "articles"
  add_foreign_key "solid_queue_batch_executions", "solid_queue_batches", column: "batch_id", on_delete: :cascade
  add_foreign_key "solid_queue_batch_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_blocked_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_claimed_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_failed_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_ready_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_recurring_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_scheduled_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
end
