---
paths:
  - "index.html"
  - "player_stats.html"
---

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

## player_stats.html 固有仕様

- **Google Sheets CSV**（公開URL）から `fetch` で取得
- `🌀 ベイ集計` シート: お気に入りベイブレード上位5件
- 用語: **BLADER / ブレーダー**（「PLAYER」は使わない）
- 受賞歴は日付降順ソート
- ライバルをクリックするとジャンプ検索
