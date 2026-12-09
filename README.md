# fukui-saigai-shien — お問い合わせチャット

外部のサイトに **1行貼るだけ** で動く、お問い合わせチャットです。
最初のお客さんは「福井県大雨被災事業者再建支援補助金」の運営事務局です。

```html
<script src="https://urala-apps.github.io/fukui-saigai-shien/w.js" data-id="saigai" async></script>
```

お客さんが触るのはこの1行だけです。答えの中身・色・問い合わせ先は、このリポジトリの設定を直せば反映されます。

## 仕組み

```
お客さんのサイト ──1行──▶ w.js（GitHub Pages から配る）
                              │ bots/<id>.json を読む
                              ├─ api が空 → FAQ から近い答えを選ぶ（費用0円）
                              └─ api あり → Edge Function → Claude（資料の中だけで答える）
```

| ファイル | 中身 |
|---|---|
| `w.js` | 小窓の本体。Shadow DOM の中に作るので、お客さんのサイトの CSS とぶつからない |
| `bots/<id>.json` | お客さんごとの設定（名前・色・あいさつ・問い合わせ先・FAQ・置いてよいドメイン・月の上限） |
| `bots/<id>.*.txt` | AI に読ませる資料（`knowledge` に書いたもの）。管理者ページから新しい版を上げると、そちらが使われる |
| `kanri-*/` | 管理者ページ（名前で当てられないフォルダ名）。募集要項・交付要領・様式・その他の公式資料（PDF・Word・テキスト）、公式サイト①②（URL）、Q&A（公開／非公開）を登録する。前の版に戻せる。ファイルはブラウザの中で文章にして、Supabase の `chat_docs` 表に入れる |
| `supabase/functions/chat/` | AI で答える Edge Function（Claude Haiku 5.5） |
| `supabase/migrations/` | お客さんごとの月の回数（`chat_usage`）、公開しない参考メモ（`chat_notes`。管理者ページができてからは `chat_docs` の「取り扱い」を使う）、管理者ページから上げた資料（`chat_docs`）と管理者（`chat_admins`）、質問と答えの記録（`chat_logs`、保存期間は無制限）の表 |
| `index.html` | 見本のページ（右端に「AIに質問する」のタブが出る） |

## 書き方の決まり

- 答えは **資料（公募要領など）にある事実だけ**。FAQ には出典（例：公募要領 P.5）を付ける
- 個別の案件が対象になるかの判断はしない。窓口（電話・メール）へ案内する
- 小窓には「自動の案内で、最終的な判断は審査による」旨を出す（`notice`）
- 公式の資料に書いていない取り扱いは、個人名・会社名・電話番号を除いて、管理者ページの Q&A に **非公開** で入れる（Supabase の `chat_docs` 表に入る。リポジトリには置かない）。AI はこれも答えに使うが、出どころは利用者に言わない。前の作りの「取り扱い」（文章）は、Q&A に移すまでそのまま AI に渡している

## 管理者ページ

- URL はこのリポジトリの `kanri-` で始まるフォルダ（管理者にだけ伝える。検索には出さない）
- ログインは Supabase Auth のメールアドレスとパスワード。管理者は `chat_admins` 表に入れたアドレスだけ（アドレスはリポジトリに書かない）
- 登録したものは、遅くとも2分ほどで答えに使われる。種類ごとに一番新しい版を使い、前の版は「この版に戻す」で戻せる
- まだ登録していない枠は、`bots/<id>.json` の `docs`（最初に置いたファイル）・`sites`・`faq` を使う
- Q&A の「公開」に印があるものは、AI につながらないときの「よくある質問」として画面にも出る。印のないものは AI の答えにだけ使う
- 同じ管理者ページの作りを、デジタル支援事務局（urala-apps/fukui-digital-shien）・働く環境整備でも使っている

## お客さんを足す

1. `bots/<新しい id>.json` を作る（`bots/saigai.json` をまねる）
2. `allowed_origins` に、置くサイトの URL（`https://〜` まで）を書く
3. お客さんに1行を渡す（`data-id` を新しい id に）

## AI で答えるようにする

1. Supabase に `supabase/migrations/` を当て、`supabase/functions/chat` をデプロイする
2. Edge Function の環境変数：`ANTHROPIC_API_KEY`、`BOTS_BASE`（w.js の配信元。`https://urala-apps.github.io/fukui-saigai-shien/`）
3. `bots/<id>.json` の `api` に Edge Function の URL を書く

AI がつながらないとき・月の上限を超えたときは、自動で FAQ の答えに切り替わります。
API の鍵はリポジトリに書かないこと。

## ふくいＤＸ加速化補助金（`dx`）

```html
<script src="https://urala-apps.github.io/fukui-saigai-shien/w.js" data-id="dx" async></script>
```

- 見本：`dx.html`。設定：`bots/dx.json`。資料：`bots/dx.koubo.txt`（チラシ・募集要領）、`dx.koufu.txt`（交付要領）、`dx.manual.txt`（交付事務マニュアル）、`dx.shishutsu.txt`（採択者向け説明資料・補助対象経費の支出管理について）、`dx.yoshiki.txt`（様式第１〜第１５）
- 資料の元は Google ドライブ「デジタル支援事務局/01_ふくいDX加速化補助金/01_要領・様式」の PDF・docx（`pdftotext -layout`・`pandoc -t plain` でテキストにした）
- AI の関数は `supabase/functions/dx-chat`（`chat` を写して、資料の名前・出典の書き方・案内のしかたを DX 向けにしたもの。`bot` が `dx` のときだけ答える）。表は `chat` と共通
- 募集期間はチラシの延長後（６月３０日）、補助事業期間は令和９年１月３１日までで案内する（募集要領の本文と食い違う所は `dx.koubo.txt` の先頭に注記）

## 手元で見る

```sh
python3 -m http.server 8000   # http://localhost:8000/ を開く
```
