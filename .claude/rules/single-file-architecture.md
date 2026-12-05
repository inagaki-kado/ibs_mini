---
description: single-file アーキテクチャ制約。CSS・JSのHTML外部分割禁止。
---

## Single-File アーキテクチャ（変更禁止）

このプロジェクトの全HTMLファイルは**完全自己完結型**。ビルドツール不要。

### 必須ルール

- **CSS・JSは全てHTMLファイル内に埋め込む**（`<style>` / `<script>` タグ内）
- 外部 `.css` / `.js` ファイルへの分割は禁止
- 例外: `parts.csv`（パーツマスターデータ）と `./font/DSEG7Classic-BoldItalic.ttf` のみ外部参照可

### CDN 利用は許可

以下の CDN 参照は維持・追加可:

- Tailwind CSS (CDN)
- PeerJS v1.5.2 — `https://unpkg.com/peerjs@1.5.2/dist/peerjs.min.js`
- Google Fonts (Orbitron / Noto Sans JP / Chakra Petch / Rajdhani)
- FontAwesome 6.5.0 (CDN)
- Chart.js 4.4.1 (CDN)
- JSZip 3.10.1 (CDN)

### file:// 制限

`fetch('parts.csv')` はローカルの `file://` では動作しない。
開発時は **Cursor Live Server** 等でサーバー経由アクセスすること。
