---
description: iOS対応必須ルール。touch-action・viewport・タップ遅延対策の維持。
---

## iOS 対応（変更禁止）

### 必須対応

- **全ボタンに `touch-action: manipulation` を付与**（iOS タップ遅延 300ms 対策）
- `handleTouch` 等のタップ遅延対策ロジックを維持すること
- viewport メタタグは以下を維持:

```html
<meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
```

### 新規ボタン追加時

インラインスタイルまたは CSS クラスで必ず `touch-action: manipulation` を付与する。

```html
<!-- インライン例 -->
<button style="touch-action: manipulation;" onclick="...">ボタン</button>

<!-- CSS例 -->
button { touch-action: manipulation; }
```
