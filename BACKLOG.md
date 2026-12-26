# 未実装・検討中（バックログ）

`CLAUDE.md` から切り出した（2026-12-26）。実装済みの行は外した。機能の相談・新機能に着手するときに読む。

| 機能 | 対象ファイル | ステータス |
|---|---|---|
| DE: LB未対戦優先落下順 | `tournament_de.html` | 📋 検討中 |
| 決まり手統計（ベイブレード別勝率） | `player_stats.html` | 🔍 調査中 |
| PeerJS 自動再接続ロジック | 全管理アプリ | 📋 検討中（`tournament_de_sub.html`→score.html/score_sub.htmlの SCORE LINK 接続のみ ✅ 実装済。`tbh_de_sub_score_links` に保存したコードで次回起動時に自動再接続。他アプリ・他接続経路は未着手） |
| BX-09 Battle Pass Bluetooth連携 | — | 🔍 Bluefy経由で調査中 |
| クラブ間リーグ提案 | `showcase.html` | 📋 企画中 |
| CXチャートの Base64 → iframe 分離（約552KB削減） | `tournament.html`, `tournament_de.html` | 📋 検討中 |
| `cx_parts_chart.html` の内容を正とする統合 | `cx_parts_chart.html` | 📋 検討中 |
| UI原則の既存箇所への段階適用（44px / focus-visible / on-color） | 操作系全ファイル | 📋 検討中 |

## 2026-12-26 の棚卸しで出た候補

大会一覧・更新履歴・運営メモから使用状況を推定して洗い出した。同日に実装した「保存失敗の通知」「大会状態の書き出し・読み込み」（`tournament.html` / `tournament_de.html`）と、不要ファイル3件の整理は外してある。

### 不要・凍結の候補

| 機能 | 対象ファイル | ステータス |
|---|---|---|
| チーム戦の親機・子機を凍結し、共通修正の同期対象から外す（チーム戦は 2025/12/13 が最後。使用の形跡なし＝推定） | `tournament_main.html`, `block.html` | 📋 検討中（凍結するかは要判断） |
| EVO 2026 専用版を凍結。EVO 2027 に出るなら、その時点の `tournament.html` から作り直す | `tournament_evo.html`, `lottery.html` | 📋 検討中（凍結するかは要判断） |
| 観客表示を凍結（`tag.html` 専用。2026-07-03 から更新なし） | `spectator.html` | 📋 検討中（タッグ戦をやるかで決める） |
| どこからも呼ばれていない締めの一言 `buildSummary`（48本）を削除 | `tournament.html`, `tournament_de.html`, `tournament_evo.html`, `freebattle.html`, `souatari.html` | 📋 検討中 |
| 紹介ページの扱い（どこからもリンクなし。DE・S.I.T・データ総研が載っていない）。クラブ間リーグを進めるなら作り直し、進めないなら凍結 | `showcase.html` | 📋 検討中 |
| ルール画像 `assets/waseda-tag-rules.png` が無い。置き直すか表示欄を消す | `tag.html` | 📋 検討中 |
| `PROMPT_DE_SYNC.md` を今も使うか確認 | `PROMPT_DE_SYNC.md` | 🔍 要確認 |

### 改修の候補

| 機能 | 対象ファイル | ステータス |
|---|---|---|
| 保存失敗の通知と状態の書き出し・読み込みを、残りの管理アプリにも入れる | `souatari.html`, `sit_battle.html`, `tag.html`, `freebattle.html` ほか | 📋 検討中 |
| 会場のネット不調への備え（Tailwind・PeerJS・html2canvas を CDN から読んでおり、オフラインの備えが無い。BeyHUD は 10/10 に同梱で対策済み） | 全管理アプリ | 📋 検討中 |
| DE の進行番号を 20人・24人以外にも出す（直前キャンセルで 22〜23人になると番号が出ない） | `tournament_de.html` | 📋 検討中 |
| 勝者取り消しの前に「この先の何試合が消えるか」を出す（いまは UNDO 15件でしか救えない） | `tournament_de.html` | 📋 検討中 |
| 最新ブレードの発売日表 `REPORT_BLADE_RELEASE_DATES` を、正本の `parts.csv` の発売日列に置き換える | `tournament.html`, `tournament_de.html`, 正本 `parts.csv` | 📋 検討中 |
| 32人以下で BYE 同士の試合ができる（8枠に6人など） | `tournament.html` | 📋 検討中 |
| 改行コードを LF に統一（CRLF が5ファイル。書き戻しで差分が約1万7千行になった経緯あり。1回だけ大きな差分が出る） | `tournament.html`, `freebattle.html`, `block.html`, `lottery.html`, `spectator.html` | 📋 検討中 |

### 追加の候補

| 機能 | 対象ファイル | ステータス |
|---|---|---|
| 予選サバイバル（2勝通過・2敗脱落）→本戦→リベンジの進行。10/24・12/5 は予選が紙で、10/24 は写真から38試合を読み取って入力した | 新規または `tournament.html` | 📋 検討中（この形式を続けるなら最優先） |
| Tonamel の CSV から BATCH IMPORT 用のテキストを直接作る（キャンセル除外・C待ち・名前末尾の空白・戦績非公開の「BLADER」置き換え） | `tournament.html`, `tournament_de.html` | 📋 検討中（CSV は個人情報。端末の中だけで処理する） |
| 大会前の点検画面（score との接続・`parts.csv` の新しさ・保存容量の残り・BeyHUD の期限・関係性データの取得） | 新規 | 📋 検討中 |
| DB DATA を書き出す前に不審なスコアを一覧で出す（連続入力・確定後の余分な1本・勝者と点数の食い違い） | `tournament.html`, `tournament_de.html` | 📋 検討中 |
| 動画チャプターの書き出し（NEXT BATTLE を送った時刻を覚えておく） | `tournament.html`, `tournament_de.html` | 📋 検討中 |

### 運用・コードの持ち方

| 機能 | 対象ファイル | ステータス |
|---|---|---|
| 共通関数の写しが一致しているかを確かめるスクリプト（`joinBeyParts`・`parsePartsCSV` は9ファイル、`showConfirm` は11ファイル、試合後コメントは5〜6ファイル） | 新規 `_verify_shared.py` | 📋 検討中 |
| 実機未確認の消化（スワイプ確定・64人表示・HDMI 側の「● REC」・テザリング切断時の再接続・書き出しの共有シートとファイル読み込み） | iPhone 実機 | 📋 2027-01-23 の大会前に |
| BeyHUD の7日期限（12/5 に期限切れで更新できず）。有料の Apple Developer Program なら1年有効 | `ios/` | 📋 費用の判断待ち |
| 運営用の入口ページ（「この形式ならこのアプリ」の一覧） | 新規 | 📋 検討中 |
| 大会後に「使ったアプリ・困ったこと」をここへ1〜2行残す（次の棚卸しを推定でなく記録で行うため） | `BACKLOG.md` | 📋 運用の提案 |
