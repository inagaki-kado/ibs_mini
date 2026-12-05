# 板橋ベイブレード会 — 大会運営システム CLAUDE.md

> このファイルは **Claude Code** が読み込むプロジェクト仕様書。
> 全ての作業はここに書かれたルールに従うこと。

---

## ⚡ 作業方針（最優先ルール）

**ユーザーの依頼を受けたら、Claude Code が調査し、そのまま直接実装する。** Cursorは解約済みのため、規模を問わず実装は常に Claude Code（Sonnet基本、必要に応じて Haiku/Opus）が行う。手動実装や claude.ai への引き継ぎは前提としない。

| 担当 | 内容 | 原則 |
|---|---|---|
| **Claude Code** | 調査・原因特定・設計相談・**実装（規模不問）** | 巨大HTMLの全文Read禁止。大規模・複数ファイル変更は着手前に方針を一言宣言 |

### 調査

- 調査は **Grep + 部分Read** を基本とする。巨大HTML（3000行超）の全文Readは避け、必要箇所のみ読む
- 原因・修正方針が固まったら、そのまま実装に着手する（許可待ちは不要）

### 実装前の方針宣言（該当する場合のみ）

以下のいずれかに該当する場合は、着手前に一言で方針（対象ファイル・変更内容の要約）を宣言してから実装する。それ以外の小規模な修正（typo・条件分岐1箇所など）は宣言なしでそのまま直接修正してよい。

- 複数ファイルにまたがる変更（例: 管理アプリ + `score.html`）
- 新機能・新タブ・新モーダルの追加
- DE トポロジー・ブラケット進行ロジックの変更
- UI デザイン・Tailwind クラス・カラーテーマの変更
- `tournament.html` と `tournament_de.html` の同期が絡む変更

### 実装時に守ること

- PeerJS: 既存 `type` の変更・削除は禁止。新機能は新しい `type` を追加する（下記「絶対に守るルール」2章の type 一覧が正。`.claude/rules/` は存在しない）
- デザインテーマ（サイバーダーク）・`localStorage` キー/スキーマは無断で変更しない
- 同じバグを2回直した、または「なぜそうなっているか」説明できない場合は、いったん手を止めて仮説を再検討してから修正する
- ユーザーが「調査だけ」と指定した場合は実装せず調査結果のみ報告する

### 実装後の報告フォーマット

```
## 変更内容
- ファイル: [ファイル名]
- 箇所: [関数名] Lxxx 付近
- 内容: [1〜2文]

## 確認手順
[ローカルサーバー（localhost:5500）でのテスト方法]
```

### 例外

- **ドキュメント**（`CLAUDE.md` / `REFERENCE.md` / `PROMPT_TEMPLATES.md`）はユーザーが明示した場合、直接編集してよい

---

## モデル切替ルール（Claude Code）

トークンを効率的に使うため、作業内容に応じて `/model` コマンドでモデルを切り替える。

| Tier | モデル | 料金（入力/出力 per 1M） | 対象タスク |
|------|--------|--------------------------|------------|
| **1** | `claude-haiku-4-5` | $1 / $5 | 単純検索・Grep確認・行番号特定・場所探し |
| **2** | `claude-sonnet-4-6` | $3 / $15 | 調査・原因分析・実装（規模不問）・設計相談 ← **デフォルト** |
| **3** | `claude-opus-4-8` | $5 / $25 | 複雑なアーキテクチャ判断・ロジック設計・大規模デバッグ |

### 各 Tier の判断基準

**Tier 1（Haiku）** — 「答えを探すだけ」のとき
- 「〇〇という関数はどこにある？」「〜を含む行を探して」
- ファイル一覧・行数確認などの単純検索

**Tier 2（Sonnet）** — 「答えを判断する」とき ← セッション開始時のデフォルト
- 調査・原因特定
- 実装（規模不問。大規模・複数ファイルは着手前に方針を一言宣言）
- 設計の壁打ち・相談

**Tier 3（Opus）** — 「答えを設計する」とき
- DE ブラケット・ブロック戦進行ロジックの設計
- PeerJS メッセージ拡張の影響範囲分析（複数ファイルにまたがる場合）
- 新機能のアーキテクチャ設計（実装前の整理）

### フェーズ別モデル切替（実運用）

| フェーズ | モデル |
|---|---|
| 場所探し・行番号特定 | **Haiku**（Tier 1） |
| 調査・実装 | **Sonnet**（Tier 2・デフォルト） |
| DE設計・PeerJS影響分析 | **Opus**（Tier 3） |

**ルール**: Opus は設計が終わったら即 Sonnet に戻す。Opus で実装までやらない。実装は Sonnet で行う。

### 切替コマンド

```
/model claude-haiku-4-5   # Tier 1
/model claude-sonnet-4-6  # Tier 2（デフォルト）
/model claude-opus-4-8    # Tier 3
```

---

---

## プロジェクト概要

ベイブレードX大会をリアルタイム運営するための**単一HTMLファイル群**。
- ビルドツール不要
- 全CSS・JSをHTMLに埋め込んだ**完全自己完結型**（single-file制約）
- 開発者: 稲垣 (handle: INASSY / Inagaki Yammy)
- クラブ: 板橋ベイブレード会（Itabashi Beyblade Club）
- X: @yamizaki

---

## ファイル一覧

