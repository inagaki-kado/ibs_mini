---
paths:
  - "score.html"
  - "ios/**"
---

## score.html 保護（変更禁止）

> **2026-12-08 に Ver.35 デザイン（外部レビューの提案「B案」）へ切り替えた。** フォント・発光・色のルールはこの版に合わせて書き直している。
> 見た目の上書きは `<style id="design-b">`（`</head>` の直前）に集めてある。上の基本スタイルを直接いじるより、このブロックで上書きする。
> 切り替え前の見本と比較ページ（`score_design_b.html`・`design_compare.html`）は手元のみ（未コミット）。
>
> **2026-12-15 に「公式大会画面に寄せたデザイン」（design-official）を本番へ反映した。** 見本 `score_design_official.html`（2026-12-26 に `バックアップ/整理_20261226/` へ移動）で Gemini レビュー3回を経たもの。
> `<style id="design-official">`（design-b の後ろ）と `<script id="design-official-js">`（`</body>` の直前）を design-b の上に重ねて上書きしている。下の項目のうち design-b 時代の記述は、design-official で上書きされた部分を「→」で注記した。
> - 画面の四隅に部品を分けて置く：左右端の縦長のポイント枠（何点先取かをマスで見せ、下端に点数）／上の角にベイ名の帯（黒地・緑の枠・タイプの丸アイコン）／下の角に選手カード（名前と、その上に RANK・BP・WR の1段）
> - 決まり手ボタン（運営用）はポイント枠の内側。`body.pro-mode` で消える
> - ALL 表示（`SHOW_ALL_BEYS`）は四隅の帯を隠し、画面中央に両者のデッキを大きく並べる（1人最大5本。`#of-deck`・`positionDeck()`）
> - 長いベイ名・選手名は「…」で省略せず、文字を縮めて収める（`fitDeckRow()`・`fitName()`）
> - 独自の部品は既存の要素（`#scoreN`・`#nameN` など）を移動・包むだけで、id と既存の処理は変えていない。`positionWinDisplay`・`adjustNameFontSize`・`createBitTypeIcon`・`updateBeybladeBar` は `window.X` で包んで上書きしている

- `./font/ChakraPetch-BoldItalic.ttf`（スコアの数字）と `./font/DSEG7Classic-BoldItalic.ttf`（旧版との互換で同梱を続ける）のパスを変更しないこと
- `body.pro-mode` / `body.green-mode` クラスの挙動を維持すること
- iPhone 17 Pro Max 横向き最適化を維持すること
- **フォントは2種**（Ver.35〜。以前の4種の使い分けはやめた）。Orbitron・DSEG7 を戻さないこと
  | フォント | 用途 |
  |---|---|
  | Chakra Petch | 英数字すべて（スコアの数字は同梱の `Chakra Petch Local`、ほかは Google Fonts の太字斜体） |
  | Noto Sans JP | 和文（選手名・コメント・キャッチフレーズ） |
  - → design-official（2026-12-15〜）でスコア画面は次の2種を足した。どちらも `./font/` に同梱（パスを変えないこと）
    | フォント | 用途 |
    |---|---|
    | IBC Score（`font/IBCScore-HeavyItalic.ttf`・`IBC Score Local`） | 点数・POINT・1P/2P・BATTLE・戦績・WINNER などの数字と英字。独自デザイン（`_make_hud_font.py` で生成。字形がもともと斜体なので `font-style: normal` で使う） |
    | Murecho Black（`font/Murecho-Black.ttf`・`Murecho Local`。OFL、`font/Murecho-OFL.txt`） | ベイ名・選手名・WINNER の名前・コメントの和文 |
