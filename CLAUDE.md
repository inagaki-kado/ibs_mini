# 板橋ベイブレード会 — 大会運営システム CLAUDE.md

ベイブレードX大会をリアルタイム運営するための**単一HTMLファイル群**（ビルド不要・全CSS/JSをHTMLに埋め込み）。
板橋ベイブレード会（X: @yamizaki）。開発者: 稲垣（INASSY / Inagaki Yammy）。

このファイルには全画面共通の決まりだけを置く。画面ごとの仕様は `.claude/rules/`、一覧表は `REFERENCE.md` にある。

## 触る前に読む文書

`.claude/rules/` は対象のファイルを開くと自動で読み込まれる。読み込まれていなければ自分で読む。

| 触るもの | 読む文書 |
|---|---|
| UI の新規実装・変更（どの画面でも） | [`.claude/rules/ui.md`](.claude/rules/ui.md)。**6原則に照らした確認結果を1行で報告する** |
| `score.html`・`ios/` | [`.claude/rules/score-html.md`](.claude/rules/score-html.md)（フォント4種・演出・システムボタンの配置は変更禁止） |
| `tournament_de.html`・`tournament_de_sub.html` | [`.claude/rules/tournament-de.md`](.claude/rules/tournament-de.md) |
| `tournament.html` | [`.claude/rules/tournament.md`](.claude/rules/tournament.md) |
| `block.html`・`tournament_main.html` | [`.claude/rules/block.md`](.claude/rules/block.md) |
| `index.html`・`player_stats.html` | [`.claude/rules/public-pages.md`](.claude/rules/public-pages.md) |
| アプリ間のメッセージ（`type`・`cmd`） | `REFERENCE.md` 1章・10章（データの中身は5〜7章） |
| 保存（localStorage） | `REFERENCE.md` 11章 |
| パーツ登録／レポート／BP計算 | `REFERENCE.md` 2章／4章／12章 |
| 新機能の相談 | [`BACKLOG.md`](BACKLOG.md) |

## 作業方針

**ユーザーの依頼を受けたら、Claude Code が調査し、そのまま直接実装する。** 規模は問わない。手動実装や claude.ai への引き継ぎは前提としない。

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

- PeerJS: 既存 `type` の変更・削除は禁止。新機能は新しい `type` を追加する（下記「絶対に守るルール」2章）
- デザインテーマ（サイバーダーク）・`localStorage` キー/スキーマは無断で変更しない
- 同じバグを2回直した、または「なぜそうなっているか」説明できない場合は、前の仮説を捨てて調べ直す。それでも直らなければユーザーに判断を仰ぐ
- 紹介文の生成（最新大会・個別・全員）は `PROMPT_TEMPLATES.md`「選手紹介文生成」を使う
- ユーザーが「調査だけ」と指定した場合は実装せず調査結果のみ報告する

### 実装後の報告フォーマット

```
## 変更内容
- ファイル: [ファイル名]
- 箇所: [関数名] Lxxx 付近
- 内容: [1〜2文]

## 確認手順
[ローカルサーバー（localhost:5500）でのテスト方法]

## 未確認の点
[確かめられなかったこと。無ければ省く]
```

### 例外

- **ドキュメント**（`CLAUDE.md` / `REFERENCE.md` / `.claude/rules/` / `BACKLOG.md` / `PROMPT_TEMPLATES.md`）はユーザーが明示した場合、直接編集してよい

## ファイル一覧

