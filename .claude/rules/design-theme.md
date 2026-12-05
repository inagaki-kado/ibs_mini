---
description: サイバーダークテーマ変更禁止。カラーパレット・フォント・Tailwindクラス名の保護。
---

## デザインテーマ「サイバーダーク」（変更禁止）

全管理アプリで統一。UIマスターは `tournament.html`。

### カラーパレット（変更禁止）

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

### フォント（変更禁止）

- 英数字: **Orbitron**
- 日本語: **Noto Sans JP**
- score.html 専用: **Chakra Petch**（スコアボード）、**DSEG7 Classic**（7セグ表示）

### アクセントカラー（ファイル別・変更禁止）

| ファイル | アクセント |
|---|---|
| `tournament.html` / `tournament_de.html` / `tournament_evo.html` / `souatari.html` | 青 `#0ea5e9` |
| `tag.html` | ピンク `#ec4899` |
| `freebattle.html` | オレンジ `#fb923c` |
| `block.html` | 緑 `#22c55e` |
| `player_stats.html` | 緑 `#00ff88` |

### 適用ルール

- `tournament.html` のボタン配置・ヘッダー構成を UI マスターとして他アプリに準拠させる
- Tailwind クラス名・カラーキーのリネーム禁止
- カラーテーマの変更は Claude Code 直接修正禁止（チェックリスト #6 UI/CSS 該当）