- **発光（外へ広がる光・ネオンの点滅）を使わない。** 平らな面・斜めの切り欠き（`--b-cut-*`）・細い線（上端や側面の色の線）で見せる
  - 色は「ライム `--b-accent`（強調）＋ P1 シアン `--b-p1`＋ P2 クリムゾン `--b-p2`＋無彩色」に絞る。サイバーダークのテーマ色とは別系統（score.html は表示系のため）
  - → design-official のスコア画面の部品は `--of-p1`（青 #22d3ee→#1d4ed8）／`--of-p2`（ピンク #ff2d87→#e11d48）／ベイ名の帯の枠 `--of-green`（#39e639）を使う。発光を使わない方針は同じ
  - ランクは発光の代わりに色の札。XF だけ金色の札に光が走る（`b-shimmer`）。`gold-pulse` は使わない
  - WINNER の帯は上下のライムの線。`win-gold-pulse` は止めている
- **決まり手エフェクトの出現アニメーション4種は個別に維持**すること
  （`xtreme-in` / `burst-in` / `over-in` / `spin-in`。`xtreme-pulse` の明滅は Ver.35 で外した）。
  共通アニメーションへの統合禁止。会場モニターは遠距離・視界の端から見られるため、
  決着を0.5秒で伝える大きな動きは**装飾ではなく機能**
  - 決まり手のときだけ、文字の後ろに画面を斜めに横切る帯（`#effect-overlay:has(.effect-finish-style)::before`）を出す。READY SET・カウントダウン・NEXT では出さない
- **カウントダウン演出3種も個別に維持**（`zoomInBounce` / `slideCutIn` / `explodeShoot`）
- **システムボタンをドロワー等に収納しないこと**。`body.pro-mode`（`SYS_PRO` でリモート切替可）
  で全ボタンが消えるため、配信中のクリーン表示は既に解決済み。
  ドロワー化は本番中のタップ数を増やす改悪になる
  - ボタンは普段は控えめ（薄く表示）。点灯中は塗りつぶさず、上端のライムの線だけ（HUD・STAT は普段から点灯しているため）
  - 絵文字は文字に置き換えている（PRO / HUD / STAT / UNDO、リプレイの LOOP・2X）
- **スコアの数字は暗い板の上に白の斜体**（Ver.35〜。板の上端に選手の色の線）。縁取り（`-webkit-text-stroke`）は 0。
  カメラ映像の上で数字を確実に読ませるため、板をなくしたり、Glow を足したりしないこと
  - → design-official では点数をポイント枠の下端（暗い板）に移し、選手の色の数字にした。暗い板の上に置く・Glow を足さない、は同じ
- **決まり手の割合は 2×2 の表＋色分けの横棒**（`.pv-finbar`。`renderFinishRates` を包んで更新）。ベイ名の枠は表の下端に合わせて置く（`layoutBeyBoxes()`）。登録ベイ3本までなら戦績と重ならない（2026-12-08 計測）
  - → design-official では試合中の画面から決まり手率（`.fin-group`・`.pv-finbar`）を外し、ベイ名の帯は上の角に固定。次戦予告など別画面の決まり手表示は従来どおり
- `peer.on('connection')` → `conn.on('data')` のハンドリング構造を変更しないこと
- URL パラメータ自動接続 `score.html?peer=XXXX` の動作を維持すること

## score.html 固有仕様

OBS用HUDディスプレイ（**受信専用**・Ver.35）。管理アプリから PeerJS で制御される。

### 状態の復元

- `localStorage` キー: `tbh_score_match_state`（大会アプリのキーとは完全に別系統）
- 保存内容: スコア・試合数・選手名・勝利ポイントモード・ベイブレード名・戦績（RANK/BP/WR と決まり手率の母数 `finBase`）・大会ロゴ（`data:` の大きな画像は除く）・WINNER を出している側（`winner`）
- **決着後に再読み込みしたら WINNER 表示も戻す**（戻さないと「決着済み」だけが残り、点数ボタンが効かなくなる）
- **復元中は保存しない**（`isRestoringState`）。保存すると `savedAt` が更新され、再読み込みのたびに3時間の期限が延びて前回大会の WINNER が残り続ける
- WINNER を出したら（決まり手ボタン・`P1_WIN`/`P2_WIN` のどちらでも）「決着済み」（`isFinished`）にする
- 管理アプリからの ±1（`P1_PLUS` 等）も UNDO に積み、保存する。勝敗の判定はしない（点数の訂正用）
- `saveMatchState()` が各操作時に保存、`restoreMatchState()` が起動時に復元
- **保存から3時間（`MATCH_STATE_MAX_AGE_MS`）を超えた場合は復元せず破棄する**
  → 翌週の大会で OBS を起動したときに前回大会のスコアが表示される事故を防ぐため