| ファイル | 役割 | アクセントカラー |
|---|---|---|
| `tournament.html` | メイン大会管理（ブロック戦シングルエリミ・ベイ登録・参加者管理） | 青 `#0ea5e9` |
| `tournament_de.html` | ダブルエリミネーション大会管理（標準DE・4色抽選・GFリセット） | 青 `#0ea5e9` |
| `tournament_de_sub.html` | `tournament_de.html` のLBスタッフ管理子機（4桁コード接続） | 青 `#0ea5e9` |
| `tournament_evo.html` | EVO JAPAN 2026向け拡張版（当日参加抽選タブ付き） | 青 `#0ea5e9` |
| `tag.html` | タッグリーグ管理（スイス＋決勝T） | ピンク `#ec4899` |
| `souatari.html` | 総当たりリーグ管理 | 青 `#0ea5e9` |
| `freebattle.html` | フリー対戦管理 | オレンジ `#fb923c` |
| `block.html` | ブロック戦子機（スタジアム担当者用） | 緑 `#22c55e` |
| `score.html` | OBS用HUDディスプレイ（受信専用・Ver.34） | — |
| `player_stats.html` | ブレーダー統計ポータル（Google Sheets連携） | 緑 `#00ff88` |
| `lottery.html` | 抽選アプリ | — |
| `spectator.html` | 観客向け表示 | — |
| `score_sub.html` | `tournament_de_sub.html` 連携用の軽量スコアHUD（1920×1000ディスプレイ想定。Tailwind・DSEG7・カメラ機能不使用） | — |
| `ios/BeyHUD.xcodeproj` | `score.html` を包む iOS アプリ（ネイティブカメラ 60/120/240fps＋ネイティブリプレイ）。詳細は score.html 固有仕様「iOSアプリ連携」 | — |
| `index.html` | 公開用クラブサイト | — |
| `showcase.html` | 他クラブへのシステム紹介用プレゼンポータル | — |
| `parts.csv` | ベイブレードパーツマスターデータ。**写しなので直接編集しない**。正本は `kamenacebeyblade/kamen-a-rules` の `refs/parts.csv`。`.github/workflows/sync-parts-csv.yml` が毎時取り込む（急ぐときは Actions から手動実行） | — |
| `cx_parts_chart.html` | CXパーツ参照チャート（`souatari.html`/`freebattle.html` からiframe参照。`tournament.html`/`tournament_de.html` からは未参照） | — |
| `maintitle_white.png` | クラブロゴ（白抜き・945×945、透明余白あり） | — |
| `maintitle_white_trim.png` | 同ロゴの透明余白除去版（773×481）。**イベントレポート専用**。削除禁止 | — |

---

## 通信トポロジー

```
[tournament.html]  ─┐
[tournament_de.html]─┤
[tournament_evo.html]─┤
[tag.html]         ─┤  PeerJS v1.5.2  →  [score.html] (OBS Browser Source)
[souatari.html]    ─┤
[freebattle.html]  ─┤
[block.html]       ─┘  (独自の BLOCK_INIT も送信)
```

- **送信側（管理アプリ）**: `conn.send(message)` で送信
- **受信側（score.html）**: `peer.on('connection')` → `conn.on('data')` でハンドリング
- 接続コード: 4桁数字をUIで手入力して `Peer(peerId)` でマッチング

---

## 技術スタック

### 全管理アプリ共通
- **Tailwind CSS** (CDN) — `tailwind.config` でカスタムカラー定義
- **PeerJS v1.5.2** (CDN) — `https://unpkg.com/peerjs@1.5.2/dist/peerjs.min.js`
- **Orbitron** (Google Fonts) — 英数字UI用
- **Noto Sans JP** (Google Fonts) — 日本語UI用

### tournament_de.html 専用
- **html2canvas 1.4.1** (CDN) — イベントレポートのPNG生成
  `https://cdnjs.cloudflare.com/ajax/libs/html2canvas/1.4.1/html2canvas.min.js`

### score.html 専用
- **Chakra Petch** (Google Fonts) — スコアボード用
- **DSEG7 Classic** — `./font/DSEG7Classic-BoldItalic.ttf`（7セグスコア表示）
- **FontAwesome 6.5.0** (CDN)

### player_stats.html 専用
- **Rajdhani** (Google Fonts)
- **Chart.js 4.4.1** (CDN) — 統計グラフ
- **FontAwesome 6.5.0** (CDN)

### tag.html 専用
- **JSZip 3.10.1** (CDN) — データエクスポート

---

## デザインテーマ（サイバーダーク）

全管理アプリで統一する。変更禁止。

| Tailwindキー | カラーコード | 用途 |
|---|---|---|
| `cyber-bg` | `#0a0e17` | ページ背景 |
| `cyber-dark` | `#111827` | カード・ヘッダー背景 |
| `cyber-blue` | `#0ea5e9` | メインアクセント |
| `cyber-green` | `#22c55e` | 成功・勝利 |
| `cyber-pink` | `#ec4899` | タッグ戦アクセント・警告 |
| `cyber-orange` | `#ffaa00` | オレンジアクセント |
| `cyber-red` | `#ff0055` | XTREME・エラー |
| `cyber-red-orange` | `#ff4500` | BURST |
| `cyber-text` | `#e2e8f0` | 通常テキスト |
| `cyber-table-border` | `#1f2937` | 罫線・区切り |

> 塗りの上に文字を載せる場合の文字色は「UI 原則」章の on-color トークンを参照すること。

- `tournament.html` を**UIマスター**とし、他アプリのボタン配置・ヘッダー構成をそれに準拠させる
- 英数字フォント: **Orbitron** / 日本語フォント: **Noto Sans JP**

### 公開ページの例外（CEO 2026-11-26）

`index.html` / `player_stats.html` は外部向けの公開ページで、awwwards・Webby Awards・FWA で受賞を狙える水準を基準にする。
**上の「変更禁止」は管理アプリ向け。公開ページは、意図を説明できるなら配色を変えてよい。**

現在の公開ページの配色の役割（これを崩さない）:

| 色 | 役割 |
|---|---|
| 緑 `#00ff88` | 主役。行動を促すボタン・強調・見出しの下線 |
| 青 `#0ea5e9` | データ・リンク |
| 赤 `#ff1f3d` | S.I.T BattleLeague 専用 |
| ランク帯・メダル・決まり手の色 | 意味のある色として残す |

