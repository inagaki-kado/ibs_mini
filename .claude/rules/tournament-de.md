---
paths:
  - "tournament_de.html"
  - "tournament_de_sub.html"
---

## tournament_de.html 固有仕様

`tournament.html` をフォークした**ダブルエリミネーション専用**アプリ。参加者管理・4色ブロック抽選・ベイ登録・PeerJS連携のシェルは `tournament.html` と共通。トーナメント進行ロジックのみ差し替え。

### 大会形式

- **トポロジー**: start.gg / Challonge 系の標準DE（プール合流型ではない）
- **ブラケット構成**: `winnersBracket`（WB）+ `losersBracket`（LB）+ `grandFinal` + `grandFinalReset`（条件付き）+ `lbThirdPlace`
- **人数**: 任意人数 + BYE（`P = 2^⌈log₂N⌉` にパディング）
- **2人大会**: LB/GF なし。WB 1試合で決着（特例）

### 抽選 → シード

- 大会前の **4色ブロック抽選**（ルーレット演出・`getFairPositions`）は `tournament.html` と同一
- `startTournament()` 時に `blockData` をポジション順（A-1, B-1, C-1, D-1, A-2, …）でフラット化
- 標準トーナメントシード配置（1 vs P, 2 vs P-1 …）で WB 初戦を生成

### グランドファイナル・順位

| 順位 | 決定方法 |
|---|---|
| 1位 | GF（または GF リセット戦）勝者 |
| 2位 | GF 敗者 |
| 3位 | `lbThirdPlace` 勝者（LB内・8人以上で LB 準決勝相当の敗者同士） |
| 4位 | `lbThirdPlace` 敗者 |

- **ブレケットリセット**: GF で LB 側（p2）が勝利 → `grandFinalReset` を生成。リセット戦の勝者が大会優勝
- **大会終了条件**: `isTournamentFinished()` — GF（+リセット戦）確定 かつ 3位決定戦確定（8人以上時）

### 主要関数・Google Sheets スキーマ

詳細 → [`REFERENCE.md`](REFERENCE.md)

### 名簿の関係性データ（📋 名簿 O〜T列）

`loadRosterRelations()` が Sheets REST API（`SHEET_ID_H2H` / `'📋 名簿'!A3:T`）で取得し
`_rosterRelMap` にキャッシュ。`getRelation(nameA, nameB)` が関係を1つだけ返す。

| 列 | 項目 | 用途 |
|---|---|---|
| O | 親 | 親子判定（カンマ区切り・複数可） |
| P | 子 | 親子判定（O列と相互参照） |
| Q | 夫婦 | 夫婦判定 |
| R | サークル | 同門 / サークル対抗判定 |
| S | 属性 | 属性一致判定（例: 格ゲーマー） |
| T | 女性 | フラグ `1`。**「母子」の呼称判定にのみ使用**。女性であること自体は出力しない |

- 判定優先順: 夫婦 > 親子 > きょうだい（親が共通） > 同サークル > 属性一致 > サークル対抗
- **取得失敗・タイムアウト（5秒）時は `null` を返し、関係性なしで通常動作する**（大会当日に止めない）
- 反映先: ①試合後コメントの枕詞 `buildRelationPrefix()` ②イベントレポート「因縁の一戦」
  ③次戦予告キャッチコピー `buildNextBattleCatchphrase()`
- 名簿の O〜Q列は**双方向に入力する**こと（片方向だと判定が漏れる）

### 保存・UI

- `localStorage` キー: **`tbh_tournament_de`**（`tournament.html` の `tbh_tournament` と分離）
- トーナメントタブ: **WINNERS** / **LOSERS** サブタブ + 下部 **GRAND FINAL** エリア
- 手動入替: **WT R1 のみ**（`winnersBracket[0]`）
- TVモード: `buildTvTournamentHtml()` は WB/LB 2カラム + FINAL STAGE
- CXパーツ参照モーダル: `tournament.html` と同一実装（`#cxChartModal` 直書き。詳細は tournament.html 固有仕様参照）

### ベイ確認写真（Bay Check）

- 撮影: `startBayPhotoCapture()` → `bayPhotoInput`（`capture="environment"`）
- **カメラ起動（`input.click()`）の直前に必ず `saveState()` を呼ぶこと。**
  iOS Safari はカメラ起動時に裏のページを破棄することがあり、
  戻ったときにリロードされて未保存の進行が失われる
- 保存前に `reportResizePhotoFile(file, 1280)` で**長辺1280px・JPEG品質0.85に圧縮**する
- `setBayPhotoDataUrlByName()` は成否を boolean で返す。false のときはプレビューを更新しない
- 一括削除: `execClearAllBayPhotos()`（参加者管理タブの「🗑️ 写真一括削除」）
  - `listBayPhotoKeys()` が `bayPhoto_` プレフィックスのキーのみを列挙する
  - `getBayPhotoUsage()` の件数・容量をボタンラベルに常時表示
  - 大会終了後は「📦 写真ZIP でバックアップ → 🗑️ 一括削除」を推奨運用とする