- 復元が実行された場合のみ画面に通知を出す

### UNDO

- `undoStack` にスナップショットを積み、直近 `UNDO_LIMIT`（20件）まで巻き戻せる
- `pushUndoSnapshot()` で保存、`undoLastAction()` で復元
- ボタンは画面右下（stats と winpoint の間）に配置
- UNDO では点数・勝利点・決まり手の点灯に加え、選手名・ベイ名・戦績・WINNER 表示も戻す（`SYS_SWAP` の取り消しで左右がちぐはぐにならないように）
- `P1_WIN`/`P2_WIN`・`SYS_SWAP`・管理アプリからの ±1 も UNDO に積む
- `undoStack` は localStorage に保存しない（メモリ内のみ・リロードで消える）

### リプレイ

- `MediaRecorder` の**リングバッファ方式**。`recorderChunks` に蓄積し、
  `pruneRecorderChunks()` が `REPLAY_BUFFER_MS`（60秒）を超えた古いチャンクを捨てる
- 旧実装（`stop()` / `start()` を定期的に繰り返す方式）には戻さないこと。
  iOS Safari の MediaRecorder は `stop()` 完了（`onstop`）後でないと Blob が生成できず、
  周期的な停止・再開はフレーム落ちと取りこぼしの原因になる
- 上記はブラウザ版の仕組み。**iOSアプリ（BeyHUD）内ではリプレイをネイティブが担当する**（下記「iOSアプリ連携」参照）

### カメラ映像の拡大・位置（`applyTransforms()`）

- 2本指ピンチで拡大（1〜5倍）、1本指ドラッグで移動、「180」ボタンで180°回転。値は `tbh_cam_*` に保存され、再起動後も引き継ぐ。リプレイ映像も同じ値を使う（iOS アプリではネイティブのカメラ・リプレイ層にも `transform` で反映）
- **移動は「拡大している分」だけに制限する**（等倍なら動かない）。起動時・`resize` 時にも補正し、保存済みのずれた値を画面内へ戻す
  - 理由: 制限がなかったため、2026-11 に実機で映像が下方向に約408pxずれて丸ごと画面外に出て、カメラが動いていないように見えた（ずれは保存されるので再起動しても直らなかった）
- **RL（画面上の RL ボタン・リモートの `SYS_RELOAD`）**（`reloadWithCameraReset()`）: 拡大を等倍・位置を中央に戻して保存してから再読み込みする。180°回転は設置の向きなので残す
  - 遠隔の RL でも画角が初期状態に戻るので、試合中に使うと合わせておいた拡大・位置はリセットされる
- テンキー「*」は**再読み込みのみ**（画角は戻さない）

### 勝敗表示（WINNER）の配置（`finishGame()` → `positionWinDisplay()`）

- **WINNER の帯は、左右の点数の間・点数と同じ段に収める**（「2 WINNER ○○ 4」の1段）。表示のたびに点数・選手名欄・「BATTLE 1」表示の位置を測り、帯の位置（`--win-top` / `--win-left`）と縮小率（`--win-scale`）を決める
  - 帯の上端は選手名欄・BATTLE 表示より下。点数の間に収めると 0.6 倍未満になる場合だけ、点数の下に出す
  - **点数の下（画面下）は試合後コメント（`MATCH_COMMENT` → `#match-comment-box`、帯より手前に重なる）の場所として空けておくこと。** 帯を点数の下へ動かすと、コメントで勝者名が隠れる
  - 理由: 以前は画面上から38%の固定位置で、横画面では点数の数字に重なり勝敗が読み取りにくかった（2026-11）
- 文字サイズ・金色のグラデーション・`win-gold-pulse`・出現アニメーションは変えていない（縮小は帯全体にかける）
- 確認時は実機の左右の安全領域（iPhone 横向きで約62px。点数が内側に寄る）と、プロモード・長い選手名・複数行コメントを再現すること

