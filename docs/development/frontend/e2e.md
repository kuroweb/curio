# E2E テスト

画面を変える開発者と AI エージェント向けに、画面から Rails と DB までを通して確かめる E2E テストの流し方、失敗したときの調べ方、シナリオの書き方を解説する。

## 確かめる範囲

ブラウザで画面を操作し、nginx、Next.js、Rails、DB をつないだ動きを確かめる。関数や部品ごとの細かい動きは、Vitest と RSpec で確かめる。

worker は起動しないので、外部サイトへの取得と LLM の呼び出しは起きない。情報源から記事が届くまでの流れや、紙面の組み直しのように、worker が処理した結果は確かめない。

## 流す

ホストのリポジトリルートで実行する。

| やること | コマンド |
| --- | --- |
| すべて流す | `just test-e2e` |
| 説明文で絞って流す | `just test-e2e -g 'あとで読む'` |

- E2E 用のコンテナの起動から片付けまで行う。`db` と `frontend` は開発用のものを使い、終わっても止めない
- 毎回、E2E 専用の DB を作り直して[固定データ](../../../volumes/backend/spec/e2e/seed.rb)を入れる。開発用と RSpec 用の DB は変えない
- 不安定さを見るときは、`just test-e2e` ごと繰り返す。書き込むシナリオは固定データを1度で使い切るので、`--repeat-each` では2回目から失敗する
- 1つの DB を使うので、同じ作業ツリーで同時に2つ流さない。別の作業ツリーとは同時に流せる
- `just check` と CI には入っていない

## 失敗したとき

端末に、失敗した箇所と、E2E 用の api のログの末尾が出る。`volumes/frontend/test-results/` には、失敗したシナリオごとに次のファイルが残る。次に流すと消える。

| ファイル | 分かること |
| --- | --- |
| `error-context.md` | 失敗の内容と、そのときの画面の構造 |
| `trace.zip` | それまでの操作と通信の記録 |
| `test-failed-1.png` | そのときの画面の見た目 |

`trace.zip` は、次のコマンドで文字として読める。

```bash
docker compose run --rm --no-deps frontend npx playwright trace open 'test-results/<失敗したシナリオ>/trace.zip'
docker compose run --rm --no-deps frontend npx playwright trace actions
docker compose run --rm --no-deps frontend npx playwright trace requests
```

## シナリオの書き方

- `volumes/frontend/tests/e2e/` に、扱う画面や操作ごとに `*.spec.ts` として置く。
- 1つのシナリオに、利用者がやりたいことを1つ書く。説明文は、利用者に見える振る舞いで書く（[テストの説明文](../common/coding-conventions.md#テストの説明文)）。
- 要素は、role、ラベル、画面に出ている言葉で探す。CSS のクラス、`data-` の属性、HTML の構造では探さない。
- 画面を移ったら、移った先の見出しが出たことを確かめてから、次の操作をする。同じ名前のボタンが前の画面にもあると、移る前に押してしまう。ナビゲーションのリンクで移るときは、[`openScreen`](../../../volumes/frontend/tests/e2e/navigation.ts) を使う。
- 「ない」ことは、一覧が並んだことを確かめたあとで確かめる。読み込み中は1件も出ていないので、消えていなくても通ってしまう。
- 既読か「あとで読む」を変えて、画面を移るか一覧を読み直すときは、[`clickAndWaitForSave`](../../../volumes/frontend/tests/e2e/save.ts) で押す。画面は保存を待たずに変わるので、保存より先に読み直すと、変わる前の一覧が出る。
- 決まった秒数を待たない。`expect` は、画面に出るまで待つ。
- 日付の文字列では確かめない。年が変わると、表示に年が付く。
- 読むだけのシナリオは、本番の退行の確認にも使えるよう、固定データの題名を書かず、「見出しが1つ以上ある」のように書く。
- 書き込むシナリオは、それぞれ専用の記事や情報源を固定データに足して使い、ほかのシナリオの結果を変えない。
- シナリオは PC の幅で流れる。スマホ幅でも確かめるものには `{ tag: '@mobile' }` を付ける。先に流した幅で既読になるなど、変わった状態が結果に響くものは、固定データも幅ごとに分ける。
- 固定データは `volumes/backend/spec/support/` の関数で作り、日時を固定する。外部の画像の URL は入れない。
