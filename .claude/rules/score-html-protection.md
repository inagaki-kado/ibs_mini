---
description: score.html 固有の保護ルール。フォントパス・表示モード・iPhone最適化の維持。
globs: ["score.html"]
---

## score.html 保護ルール（変更禁止）

score.html は OBS Browser Source として使用するリアルタイム HUD。
以下は**変更禁止**。

### フォント

- `./font/DSEG7Classic-BoldItalic.ttf` のパスを変更しないこと
- 7セグスコア表示に使用。パス変更で OBS 上の表示が壊れる

### 表示モード

- `body.pro-mode` クラスの挙動を維持すること
- `body.green-mode` クラスの挙動を維持すること

### デバイス最適化

- iPhone 17 Pro Max 横向き最適化レイアウトを維持すること

### PeerJS 受信

- `peer.on('connection')` → `conn.on('data')` のハンドリング構造を変更しないこと
- URL パラメータ自動接続 `score.html?peer=XXXX` の動作を維持すること
