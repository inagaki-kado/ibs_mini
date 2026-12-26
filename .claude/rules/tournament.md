---
paths:
  - "tournament.html"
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