| ファイル | 役割 | アクセントカラー |
|---|---|---|
| `tournament.html` | メイン大会管理（ブロック戦シングルエリミ・ベイ登録・参加者管理） | 青 `#0ea5e9` |
| `tournament_de.html` | ダブルエリミネーション大会管理（標準DE・4色抽選・GFリセット） | 青 `#0ea5e9` |
| `tournament_de_sub.html` | 子機（サブ機・4桁コード接続）。`tournament_de.html` のLB担当用。`tournament.html` / `souatari.html` にもつながる | 青 `#0ea5e9` |
| `tournament_evo.html` | EVO JAPAN 2026向け拡張版（当日参加抽選タブ付き） | 青 `#0ea5e9` |
| `tournament_main.html` | ブロック戦＋子機（`block.html`）連携用の親機。DE 非対応 | 青 `#0ea5e9` |
| `tag.html` | タッグリーグ管理（スイス＋決勝T） | ピンク `#ec4899` |
| `souatari.html` | 総当たりリーグ管理 | 青 `#0ea5e9` |
| `freebattle.html` | フリー対戦管理 | オレンジ `#fb923c` |
| `sit_battle.html` | S.I.T BATTLE LEAGUE の対抗戦運営 | — |
| `block.html` | ブロック戦子機（スタジアム担当者用）。親機は `tournament_main.html` | 緑 `#22c55e` |
| `score.html` | OBS用HUDディスプレイ（受信専用・Ver.35） | — |
| `player_stats.html` | ブレーダー統計ポータル（Google Sheets連携） | 緑 `#00ff88` |
| `lottery.html` | 抽選アプリ | — |
| `spectator.html` | 観客向け表示 | — |
| `score_sub.html` | `tournament_de_sub.html` 連携用の軽量スコアHUD（1920×1000ディスプレイ想定。Tailwind・DSEG7・カメラ機能不使用） | — |
| `deck_entry.html` / `team_entry.html` | 参加者用のデッキ登録ページ／S.I.T のオーダー＆デッキ登録ページ | — |
| `ios/BeyHUD.xcodeproj` | `score.html` を包む iOS アプリ（ネイティブカメラ＋リプレイ） | — |
| `index.html` | 公開用クラブサイト | — |
| `sit_battleleague.html` | S.I.T BattleLeague の公開ページ | — |
| `showcase.html` | 他クラブへのシステム紹介用プレゼンポータル | — |
| `parts.csv` | ベイブレードパーツマスターデータ。**写しなので直接編集しない**。正本は `kamenacebeyblade/kamen-a-rules` の `refs/parts.csv`。`.github/workflows/sync-parts-csv.yml` が毎時取り込む（急ぐときは Actions から手動実行） | — |
| `cx_parts_chart.html` | CXパーツ参照チャート（`souatari.html`/`freebattle.html` からiframe参照） | — |
| `maintitle_white.png` | クラブロゴ（白抜き・945×945、透明余白あり） | — |
| `maintitle_white_trim.png` | 同ロゴの透明余白除去版（773×481）。**イベントレポート専用**。削除禁止 | — |

管理アプリと `score.html`（OBS のブラウザソース）は、4桁コードの PeerJS（**v1.5.2 固定**）でつながる。管理アプリが送り、`score.html` が受ける。
例外は `block.html` で、`tournament_main.html` と文字列の貼り付けで受け渡す。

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

> 塗りの上に文字を載せる場合の文字色は[`.claude/rules/ui.md`](.claude/rules/ui.md) の on-color トークンを参照すること。

- `tournament.html` を**UIマスター**とし、他アプリのボタン配置・ヘッダー構成をそれに準拠させる
- 英数字フォント: **Orbitron** / 日本語フォント: **Noto Sans JP**
- Tailwind クラス名・カラーキーのリネーム禁止

### 公開ページの例外（CEO 2026-11-26）

`index.html` / `player_stats.html` は上の「変更禁止」の対象外。触る前に [`.claude/rules/public-pages.md`](.claude/rules/public-pages.md) を読む。

## ⚠️ 絶対に守るルール（変更禁止）

### 1. single-file アーキテクチャ
- CSS・JSは全てHTMLに埋め込む
- 外部ファイルへの分割禁止（`parts.csv`・`./font/` ファイル・`sw.js` を除く）
- `sw.js` は、ネットが切れても管理アプリ7画面を開けるようにする保存役（`score.html` と公開ページは対象外）。画面を増やすときは `sw.js` の `APP_PAGES` に足し、その画面の末尾に登録の `<script>` を入れる
- 既存の CDN の参照は維持・追加してよい