- タグ類は中立色。光らせる効果（text-shadow / glow）は最小限
- 細かいデータの数字は Rajdhani（`font-variant-numeric: tabular-nums`）。Orbitron は大見出しだけ（Orbitron の数字は小さいと読みにくい）
- 調整は各ファイルの `<style>` 末尾の「POLISH LAYER」「ROUND 2」にまとめてある
- ヒーロー映像は `assets/hero_stadium.mp4` / `.webm` / `_poster.jpg`（`movie.mov` の盤面中央だけを切り抜き、白黒反転＋緑寄せ。名前・手・顔が映らない区間のみ）
- 写真は**顔をスタンプで隠し済みの大会レポート画像だけ**を使う（開催履歴の「大会レポートの記録」）。顔が出る元写真を新たに載せない
- 確認は PC（1440px）・タブレット（820px）・スマホ（390px）の3幅で、横スクロールが出ないこと

---

## ⚠️ 絶対に守るルール（変更禁止）

### 1. single-file アーキテクチャ
- CSS・JSは全てHTMLに埋め込む
- 外部ファイルへの分割禁止（`parts.csv` と `./font/` ファイルを除く）

### 2. PeerJS メッセージタイプ保護
以下の `type` 値は**変更・削除禁止**。新機能は新しい `type` 値を定義すること。

| type | 用途 |
|---|---|
| `REMOTE_CMD` | スコア加算・リセット・カメラ反転等のシステムコマンド |
| `SET_MATCH` | プレイヤー名・戦績・大会名のセット |
| `SHOW_PREVIEW` | 次戦予告オーバーレイ表示（`catchphrase` / `p1Stats.rate` を含む → REFERENCE.md 5章） |
| `HIDE_PREVIEW` | 次戦予告オーバーレイ非表示 |
| `NEXT_BATTLE_CALL` | 旧互換（削除禁止） |
| `SHOW_OVERLAY` | 大会結果等の全画面HTML表示 |
| `HIDE_OVERLAY` | 全画面オーバーレイ非表示 |
| `SCROLL_OVERLAY` | オーバーレイスクロール |
| `SET_BEYBLADE` | 使用ベイブレード名の表示反映 |
| `BLOCK_INIT` | ブロック子機への一括初期化 |
| `SHOW_SCORE_VIEW` | 次戦予告・休憩・オーバーレイを全て非表示にしてスコア画面へ戻す |
| `BREAK_START` | 休憩中オーバーレイ表示（`p1`/`p2`/`logoDataUrl`/`previewBackground`/`logoSrc`/`showLogo` を含む） |
| `BREAK_END` | 休憩中オーバーレイ非表示 |
| `BREAK_RECAP` | 休憩中の振り返り演出データ送信（`BREAK_START` 直後）。フィールド仕様は REFERENCE.md 6章 |
| `DE_BEY_SELECT` | サブ機(`tournament_de_sub.html`)→親機。ベイ選択を `match.beyP1`/`beyP2` に保存させる |
| `DE_PREVIEW_REQUEST` | サブ機→親機。📢タップによる次戦予告リクエスト。フロー詳細は REFERENCE.md 7章 |
| `DE_PREVIEW_PAYLOAD` | 親機→サブ機。`DE_PREVIEW_REQUEST` への応答。サブ機はこれをそのまま `SHOW_PREVIEW` として自分のscore/score_sub接続へ転送する |
| `SHOW_ALL_BEYS` | `tournament_de.html`→score.html。対戦画面の「ALL」ボタン。両者のデッキ全体（`p1`=画面左 / `p2`=画面右、ベイ名の配列）をベイ名枠に並べる。`SET_BEYBLADE`・`SET_MATCH`・リセットで自動解除 |
| `HIDE_ALL_BEYS` | `SHOW_ALL_BEYS` の表示をやめ、選択中のベイ名表示に戻す |

- `SHOW_OVERLAY` を送信した場合、モーダルを閉じる時に必ず `HIDE_OVERLAY` も送信すること

### 3. iOS対応
- 全ボタンに `touch-action: manipulation` を付与（iOS遅延対策）
- `handleTouch` 等のタップ遅延対策ロジックを維持すること
- `maximum-scale=1.0, user-scalable=no` のviewport設定を維持

### 4. score.html 保護
- `./font/DSEG7Classic-BoldItalic.ttf` のパスを変更しないこと
- `body.pro-mode` / `body.green-mode` クラスの挙動を維持すること
- iPhone 17 Pro Max 横向き最適化を維持すること
- **フォント4種の用途分離は意図的**。統合・削減しないこと
  | フォント | 用途 |
  |---|---|
  | DSEG7 Classic | スコア数字（7セグ表示） |
  | Chakra Petch | UIベース・名前入力・大会名入力 |
  | Orbitron | システムボタン・ランク表記 |
  | Noto Sans JP | 和文コメント・キャッチフレーズ |
- **決まり手エフェクトのアニメーション4種は個別に維持**すること
  （`xtreme-in` + `xtreme-pulse` / `burst-in` / `over-in` / `spin-in`）。
  共通アニメーションへの統合禁止。会場モニターは遠距離・視界の端から見られるため、
  決着を0.5秒で伝える大きな動きは**装飾ではなく機能**
- **カウントダウン演出3種も個別に維持**（`zoomInBounce` / `slideCutIn` / `explodeShoot`）
- **ランク表示の多層Glow・`gold-pulse` を弱体化しないこと**（REFERENCE.md のランク仕様が正）
- **システムボタンをドロワー等に収納しないこと**。`body.pro-mode`（`SYS_PRO` でリモート切替可）
  で全ボタンが消えるため、配信中のクリーン表示は既に解決済み。
  ドロワー化は本番中のタップ数を増やす改悪になる
- 例外: **スコア本体のみ「座布団（半透明黒背景）＋ソリッドシャドウ」方式**を採用している。
  カメラ映像の上で数字を確実に読ませるための措置。ここに Glow を戻さないこと

