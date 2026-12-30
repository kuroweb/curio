class CallFieldsTagsInComments < ActiveRecord::Migration[8.1]
  PURPOSES = "edition は紙面、article_digest は記事の要点、topic_deep_dive は話題の深掘り、" \
             "edition_recomposition は紙面の手動の組み直し、recomposed_topic_deep_dive は組み直した紙面の話題の深掘り、" \
             "article_translation は記事の日本語訳、article_detailed_digest は記事の詳しい要点、".freeze

  def change
    change_table_comment :fields, from: "記事が何についてのものかを表す分野", to: "記事が何についてのものかを表すタグ"
    change_table_comment :article_fields, from: "記事に付けた分野", to: "記事に付けたタグ"
    change_table_comment :edition_field_settings, from: "紙面の重要度を判断するときに重視する分野の、画面での指定。1行だけを持つ",
                                                  to: "紙面の重要度を判断するときに重視するタグの、画面での指定。1行だけを持つ"

    change_column_comment :article_digests, :labeled_at, from: "種類と分野を付けるかどうかが決まった日時。NULL は決まっていない",
                                                         to: "タグを付けるかどうかが決まった日時。NULL は決まっていない"
    change_column_comment :article_fields, :article_id, from: "分野を付けた記事", to: "タグを付けた記事"
    change_column_comment :article_fields, :field_id, from: "付けた分野", to: "付けたタグ"
    change_column_comment :article_fields, :position, from: "記事の中での順番。1は最も当てはまる分野",
                                                      to: "記事の中での順番。1は最も当てはまるタグ"
    change_column_comment :edition_field_settings, :names, from: "重視する分野の名前。足した順。空は指定していない",
                                                           to: "重視するタグの名前。足した順。空は指定していない"
    change_column_comment :fields, :excluded, from: "利用者が除外した分野。記事のラベルと絞り込みに出さず、LLM が書いても付けない",
                                              to: "利用者が除外したタグ。記事と絞り込みに出さず、LLM が書いても付けない"
    change_column_comment :llm_calls, :purpose, from: "#{PURPOSES}article_field_discovery は新しい分野を探す呼び出し",
                                                to: "#{PURPOSES}article_field_discovery は新しいタグを探す呼び出し"
  end
end
