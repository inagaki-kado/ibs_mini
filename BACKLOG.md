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