### 表示モード

- `body.pro-mode`: システムボタン全非表示（配信用クリーンモード・`SYS_PRO` でリモート切替）
- `body.green-mode`: クロマキー背景
- `body.hud-hidden`: HUD全体を非表示

### 複数接続

- `peer.on('connection')` は単一接続ではなく `activeConns` 配列で複数のPeerJS接続を同時に保持する（上限4本、5本目で最古を切断）
- 新しい接続が来ても既存接続は切断しない（親機とサブ機を同時接続するため）
- 接続ステータス（`#link-dot` の `connected` クラス）は「1本以上openなら点灯」
- `broadcastToConns(msg)` は将来の全接続一斉送信用ヘルパー（現状未使用）
- 既存の `data.type` ハンドラ群は無変更
- **回線が切れたときは `scheduleReconnect()` で繋ぎ直す。** 2秒から倍々に間をあけ（最大30秒）、起動時オフラインなどで peer が破棄されていれば同じ接続コードで作り直す。画面には `RECONNECTING... (Ns)` と出る
  - 理由: 以前は切れた直後に1回だけ `reconnect()` していたため、回線が戻る前は失敗と即再試行を繰り返し、起動時にオフラインだと再読み込みするまで繋がらなかった（2026-12 の外部レビューで判明）
- `P1_WIN`/`P2_WIN`・`MATCH_COMMENT` の2.2秒遅らせた表示は、リセット・UNDO・`SET_MATCH`・`SYS_HIDE_WIN` で取り消す（前の試合の WINNER が次の試合に出ないように）

### iOSアプリ連携（BeyHUD）

`ios/BeyHUD.xcodeproj` は score.html を包む iOS アプリ。**カメラ表示の滑らかさ向上とリプレイ安定化**が目的。
ネイティブ（Swift/AVFoundation）のカメラ層の上に、透過させた WKWebView で score.html を重ねる構成。

| 層（下→上） | 担当 |
|---|---|
| `CameraPreviewView` | 背面広角カメラ。60/120/240fps（1080p優先）。**起動時は毎回 60fps**（前回の選択は引き継がない。HDMI 出力が実質 60Hz のため、ふだんは 60fps で負荷・発熱を抑える。2026-12-05 に 120fps から変更）。120/240fps は「60」ボタンで切り替える（リプレイを高 fps のスローで見せたいとき）。実機 iPhone で 240fps 安定を確認済 |
| `ReplayPlayerView` | リプレイ再生（AVPlayer）。リプレイ中のみ表示 |
| WKWebView | score.html（HUD・PeerJS・スコア処理は従来通り） |

- **score.html の原本はリポジトリ直下の1つだけ。** ビルド時の Run Script（本体は `ios/bundle_web.sh`）が `score.html`・`maintitle_white.png`・`torabo_logo.png`・`font/ChakraPetch-BoldItalic.ttf`・`font/DSEG7Classic-BoldItalic.ttf`・`font/IBCScore-HeavyItalic.ttf`・`font/Murecho-Black.ttf`（＋`Murecho-OFL.txt`）・`ios/mirror.html` をアプリに同梱する。score.html を直したらアプリを再ビルドするだけで反映される
- **アプリに入る score.html のコピーだけ、CDN 読み込みを書き換える**（`bundle_web.sh`）。PeerJS / qrcodejs は同梱ファイル（`ios/vendor/`）から読み、Google Fonts は描画を止めない読み込み（`media="print" onload`）にする。ブラウザ版の score.html は CDN のまま
  - 理由: `<head>` の CDN 読み込みは描画を止めるため、会場 Wi-Fi が「つながっているがネットに出られない」状態だと **HUD が出ないまま固まり、タスクキルしても回線が戻るまで直らない**（2026-10-18・10-24 に実機で発生）
  - **score.html の CDN の URL・バージョンを変えたら、`ios/vendor/` のファイルと `bundle_web.sh` も合わせて更新すること。** 置換できないとビルドがエラーで止まる（気づかずに CDN 読み込みへ戻るのを防ぐ）
  - PeerJS の接続（シグナリング）自体はネット必須。回線が不安定な会場ではテザリングを使う