### 5. file:// 制限
- `fetch('parts.csv')` はローカルの `file://` では動作しない
- 開発時はローカルサーバー経由でアクセスすること（macOS 環境）:
  ```bash
  cd "/Users/yamiz/Documents/ベイ会アプリ" && python3 -m http.server 5500
  ```
  → `http://localhost:5500/tournament_de.html` 等で開く。VS Code の Live Server 拡張でも可
- 実機 iPhone で確認する場合は Mac と同一 Wi-Fi で `http://<MacのIP>:5500/` にアクセス（IP は `ipconfig getifaddr en0`）。iOS Simulator でも確認可

### 6. localStorage キーの分離

`tournament_de.html` のイベントレポート機能は、大会本体とは**別のキー**にデータを保存する。

| キー | 内容 |
|---|---|
| `tbh_tournament_de` | 大会状態（`saveState()` / `loadState()`） |
| `tbh_de_report_photo` | 記念撮影写真（dataURL + クロップ情報） |
| `tbh_de_report_note` | 編集後記のテキスト |
| `bayPhoto_{encodeURIComponent(参加者名)}` | ベイ確認写真（`tournament.html` / `tournament_de.html`）。**長辺1280px・JPEG品質0.85に圧縮して保存**（`tournament_de.html` のみ。`tournament.html` は非圧縮） |
| `tbh_score_match_state` | `score.html` の試合進行スナップショット（**保存から3時間で無効**） |
| `tbh_cam_scale` / `tbh_cam_tx` / `tbh_cam_ty` / `tbh_cam_rot` | `score.html` のカメラ映像の拡大・位置・回転（期限なし。再起動後も引き継ぐ） |
| `tbh_score_sub_state` | `score_sub.html` の試合進行スナップショット（**保存から3時間で無効**。`tbh_score_match_state` とは別系統） |
| `tbh_de_sub_score_links` | `tournament_de_sub.html` が保持する score.html/score_sub.html 接続コード（`{score, sub}`）。次回起動時に自動再接続 |

- **写真・編集後記を `tbh_tournament_de` に混ぜてはならない。** 写真は圧縮後でも300KB前後あり、
  混ぜると localStorage の容量上限に達したとき**大会データごと保存に失敗する**
- レポート機能の実装時に `saveState()` / `loadState()` を変更しないこと
- **写真データを PeerJS メッセージや Google Sheets の同期ペイロードに含めないこと**
- **ベイ確認写真は必ず圧縮してから保存すること。** 無圧縮のiPhone写真は4〜7MBあり、
  localStorage の上限（約5MB）を1〜2枚で使い切る。上限に達すると `saveState()` が
  無言で失敗し続け、**大会進行データが保存されなくなる**
- 写真の保存は必ず try/catch で囲み、QuotaExceededError を握りつぶさないこと
- 旧仕様キー（`bayPhoto_` + 生の参加者名）が残っている可能性があるため、
  読み取り・削除では両形式を対象にすること

---

## UI 原則（デジタル庁デザインシステムの姿勢を参照）

> 参照元: https://design.digital.go.jp/dads/
> **準拠ではなく判断基準として参照する。** サイバーダークのデザインテーマは
> ブランドの核であり、本原則より常に優先する。

### 適用範囲

| 区分 | ファイル | 適用 |
|---|---|---|
| 操作系 | `tournament.html` / `tournament_de.html` / `tournament_evo.html` / `tournament_de_sub.html` / `block.html` / `tag.html` / `souatari.html` / `freebattle.html` | ✅ 全原則 |
| 表示系 | `score.html` / `spectator.html` | ❌ 演出優先（原則6の視認距離のみ考慮） |
| 公開系 | `index.html` / `showcase.html` / `player_stats.html` / `sit_battleleague.html` | △ 原則2・3・4のみ |

### 6原則

1. **押し間違えさせない** — 操作系のタップ対象は最小 44×44px（`min-height` / `min-width`）。破壊的操作（削除・リセット・確定）は隣接ボタンと 8px 以上離す
2. **状態を必ず見せる** — `:focus-visible` に明示リングを付与。押下・無効・処理中の状態を色以外（形・文字・アイコン）でも判別可能にする
3. **色だけに頼らない** — 勝敗・ブロック・チームの区別は色＋文字/アイコンを併用する
4. **コントラストを確保する** — 本文テキストは背景に対し 4.5:1 以上。**塗り（ボタン背景）の上に載せる文字は下表の on-color トークンを使う**
5. **初見の人が使える** — `block.html` 等、常設スタッフ以外が触る画面は説明なしで操作できること
6. **迷ったら情報量より明快さ** — 1画面に詰め込まず、当日の判断速度を優先する

### on-color トークン（原則4）

塗りの上に白文字を載せるとコントラスト不足になるため、以下を使う。
**既存の塗り色（背景側）は一切変更しない。文字色のみ差し替える。**

| Tailwindキー | 塗り色 | on-color（文字色） | コントラスト |
|---|---|---|---|
| `cyber-on-orange` | `#ffaa00` | `#1a1200` | 9.9:1 |
| `cyber-on-green` | `#22c55e` | `#04220f` | 8.9:1 |
| `cyber-on-blue` | `#0ea5e9` | `#04263a` | 7.4:1 |
| `cyber-on-pink` | `#ec4899` | `#2b0c1a` | 8.2:1 |

- `cyber-red` `#ff0055` は白文字・黒文字とも 4.5:1 に届かない。
  **塗りボタンには使わず**、アウトライン形式（背景 `#0a0e17` ＋ 文字 `#ff0055` ＋ 同色枠線）にする
- 暗背景 `#0a0e17` / `#111827` の上に置く**文字色**としては、
  既存の `cyber-blue` / `cyber-green` / `cyber-pink` / `cyber-orange` / `cyber-red` は
  すべて 4.5:1 を満たしているため変更不要

### 適用タイミング

