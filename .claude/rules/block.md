---
paths:
  - "block.html"
  - "tournament_main.html"
---

## block.html 固有仕様

- **3人チーム戦**: 先鋒・次鋒・大将の3ポジション
- **生存ルール（サバイバル）**: 勝者は次の相手と連続対戦。負けた側のみ交代
- 3本先取でチーム勝利
- 親機は `tournament_main.html`。`BLOCK_INIT`（親機→子機）と `BLOCK_RESULT`（子機→親機）を、**コピーした文字列の貼り付け**で受け渡す
- `block.html` は PeerJS を使わない（2026-12-26 にコードで確認。旧 CLAUDE.md の「独立した PeerJS 接続を持つ」は誤り）