- score.html 側は `window.webkit.messageHandlers.beyNative` の有無で判定（`const NATIVE`）。**ブラウザでは `NATIVE = null` で全分岐が無効になり、従来動作のまま**
- アプリ内では `<html class="native-cam">` が付き、背景と `#camera-bg` を透過・非表示にする
- リプレイ: `ReplayRecorder` が約2秒ごとの完結した HEVC mp4 を書き続け、直近60秒を保持（録画を止めずにリプレイを生成）。score.html の `replayVideo` はアプリ内だけ `createNativeReplayVideo()` の代役オブジェクトに差し替わり、`<video>` と同じプロパティ/メソッドでネイティブ再生を操作する。**既存の REPLAY_* 処理は代役経由でそのまま動くため、`replayVideo` の使い方を変える場合は代役側も合わせること**
- コマ送りはアプリ内では撮影fpsの1コマ単位（240fpsなら1/240秒）。ブラウザ版は1/60秒
- 音声は扱わない（iOS 標準の画面収録のマイク録音と競合させないため）。**動画撮影はアプリに搭載せず、iOS 標準の画面収録を使う方針**
- **HDMI（外部ディスプレイ）は専用画面**（`ExternalDisplay.swift`・`ios/mirror.html`）。iOS 標準のミラーリングではなく、16:9 のステージにカメラ・リプレイ・HUD を重ねて出す
  - 接続中はスマホ側も 16:9 に収め（左右に黒帯）、レイアウトを HDMI と一致させる。iOS 標準の画面収録で録れるのはスマホ側なので、録画にも同じ HUD が入る
  - HDMI 側の HUD は score.html を動かさず、スマホ側 score.html の DOM の変化を複製して表示する（`MirrorScripts.swift` の送信側 → `mirror.html`）。PeerJS などのロジックはスマホ側にだけある
  - HDMI 側のカメラ映像はカメラのフレームを直接表示する（プレビューレイヤーを2枚つなぐとスマホ側が真っ黒になるため）
  - 外部出力は実質 60Hz 上限。高 fps の効果は主にリプレイのスロー
- 発熱・カメラのシステム圧力が高いと自動で fps を制限する（serious で 120fps まで。下がれば解除）。診断ログには、実際に fps が下がるときだけ記録する
- **画面収録の見張り**（`RecordingMonitor.swift`）: iOS 標準の画面収録が動いているかを見る。BeyHUD は全画面でステータスバーが出ず、録画中の赤い表示が見えないため
  - 録画中は **HDMI 側にだけ「● REC」**（右上・点滅）を出す。iPhone 側に出すと録画に映り込むので出さない
  - 録画が途中で止まったら、**iPhone と HDMI の両方に警告**「● 画面収録が止まりました」を出す（止まった後なので録画には入らない）。iPhone 側はタップで閉じる。録画を再開しても消える
  - 判定は `UIScreen.isCaptured` を使う。`sceneCaptureState` はアプリが後ろ（コントロールセンター等）にいる間は更新されず「収録中」のまま残るため（2026-12-05 実機で確認）。HDMI 接続中だけは `isCaptured` が画面の複製でも true になりうるため `sceneCaptureState` で判定する（HDMI 接続中の挙動は未確認）
  - 理由: 2026-11-21 の大会で、据え付けのとき本体を握り直した瞬間（画面ロックと思われる）に録画が止まり、3分で切れていたことに気付けなかった
  - BeyHUD は画面端の操作を一度目は受け流す（`preferredScreenEdgesDeferringSystemGestures = .all`）。アプリ内でコントロールセンターを開くには、右上の角から下へ**2回**スワイプする。アプリから画面収録を止める手段は iOS に無い