- **新規実装・UI変更時のみ適用**。既存箇所の一括改修は行わない
- 該当ファイルを触ったついでに、その画面内だけ整えるのは可
- 新規実装・UI変更の際は、6原則に照らした確認結果を1行で報告すること

---

## ベイ名の組み立て（パーツ登録・全アプリ共通）

- パーツの表示名（`parts.csv` の HUD表示用名称）をつなげてベイ名を作る。対象: `tournament.html` / `tournament_de.html` / `tournament_evo.html` / `tournament_main.html` / `freebattle.html` / `tag.html` / `sit_battle.html` / `deck_entry.html` / `team_entry.html`
- **連結は各ファイルの `joinBeyParts()` を使う。** 基本は間を詰めるが、数字で終わるパーツの直後に数字で始まるパーツが続くときだけ半角スペースを挟む
  - 例: ウィザードアローV2 ＋ 1-60 ＋ F →「ウィザードアローV2 1-60F」（詰めると「V21-60」と読めてしまう）／ドランソード3-60F は従来どおり
- `parts.csv` の表示名に空白を入れて区切ろうとしないこと。読み込み時に `trim()` で消える
- 2026-11 以前に「〜V21-60」形式で登録・記録されたベイ名は、新しい表記と別のベイとして集計される

---

## PeerJS REMOTE_CMD コマンド一覧

詳細コマンドリスト・score.html HUD仕様・ベイブレードパーツ登録仕様 → [`REFERENCE.md`](REFERENCE.md)

---

## BP（ベイパワー）計算ロジック

- スケール: **10,000ベース**（Eloライク）
- 勝者: 最小 **+200** / 最大可変
- 敗者: 最大 **−150**
- フロア: **10,000**（下限固定）
- 勝敗別に異なるパスで計算

---

## score.html 固有仕様

OBS用HUDディスプレイ（**受信専用**・Ver.34）。管理アプリから PeerJS で制御される。

### 状態の復元

- `localStorage` キー: `tbh_score_match_state`（大会アプリのキーとは完全に別系統）
- 保存内容: スコア・試合数・選手名・勝利ポイントモード・ベイブレード名等
- `saveMatchState()` が各操作時に保存、`restoreMatchState()` が起動時に復元
- **保存から3時間（`MATCH_STATE_MAX_AGE_MS`）を超えた場合は復元せず破棄する**
  → 翌週の大会で OBS を起動したときに前回大会のスコアが表示される事故を防ぐため
- 復元が実行された場合のみ画面に通知を出す

### UNDO

- `undoStack` にスナップショットを積み、直近 `UNDO_LIMIT`（20件）まで巻き戻せる
- `pushUndoSnapshot()` で保存、`undoLastAction()` で復元
- ボタンは画面右下（stats と winpoint の間）に配置
- `undoStack` は localStorage に保存しない（メモリ内のみ・リロードで消える）

### リプレイ

- `MediaRecorder` の**リングバッファ方式**。`recorderChunks` に蓄積し、
  `pruneRecorderChunks()` が `REPLAY_BUFFER_MS`（60秒）を超えた古いチャンクを捨てる
- 旧実装（`stop()` / `start()` を定期的に繰り返す方式）には戻さないこと。
  iOS Safari の MediaRecorder は `stop()` 完了（`onstop`）後でないと Blob が生成できず、
  周期的な停止・再開はフレーム落ちと取りこぼしの原因になる
- 上記はブラウザ版の仕組み。**iOSアプリ（BeyHUD）内ではリプレイをネイティブが担当する**（下記「iOSアプリ連携」参照）

### カメラ映像の拡大・位置（`applyTransforms()`）

- 2本指ピンチで拡大（1〜5倍）、1本指ドラッグで移動、「180」ボタンで180°回転。値は `tbh_cam_*` に保存され、再起動後も引き継ぐ。リプレイ映像も同じ値を使う（iOS アプリではネイティブのカメラ・リプレイ層にも `transform` で反映）
- **移動は「拡大している分」だけに制限する**（等倍なら動かない）。起動時・`resize` 時にも補正し、保存済みのずれた値を画面内へ戻す
  - 理由: 制限がなかったため、2026-11 に実機で映像が下方向に約408pxずれて丸ごと画面外に出て、カメラが動いていないように見えた（ずれは保存されるので再起動しても直らなかった）
- **RL（画面上の RL ボタン・リモートの `SYS_RELOAD`）**（`reloadWithCameraReset()`）: 拡大を等倍・位置を中央に戻して保存してから再読み込みする。180°回転は設置の向きなので残す
  - 遠隔の RL でも画角が初期状態に戻るので、試合中に使うと合わせておいた拡大・位置はリセットされる
- テンキー「*」は**再読み込みのみ**（画角は戻さない）

### 勝敗表示（WINNER）の配置（`finishGame()` → `positionWinDisplay()`）

- **WINNER の帯は、左右の点数の間・点数と同じ段に収める**（「2 WINNER ○○ 4」の1段）。表示のたびに点数・選手名欄・「BATTLE 1」表示の位置を測り、帯の位置（`--win-top` / `--win-left`）と縮小率（`--win-scale`）を決める
  - 帯の上端は選手名欄・BATTLE 表示より下。点数の間に収めると 0.6 倍未満になる場合だけ、点数の下に出す
  - **点数の下（画面下）は試合後コメント（`MATCH_COMMENT` → `#match-comment-box`、帯より手前に重なる）の場所として空けておくこと。** 帯を点数の下へ動かすと、コメントで勝者名が隠れる
  - 理由: 以前は画面上から38%の固定位置で、横画面では点数の数字に重なり勝敗が読み取りにくかった（2026-11）
- 文字サイズ・金色のグラデーション・`win-gold-pulse`・出現アニメーションは変えていない（縮小は帯全体にかける）
- 確認時は実機の左右の安全領域（iPhone 横向きで約62px。点数が内側に寄る）と、プロモード・長い選手名・複数行コメントを再現すること

