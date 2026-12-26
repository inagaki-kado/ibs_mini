---
paths:
  - "tournament.html"
  - "tournament_de.html"
  - "tournament_evo.html"
  - "tournament_de_sub.html"
  - "block.html"
  - "tag.html"
  - "souatari.html"
  - "freebattle.html"
  - "score.html"
  - "spectator.html"
  - "index.html"
  - "showcase.html"
  - "player_stats.html"
  - "sit_battleleague.html"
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