- ⚠️ `tournament.html` 側の同機能は圧縮・容量管理・一括削除が未実装（非圧縮の生データURLをそのまま保存）。移植時は要注意

### UNDO（ブラケット操作）

- `deUndoStack` にスナップショットを積み、直近 `DE_UNDO_LIMIT`（15件）まで巻き戻せる
- 対象: `winnersBracket` / `losersBracket` / `grandFinal` / `grandFinalReset` /
  `lbThirdPlace` / `gfResetRequired` / `playedPairs`（オブジェクト型）
- `setWinner()` は同じ勝者の再クリックで解除できるトグル式だが、
  `clearDeDownstream()` が下流ラウンドの結果を消すため、
  **R1のミスクリックで準決勝以降が全消滅する**。UNDO はこれを救うためのもの
- `undoDeLastAction()` は `syncToSheets()` を呼ばない（シート側の巻き戻しは対象外）
- `deUndoStack` は localStorage に保存しない

### イベントレポート機能

大会終了後、その日の戦績・使用パーツ・記念写真をまとめた**新聞スタイルのPNG画像を2枚**生成する。

- 出力: **1200×1350 × 2枚**（`{大会名}_report_{YYYYMMDD}_p1.png` / `_p2.png`）
- 起動: `resultsModal` 内の「📰 EVENT REPORT」ボタン → `openReportModal()`
- 紙面要素: `#report-canvas-1` / `#report-canvas-2`（`position:absolute; left:-9999px` でオフスクリーン保持）

**紙面構成**

| 枚目 | セクション |
|---|---|
| 1 | マストヘッド（黒帯＋ロゴ）／大会名帯／見出し記事／FINAL STANDINGS（1〜4位＋使用ベイ）／本日の激闘／記念撮影写真 |
| 2 | マストヘッド（簡略）／大会名帯／本日のパーツ事情＋決まり手バー／本日の記録／本日のオンリーワン／全参加者最終順位／編集後記 |

**主要関数**

| 関数 | 役割 |
|---|---|
| `collectReportData()` | 紙面用データの集約 |
| `getReportHighlights()` | 「本日の激闘」抽出（フルスコア／大逆転／番狂わせ／完封／XF連発） |
| `getReportRecords()` | 決まり手別の最多記録・完封勝ち・最長試合 |
| `getReportOnlyOne()` | 最も他人と被らないパーツ構成の選手 |
| `getReportAllStandings()` | 5位以下の同順位グループ |
| `fetchNextEvent()` | 次回大会予定の取得（別スプレッドシート） |
| `buildReportHtml()` | 紙面2枚の生成。戻り値は `[canvas1, canvas2]` |
| `reportCapturePng(pageNum)` | html2canvas でPNG化 |

**⚠️ 実装上の必須制約**

- **紙面内で使えないCSS**: `box-shadow` / `text-shadow` / `filter` / `backdrop-filter` /
  グラデーション / CSS変数 / Tailwind クラス。html2canvas が再現できず紙面が崩れる。
  紙面はインラインstyleで単色のみを使うこと
- **`await document.fonts.ready` を必ず挟む**。フォント読み込み前に幅を実測すると、
  フォールバックフォントの幅で判定してしまい「初回だけレイアウトが崩れる」不具合になる
- **撮影前に `transform` を解除する**。プレビューは `scale()` で縮小表示しているため、
  解除せずに撮ると縮小されたPNGが出る
- 各セクションに **`flex:0 0 auto`** を付ける。付けないとコンテンツ超過時にセクションが
  押し潰され、`scrollHeight` が1350のままになり**超過を検知できない**
- ロゴは **`maintitle_white_trim.png`** を使う。元の `maintitle_white.png` は945×945で
  透明余白が大きく、`height` 指定すると実寸が約半分に見える
- **紙面は新聞配色（明るい背景）だが、アプリ本体のUIはサイバーダークのまま。**
  紙面の配色をモーダルやボタンに波及させないこと
- ロゴが白抜きのため、**マストヘッドのみ黒帯（`#14161a`）**にしている。
  明るい背景の上にロゴを置かないこと

### 保守方針

- **新規DE機能は `tournament_de.html` に追加**。`tournament.html` に DE モードを統合しない
- `tournament.html` の共通機能（ベイ登録・PeerJS等）を改修した場合、必要に応じて `tournament_de.html` へ手動同期
- ブロック戦＋子機連携が必要な場合は `tournament_main.html` を使用（DE 非対応）

### 未実装（バックログ参照）

- LB 落下時の未対戦優先ヒューリスティック（`playedPairs` + インターリーブ）