- **固まり対策**（`HUDViewController.swift`）: score.html の描画プロセスが落ちたら再読み込み／JS が12秒応答しなければ再読み込み／本文の準備完了（`domReady`）が15秒来なければ診断ログに記録。固まり監視と HDMI 複製は、ページ全体の読み込み完了（Web フォント待ちで来ないことがある）ではなく `domReady` で始める
- **診断ログ**（`Diagnostics.swift`）: アプリの Documents/`diagnostics.log`（約400KB）。起動・切替・メモリ・発熱・カメラ中断・固まり・前回の突然終了・MetricKit 診断・カメラの fps・画面収録の開始/停止（録画の長さ）・HDMI のつなぎ/外しを記録する。取り出し方は iPhone の「ファイル」→ このiPhone内 → BeyHUD、または Mac から次で取得:
  `xcrun devicectl device copy from --device <UDID> --domain-type appDataContainer --domain-identifier com.yamizaki.beyhud --source Documents/diagnostics.log --destination ./diagnostics.log`（iPhone のロック解除が必要）
- **素材保存モード**（`MaterialArchive.swift`。フリープレイ台の自動判定を作るための素材集め用）:
  - オン・オフは iPhone の「設定」→ BeyHUD →「素材を保存」（`Settings.bundle`、UserDefaults キー `materialSave`）。初期値オフ。score.html の画面には操作を置かない
  - リプレイ用の約2秒の区切り（`ReplayRecorder`）を、捨てる前にハードリンクで `Documents/material/<日時>/seg_*.mp4` に残す。再エンコードしないので撮影・リプレイの負荷は増えない。HUD は乗らない
  - `segments.csv`（区切りごとの開始・終了）と `events.csv`（決まり手ボタン・UNDO・新しい試合の時刻）は、同じ時計（ホスト時刻の秒）で書く。カメラのフレーム時刻と `CACurrentMediaTime()` は同じ時計
  - 空き容量が 3GB を切ったら保存を止め、診断ログに記録する。1時間で数GB使うので、素材を集める日だけオンにする
  - Mac では `_freeplay_proto/join_material.py <フォルダ>` で1本の動画（`material.mp4`）と正解リスト（`gt_material.csv`。UNDO で取り消した決まり手は除く）にまとめる
- JS ↔ Swift ブリッジ（PeerJS の `type` とは別系統）:

| 方向 | 名前 | 用途 |
|---|---|---|
| JS→Swift | `cameraStart` / `cameraCycle` | カメラ起動 / 60→120→240fps 切替（「60」ボタン） |
| JS→Swift | `transform` | 180°回転・ピンチ拡大・移動・リプレイ2xズーム（`rot`/`scale`/`tx`/`ty`/`rscale`/`ox`/`oy`） |
| JS→Swift | `replayStart` / `replayStop` / `replayPlay` / `replayPause` / `replayRate` / `replaySeek` / `replayStep` / `replayFlush` | リプレイ操作（`replayFlush` は素材保存モードで「新しい試合」としても記録） |
| JS→Swift | `matchEvent` | 素材保存モード用の操作の記録。`addScore()` が `{ev:'finish', p, t, pts}`、`undoLastAction()` が `{ev:'undo'}` を送る。オフなら何もしない |
| Swift→JS | `onNativeCamera` / `onNativeCameraFps` | カメラ状態・実測fps（FPSデバッグ表示） |
| Swift→JS | `onNativeReplay` | リプレイ状態（`t`/`dur`/`paused`/`rate`、失敗時 `error`） |
| アプリ側 | `domReady` | 本文の準備完了の通知（アプリが差し込むスクリプトから送る。score.html 側のコードではない） |
| アプリ側 | `beyMirror` | HDMI 複製用の DOM 変化（`MirrorScripts.swift` の差し込みスクリプトから送る） |

- ビルド: Xcode で `ios/BeyHUD.xcodeproj` を開き、Signing の Team に Apple ID を設定して実機へ ▶（Simulator にはカメラがないためカメラ・リプレイは実機で確認する）
- 無料の Apple ID で署名したアプリは **7日で起動できなくなる**。大会の直前に Xcode から ▶ で入れ直しておく（コマンドラインの xcodebuild ではプロファイルを更新できないことがある）