### 表示モード

- `body.pro-mode`: システムボタン全非表示（配信用クリーンモード・`SYS_PRO` でリモート切替）
- `body.green-mode`: クロマキー背景
- `body.hud-hidden`: HUD全体を非表示

### 複数接続

- `peer.on('connection')` は単一接続ではなく `activeConns` 配列で複数のPeerJS接続を同時に保持する（上限4本、5本目で最古を切断）
- 新しい接続が来ても既存接続は切断しない（親機とサブ機を同時接続するため）
- 接続ステータス（`#link-dot` の `connected` クラス）は「1本以上openなら点灯」
- `broadcastToConns(msg)` は将来の全接続一斉送信用ヘルパー（現状未使用）
- 既存の `data.type` ハンドラ群は無変更

### iOSアプリ連携（BeyHUD）

`ios/BeyHUD.xcodeproj` は score.html を包む iOS アプリ。**カメラ表示の滑らかさ向上とリプレイ安定化**が目的。
ネイティブ（Swift/AVFoundation）のカメラ層の上に、透過させた WKWebView で score.html を重ねる構成。

| 層（下→上） | 担当 |
|---|---|
| `CameraPreviewView` | 背面広角カメラ。60/120/240fps（1080p優先）。**起動時は毎回 60fps**（前回の選択は引き継がない。HDMI 出力が実質 60Hz のため、ふだんは 60fps で負荷・発熱を抑える。2026-12-05 に 120fps から変更）。120/240fps は「60」ボタンで切り替える（リプレイを高 fps のスローで見せたいとき）。実機 iPhone で 240fps 安定を確認済 |
| `ReplayPlayerView` | リプレイ再生（AVPlayer）。リプレイ中のみ表示 |
| WKWebView | score.html（HUD・PeerJS・スコア処理は従来通り） |

- **score.html の原本はリポジトリ直下の1つだけ。** ビルド時の Run Script（本体は `ios/bundle_web.sh`）が `score.html`・`maintitle_white.png`・`torabo_logo.png`・`font/DSEG7Classic-BoldItalic.ttf`・`ios/mirror.html` をアプリに同梱する。score.html を直したらアプリを再ビルドするだけで反映される
- **アプリに入る score.html のコピーだけ、CDN 読み込みを書き換える**（`bundle_web.sh`）。PeerJS / qrcodejs は同梱ファイル（`ios/vendor/`）から読み、Google Fonts は描画を止めない読み込み（`media="print" onload`）にする。ブラウザ版の score.html は CDN のまま
  - 理由: `<head>` の CDN 読み込みは描画を止めるため、会場 Wi-Fi が「つながっているがネットに出られない」状態だと **HUD が出ないまま固まり、タスクキルしても回線が戻るまで直らない**（2026-10-18・10-24 に実機で発生）
  - **score.html の CDN の URL・バージョンを変えたら、`ios/vendor/` のファイルと `bundle_web.sh` も合わせて更新すること。** 置換できないとビルドがエラーで止まる（気づかずに CDN 読み込みへ戻るのを防ぐ）
  - PeerJS の接続（シグナリング）自体はネット必須。回線が不安定な会場ではテザリングを使う
- score.html 側は `window.webkit.messageHandlers.beyNative` の有無で判定（`const NATIVE`）。**ブラウザでは `NATIVE = null` で全分岐が無効になり、従来動作のまま**
- アプリ内では `<html class="native-cam">` が付き、背景と `#camera-bg` を透過・非表示にする
- リプレイ: `ReplayRecorder` が約2秒ごとの完結した HEVC mp4 を書き続け、直近60秒を保持（録画を止めずにリプレイを生成）。score.html の `replayVideo` はアプリ内だけ `createNativeReplayVideo()` の代役オブジェクトに差し替わり、`<video>` と同じプロパティ/メソッドでネイティブ再生を操作する。**既存の REPLAY_* 処理は代役経由でそのまま動くため、`replayVideo` の使い方を変える場合は代役側も合わせること**
- コマ送りはアプリ内では撮影fpsの1コマ単位（240fpsなら1/240秒）。ブラウザ版は1/60秒
- 音声は扱わない（iOS 標準の画面収録のマイク録音と競合させないため）。**動画撮影はアプリに搭載せず、iOS 標準の画面収録を使う方針**
- **HDMI（外部ディスプレイ）は専用画面**（`ExternalDisplay.swift`・`ios/mirror.html`）。iOS 標準のミラーリングではなく、16:9 のステージにカメラ・リプレイ・HUD を重ねて出す
  - 接続中はスマホ側も 16:9 に収め（左右に黒帯）、レイアウトを HDMI と一致させる。iOS 標準の画面収録で録れるのはスマホ側なので、録画にも同じ HUD が入る
  - HDMI 側の HUD は score.html を動かさず、スマホ側 score.html の DOM の変化を複製して表示する（`MirrorScripts.swift` の送信側 → `mirror.html`）。PeerJS などのロジックはスマホ側にだけある
  - HDMI 側のカメラ映像はカメラのフレームを直接表示する（プレビューレイヤーを2枚つなぐとスマホ側が真っ黒になるため）
  - 外部出力は実質 60Hz 上限。高 fps の効果は主にリプレイのスロー