### 2. メッセージ `type` の保護
- **既存の `type` は変更・削除禁止。** 一覧は `REFERENCE.md` 10章。**表に無くても、コードで使われていれば同じく保護の対象**
- 新機能は新しい `type` を定義し、10章の表に足す。`score.html` に `cmd` を足したら1章の表に足す
- `SHOW_OVERLAY` を送信した場合、モーダルを閉じる時に必ず `HIDE_OVERLAY` も送信する

### 3. iOS対応
- 全ボタンに `touch-action: manipulation` を付与（iOS遅延対策）
- `handleTouch` 等のタップ遅延対策ロジックを維持すること
- `maximum-scale=1.0, user-scalable=no` のviewport設定を維持

### 4. file:// 制限
- `fetch('parts.csv')` はローカルの `file://` では動作しない
- 開発時はローカルサーバー経由でアクセスすること（macOS 環境）:
  ```bash
  cd "/Users/yamiz/Documents/ベイ会アプリ" && python3 -m http.server 5500
  ```
  → `http://localhost:5500/tournament_de.html` 等で開く。VS Code の Live Server 拡張でも可
- 実機 iPhone で確認する場合は Mac と同一 Wi-Fi で `http://<MacのIP>:5500/` にアクセス（IP は `ipconfig getifaddr en0`）。iOS Simulator でも確認可

### 5. localStorage

容量の上限は約5MB。達すると `saveState()` が無言で失敗し続け、**大会進行データが保存されなくなる**。

- キー名・スキーマを無断で変更しない（一覧は `REFERENCE.md` 11章）
- **写真・編集後記を大会状態のキー（`tbh_tournament_de` など）に混ぜない。** レポート機能の実装時に `saveState()` / `loadState()` を変更しない
- **写真は必ず圧縮してから保存する**（無圧縮の iPhone 写真は4〜7MB）
- 写真の保存は必ず try/catch で囲み、QuotaExceededError を握りつぶさない
- **写真データを PeerJS メッセージや Google Sheets の同期ペイロードに含めない**
- ベイ確認写真の読み取り・削除は、旧キー（`bayPhoto_` + 生の参加者名）も対象にする

## ベイ名の組み立て（パーツ登録・全アプリ共通）

- パーツの表示名（`parts.csv` の HUD表示用名称）をつなげてベイ名を作る。対象: `tournament.html` / `tournament_de.html` / `tournament_evo.html` / `tournament_main.html` / `freebattle.html` / `tag.html` / `sit_battle.html` / `deck_entry.html` / `team_entry.html`
- **連結は各ファイルの `joinBeyParts()` を使う。** 基本は間を詰めるが、数字で終わるパーツの直後に数字で始まるパーツが続くときだけ半角スペースを挟む
  - 例: ウィザードアローV2 ＋ 1-60 ＋ F →「ウィザードアローV2 1-60F」（詰めると「V21-60」と読めてしまう）／ドランソード3-60F は従来どおり
- `parts.csv` の表示名に空白を入れて区切ろうとしないこと。読み込み時に `trim()` で消える
- 2026-11 以前に「〜V21-60」形式で登録・記録されたベイ名は、新しい表記と別のベイとして集計される

## 開発環境（macOS）

- シェルは zsh（日本語パスは必ず引用符で囲む）。改行は LF
- `node` / `pwsh` は未インストール。検証は Python 版を使う:
  `python3 _verify_de_bracket.py`（20人DEのルーティング全出力）/
  `python3 _verify_lb_map.py`（参考画像との LB 対応表）/
  `python3 _verify_cp.py`（キャッチコピー生成のセルフチェック）。共通ロジックは `_de_topology.py`
- iOS アプリのビルドは Xcode 27。署名は自動署名（Apple ID）
- 大きな動画（`movie.mov` 等）は直下にあるが、アプリの動作には不要
