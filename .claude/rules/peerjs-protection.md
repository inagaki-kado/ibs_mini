---
description: PeerJS メッセージタイプ値の変更・削除禁止
---

## PeerJS メッセージタイプ保護（変更禁止）

score.html や各管理アプリの PeerJS 通信で使われる `type` 値は**変更・削除禁止**。
新機能は必ず新しい `type` 値を追加すること（既存 type の流用・リネーム不可）。

### 保護対象 type 一覧

| type | 用途 |
|---|---|
| `REMOTE_CMD` | スコア加算・リセット・カメラ反転等のシステムコマンド |
| `SET_MATCH` | プレイヤー名・戦績・大会名のセット |
| `SHOW_PREVIEW` | 次戦予告オーバーレイ表示 |
| `HIDE_PREVIEW` | 次戦予告オーバーレイ非表示 |
| `NEXT_BATTLE_CALL` | 旧互換（削除禁止） |
| `SHOW_OVERLAY` | 大会結果等の全画面HTML表示 |
| `HIDE_OVERLAY` | 全画面オーバーレイ非表示 |
| `SCROLL_OVERLAY` | オーバーレイスクロール |
| `SET_BEYBLADE` | 使用ベイブレード名の表示反映 |
| `BLOCK_INIT` | ブロック子機への一括初期化 |
| `SHOW_SCORE_VIEW` | 次戦予告・休憩・オーバーレイを全て非表示にしてスコア画面へ戻す |
| `BREAK_START` | 休憩中オーバーレイ表示 |
| `BREAK_END` | 休憩中オーバーレイ非表示 |

### 追加ルール

- `SHOW_OVERLAY` を送信した場合、モーダルを閉じる時に必ず `HIDE_OVERLAY` も送信すること
- `BREAK_START` には `p1` / `p2` / `logoDataUrl` / `previewBackground` / `logoSrc` / `showLogo` を含めること