- 発熱・カメラのシステム圧力が高いと自動で fps を制限する（serious で 120fps まで。下がれば解除）。診断ログには、実際に fps が下がるときだけ記録する
- **画面収録の見張り**（`RecordingMonitor.swift`）: iOS 標準の画面収録が動いているかを見る。BeyHUD は全画面でステータスバーが出ず、録画中の赤い表示が見えないため
  - 録画中は **HDMI 側にだけ「● REC」**（右上・点滅）を出す。iPhone 側に出すと録画に映り込むので出さない
  - 録画が途中で止まったら、**iPhone と HDMI の両方に警告**「● 画面収録が止まりました」を出す（止まった後なので録画には入らない）。iPhone 側はタップで閉じる。録画を再開しても消える
  - 判定は `UIScreen.isCaptured` を使う。`sceneCaptureState` はアプリが後ろ（コントロールセンター等）にいる間は更新されず「収録中」のまま残るため（2026-12-05 実機で確認）。HDMI 接続中だけは `isCaptured` が画面の複製でも true になりうるため `sceneCaptureState` で判定する（HDMI 接続中の挙動は未確認）
  - 理由: 2026-11-21 の大会で、据え付けのとき本体を握り直した瞬間（画面ロックと思われる）に録画が止まり、3分で切れていたことに気付けなかった
  - BeyHUD は画面端の操作を一度目は受け流す（`preferredScreenEdgesDeferringSystemGestures = .all`）。アプリ内でコントロールセンターを開くには、右上の角から下へ**2回**スワイプする。アプリから画面収録を止める手段は iOS に無い
- **固まり対策**（`HUDViewController.swift`）: score.html の描画プロセスが落ちたら再読み込み／JS が12秒応答しなければ再読み込み／本文の準備完了（`domReady`）が15秒来なければ診断ログに記録。固まり監視と HDMI 複製は、ページ全体の読み込み完了（Web フォント待ちで来ないことがある）ではなく `domReady` で始める
- **診断ログ**（`Diagnostics.swift`）: アプリの Documents/`diagnostics.log`（約400KB）。起動・切替・メモリ・発熱・カメラ中断・固まり・前回の突然終了・MetricKit 診断・カメラの fps・画面収録の開始/停止（録画の長さ）・HDMI のつなぎ/外しを記録する。取り出し方は iPhone の「ファイル」→ このiPhone内 → BeyHUD、または Mac から次で取得:
  `xcrun devicectl device copy from --device <UDID> --domain-type appDataContainer --domain-identifier com.yamizaki.beyhud --source Documents/diagnostics.log --destination ./diagnostics.log`（iPhone のロック解除が必要）
- JS ↔ Swift ブリッジ（PeerJS の `type` とは別系統）:

| 方向 | 名前 | 用途 |
|---|---|---|
| JS→Swift | `cameraStart` / `cameraCycle` | カメラ起動 / 60→120→240fps 切替（「60」ボタン） |
| JS→Swift | `transform` | 180°回転・ピンチ拡大・移動・リプレイ2xズーム（`rot`/`scale`/`tx`/`ty`/`rscale`/`ox`/`oy`） |
| JS→Swift | `replayStart` / `replayStop` / `replayPlay` / `replayPause` / `replayRate` / `replaySeek` / `replayStep` / `replayFlush` | リプレイ操作 |
| Swift→JS | `onNativeCamera` / `onNativeCameraFps` | カメラ状態・実測fps（FPSデバッグ表示） |
| Swift→JS | `onNativeReplay` | リプレイ状態（`t`/`dur`/`paused`/`rate`、失敗時 `error`） |
| アプリ側 | `domReady` | 本文の準備完了の通知（アプリが差し込むスクリプトから送る。score.html 側のコードではない） |
| アプリ側 | `beyMirror` | HDMI 複製用の DOM 変化（`MirrorScripts.swift` の差し込みスクリプトから送る） |

- ビルド: Xcode で `ios/BeyHUD.xcodeproj` を開き、Signing の Team に Apple ID を設定して実機へ ▶（Simulator にはカメラがないためカメラ・リプレイは実機で確認する）
- 無料の Apple ID で署名したアプリは **7日で起動できなくなる**。大会の直前に Xcode から ▶ で入れ直しておく（コマンドラインの xcodebuild ではプロファイルを更新できないことがある）

---

## tournament.html 固有仕様

- **UIマスター**。他アプリのUI基準となる
- `localStorage` で大会状態を保存・再開（キー: `tbh_tournament`）
- **ブロック戦シングルエリミ**: A〜D 各ブロック → 準決勝 → 決勝 + 3位決定戦
- Bay Checkフォト撮影機能
- CSV出力 / テキスト出力（ベイ名のみ）
- CXパーツ参照モーダル: `#cxChartModal` を**HTML内に直書き**（`openCxChart()` / `closeCxChart()`）
  - Base64画像25枚（メインブレード12種＋アシストブレード13種・JPEG）・約414KB を同梱。`tournament_de.html` にも同一の実装がある
  - 別ファイルの `cx_parts_chart.html`（メインブレード13種・アシストブレード13種・カラーバリエーション表示あり・画像80枚）は内容がより新しいが、`tournament.html`/`tournament_de.html` からは参照されていない
  - 📋 iframe 化してファイルサイズを削減する作業がバックログにある（未着手）
- カスタムalert/confirm: `showAlert()` / `showConfirm()`（ネイティブダイアログ不使用）
- リモートコントロールモーダル: score.htmlへの各種コマンド送信パネル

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

---

## block.html 固有仕様

- **3人チーム戦**: 先鋒・次鋒・大将の3ポジション
- **生存ルール（サバイバル）**: 勝者は次の相手と連続対戦。負けた側のみ交代
- 3本先取でチーム勝利
- 親機（tournament.html等）から `BLOCK_INIT` で一括初期化
- score.htmlとは別に独立したPeerJS接続を持つ

---

## player_stats.html 固有仕様

- **Google Sheets CSV**（公開URL）から `fetch` で取得
- `🌀 ベイ集計` シート: お気に入りベイブレード上位5件
- 用語: **BLADER / ブレーダー**（「PLAYER」は使わない）
- 受賞歴は日付降順ソート
- ライバルをクリックするとジャンプ検索

---

## 外部サービス連携

| サービス | 用途 |
|---|---|
| **Google Sheets** | player_stats・BP計算・イベント履歴のデータバックエンド（CSV公開URL経由）|
| **Google Sheets（大会予定）** | イベントレポートの次回大会予告。**`player_stats.html` とは別のスプレッドシート**。CSV公開URL経由・5秒タイムアウト・失敗時はフォールバック |
| **PeerJS v1.5.2** | アプリ間リアルタイム通信 |
| **OBS** | 配信。score.htmlをブラウザソースとして使用 |
| **Tonamel** | 事前参加登録・公開イベントページのみ（API連携なし） |
| **allorigins.win** | CORSプロキシ（OGP画像取得用） |
| **ローカルサーバー（`python3 -m http.server` / Live Server 等）** | ローカル開発（CSV fetch対応） |
| **X (Twitter) @yamizaki** | クラブ公式アカウント |

---

## 開発ワークフロー

### 基本方針：Claude Code が調査から実装まで一貫して行う

| フェーズ | 担当 | 内容 |
|---|---|---|
| 調査・原因特定 | **Claude Code** | Grep・部分Readで原因特定、影響範囲の整理 |
| 実装 | **Claude Code** | 規模不問で直接修正。大規模・複数ファイルは着手前に方針を一言宣言 |
| 設計相談（任意） | **claude.ai** | 実装前の仕様の壁打ちのみ |

### ケース別クイックリファレンス

| タスク | Claude モデル |
|---|---|
| 文言・typo 修正 | Sonnet |
| `if` 条件のバグ1箇所 | Sonnet |
| score.html に表示が出ない（原因不明） | Sonnet |
| 新タブ追加・新機能 | Sonnet（着手前に方針を一言宣言してから実装） |
| DE の LB 進行バグ | Opus で設計 → Sonnet で実装 |
| 「この関数どこ？」（修正なし） | Haiku |
| 大会当日の緊急バグ | Sonnet 優先 |
| 紹介文生成（最新大会・個別・全員） | `PROMPT_TEMPLATES.md`「選手紹介文生成」セクション参照 |

### エスカレーション

```
直接修正 → 確認NG → 前回の仮説を破棄した上で Claude Code が再調査・再修正
2回失敗 → Opus で設計見直し or ユーザー判断
```

### ユーザー（稲垣）の依頼テンプレート

```
[現象 or やりたいこと] について対応してください。
```

省略形で十分。Claude Code が自動で調査 → そのまま直接実装まで行う。大規模・複数ファイルの変更時は着手前に一言方針を宣言する。「調査だけ」と書いた場合は実装せず調査結果のみ報告する。

### 作業手順

1. タスク発生 → **Claude Code** に依頼
2. Claude Code が調査 → そのまま直接実装 → ローカルサーバー（ルール5参照）で確認
3. 確認NGなら結果を Claude に返す → 前回の仮説を破棄して再調査・再修正

### 開発環境（macOS）

- 2026-10 に Windows から macOS へ移行済み。作業ディレクトリ: `/Users/yamiz/Documents/ベイ会アプリ`
- 改行は LF（CRLF の混入なし）。シェルは zsh（日本語パスは必ず引用符で囲む）
- `node` / `pwsh`（PowerShell）は未インストール。DE ブラケット検証は Python 版を使う:
  `python3 _verify_de_bracket.py`（20人DEのルーティング全出力）/
  `python3 _verify_lb_map.py`（参考画像との LB 対応表）。共通ロジックは `_de_topology.py`。
  `python3 _verify_cp.py`（キャッチコピー生成ロジックのセルフチェック。旧 `_verify_cp.js` の移植）。
- 大きな動画・PDF（`movie.mov` 等）は作業ディレクトリ直下にあるが、アプリの動作には不要
- Xcode 27 導入済（iOS アプリ `ios/BeyHUD.xcodeproj` のビルド用）。署名は Xcode の自動署名（Apple ID）

### バックアップ

`CLAUDE.md` 等の重要ファイルを変更する前に、同ディレクトリへ `.backup` コピーを取ること。

---

## 未実装・検討中（バックログ）

| 機能 | 対象ファイル | ステータス |
|---|---|---|
| DE: LB未対戦優先落下順 | `tournament_de.html` | 📋 検討中 |
| 決まり手トラッキング | `tournament_de.html` | ✅ 実装済（レポートで決まり手分布・記録を集計） |
| 決まり手統計（フィニッシュタイプ別） | `tournament_de.html` | ✅ 実装済（イベントレポート内。`player_stats.html` 側は未着手のため別行） |
| 決まり手統計（ベイブレード別勝率） | `player_stats.html` | 🔍 調査中 |
| PeerJS URL parameter自動接続（`score.html?peer=1234`） | `score.html` | ✅ 実装済 |
| PeerJS 自動再接続ロジック | 全管理アプリ | 📋 検討中（`tournament_de_sub.html`→score.html/score_sub.htmlの SCORE LINK 接続のみ ✅ 実装済。`tbh_de_sub_score_links` に保存したコードで次回起動時に自動再接続。他アプリ・他接続経路は未着手） |
| BX-09 Battle Pass Bluetooth連携 | — | 🔍 Bluefy経由で調査中 |
| クラブ間リーグ提案 | `showcase.html` | 📋 企画中 |
| レポート機能の他アプリ展開（`tournament.html` / `souatari.html`） | 各管理アプリ | 📋 検討中 |
| CXチャートの Base64 → iframe 分離（約552KB削減） | `tournament.html`, `tournament_de.html` | 📋 検討中 |
| `cx_parts_chart.html` の内容を正とする統合 | `cx_parts_chart.html` | 📋 検討中 |
| UI原則の既存箇所への段階適用（44px / focus-visible / on-color） | 操作系全ファイル | 📋 検討中 |
| score.html の iOS アプリ化（ネイティブカメラ・リプレイ） | `ios/BeyHUD`, `score.html` | ✅ 実装済（実機確認済） |
| iOS アプリ: 外部モニター専用 16:9 画面 | `ios/BeyHUD` | ✅ 実装済（HDMI 専用画面・HUD 複製・ズーム同期） |
