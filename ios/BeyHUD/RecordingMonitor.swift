import UIKit

// MARK: - 画面収録の見張り

/// iOS 標準の画面収録が動いているかを見張る。
///
/// BeyHUD は全画面表示でステータスバーが出ないため、録画中の赤い表示がアプリの中では見えない。
/// 2026-11-21 の大会では、据え付けのときに本体を握り直した瞬間（画面ロックと思われる）に録画が止まり、
/// 3分で切れていたことに気付けなかった。そこで:
///  - 録画中は HDMI 側にだけ「● REC」を出す（iPhone 側に出すと録画に映り込むため出さない）
///  - 録画が途中で止まったら、iPhone と HDMI の両方に警告を出す（止まった後なので録画には入らない）
///  - 開始・停止を診断ログに残す
/// 状態は HUDViewController が、スマホ側シーンの `sceneCaptureState` から `update(captured:)` で渡す。
final class RecordingMonitor {
    static let shared = RecordingMonitor()
    static let changed = Notification.Name("BeyRecordingStateChanged")
    private init() {}

    /// いま画面収録中か
    private(set) var isRecording = false
    /// 録画が途中で止まった警告を出しているか（再開するか、iPhone 側でタップするまで出し続ける）
    private(set) var showsStoppedWarning = false
    private var startedAt: Date?
    private var known = false

    func update(captured: Bool) {
        if !known {
            // 起動直後の最初の値は「変化」ではないので、警告は出さない
            known = true
            isRecording = captured
            if captured {
                startedAt = Date()
                Diagnostics.shared.log("画面収録中の状態で起動しました")
            }
            post()
            return
        }
        guard captured != isRecording else { return }
        isRecording = captured
        if captured {
            startedAt = Date()
            showsStoppedWarning = false
            Diagnostics.shared.log("● 画面収録が始まりました")
        } else {
            let length = startedAt.map { Self.format(Date().timeIntervalSince($0)) } ?? "不明"
            startedAt = nil
            showsStoppedWarning = true
            Diagnostics.shared.log("⚠️ 画面収録が止まりました（録画の長さ 約\(length)）。\(Diagnostics.shared.statusLine())")
        }
        post()
    }

    /// iPhone 側で警告をタップしたとき
    func dismissWarning() {
        guard showsStoppedWarning else { return }
        showsStoppedWarning = false
        Diagnostics.shared.log("録画停止の警告を閉じました")
        post()
    }

    private func post() {
        NotificationCenter.default.post(name: Self.changed, object: nil)
    }

    private static func format(_ seconds: TimeInterval) -> String {
        let s = max(0, Int(seconds.rounded()))
        return s >= 60 ? "\(s / 60)分\(s % 60)秒" : "\(s)秒"
    }
}

// MARK: - 表示（REC と録画停止の警告）

/// ステージ（16:9）の上に重ねる表示。HDMI 側は `showsRecBadge = true` で「● REC」も出す。
/// 警告が出ていないときはタッチを素通しする（下の score.html の操作を妨げない）。
final class RecordingOverlayView: UIView {
    private let showsRecBadge: Bool
    private let dismissible: Bool

    private let recBadge = UIView()
    private let recDot = UIView()
    private let recLabel = UILabel()
    private let warningBox = UIView()
    private let warningTitle = UILabel()
    private let warningBody = UILabel()

    // サイバーダークの配色（cyber-bg / cyber-red / cyber-text）
    private static let bg = UIColor(red: 0x0a / 255, green: 0x0e / 255, blue: 0x17 / 255, alpha: 0.92)
    private static let red = UIColor(red: 1, green: 0, blue: 0x55 / 255, alpha: 1)
    private static let text = UIColor(red: 0xe2 / 255, green: 0xe8 / 255, blue: 0xf0 / 255, alpha: 1)

    /// - Parameters:
    ///   - showsRecBadge: 録画中に「● REC」を出すか（HDMI 側だけ true）
    ///   - dismissible: 警告をタップで閉じられるか（操作できる iPhone 側だけ true）
    init(showsRecBadge: Bool, dismissible: Bool) {
        self.showsRecBadge = showsRecBadge
        self.dismissible = dismissible
        super.init(frame: .zero)
        backgroundColor = .clear

        recBadge.backgroundColor = Self.bg
        recBadge.layer.borderColor = Self.red.cgColor
        recBadge.isHidden = true
        recDot.backgroundColor = Self.red
        recLabel.text = "REC"
        recLabel.textColor = Self.red
        recBadge.addSubview(recDot)
        recBadge.addSubview(recLabel)
        addSubview(recBadge)

        // cyber-red は塗りに文字を載せるとコントラストが足りないため、暗い背景＋赤文字＋赤枠にする
        warningBox.backgroundColor = Self.bg
        warningBox.layer.borderColor = Self.red.cgColor
        warningBox.isHidden = true
        warningTitle.text = "● 画面収録が止まりました"
        warningTitle.textColor = Self.red
        warningTitle.textAlignment = .center
        warningBody.text = dismissible
            ? "録画を続けるなら、コントロールセンターから再開してください\n（この表示はタップで閉じます）"
            : "録画を続けるなら、iPhone のコントロールセンターから再開してください"
        warningBody.textColor = Self.text
        warningBody.textAlignment = .center
        warningBody.numberOfLines = 0
        warningBox.addSubview(warningTitle)
        warningBox.addSubview(warningBody)
        addSubview(warningBox)

        if dismissible {
            warningBox.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(warningTapped)))
        }
        NotificationCenter.default.addObserver(self, selector: #selector(refresh), name: RecordingMonitor.changed, object: nil)
        refresh()
    }

    required init?(coder: NSCoder) { fatalError() }

    deinit { NotificationCenter.default.removeObserver(self) }

    override func layoutSubviews() {
        super.layoutSubviews()
        let h = bounds.height, w = bounds.width
        guard h > 0, w > 0 else { return }

        // 「● REC」: 右上の小さな札。大きさはステージの高さに合わせる
        let badgeH = h * 0.05
        let font = UIFont.monospacedSystemFont(ofSize: badgeH * 0.55, weight: .heavy)
        recLabel.font = font
        recLabel.sizeToFit()
        let dot = badgeH * 0.4
        let pad = badgeH * 0.3
        let badgeW = pad + dot + pad * 0.7 + recLabel.bounds.width + pad
        let inset = h * 0.03
        recBadge.frame = CGRect(x: w - inset - badgeW, y: inset, width: badgeW, height: badgeH)
        recBadge.layer.cornerRadius = badgeH / 2
        recBadge.layer.borderWidth = max(1, badgeH * 0.05)
        recDot.frame = CGRect(x: pad, y: (badgeH - dot) / 2, width: dot, height: dot)
        recDot.layer.cornerRadius = dot / 2
        recLabel.frame.origin = CGPoint(x: recDot.frame.maxX + pad * 0.7, y: (badgeH - recLabel.bounds.height) / 2)

        // 警告: 画面中央の大きな札
        let boxW = w * 0.62
        warningTitle.font = UIFont.systemFont(ofSize: h * 0.065, weight: .heavy)
        warningBody.font = UIFont.systemFont(ofSize: h * 0.034, weight: .bold)
        let innerW = boxW - h * 0.08
        let titleH = warningTitle.sizeThatFits(CGSize(width: innerW, height: .greatestFiniteMagnitude)).height
        let bodyH = warningBody.sizeThatFits(CGSize(width: innerW, height: .greatestFiniteMagnitude)).height
        let gap = h * 0.025, vpad = h * 0.04
        let boxH = vpad + titleH + gap + bodyH + vpad
        warningBox.frame = CGRect(x: (w - boxW) / 2, y: (h - boxH) / 2, width: boxW, height: boxH)
        warningBox.layer.cornerRadius = h * 0.02
        warningBox.layer.borderWidth = max(2, h * 0.006)
        warningTitle.frame = CGRect(x: h * 0.04, y: vpad, width: innerW, height: titleH)
        warningBody.frame = CGRect(x: h * 0.04, y: warningTitle.frame.maxY + gap, width: innerW, height: bodyH)
    }

    @objc private func refresh() {
        let m = RecordingMonitor.shared
        let showRec = showsRecBadge && m.isRecording
        if recBadge.isHidden == showRec {
            recBadge.isHidden = !showRec
            recDot.layer.removeAllAnimations()
            if showRec {
                let blink = CABasicAnimation(keyPath: "opacity")
                blink.fromValue = 1
                blink.toValue = 0.15
                blink.duration = 0.6
                blink.autoreverses = true
                blink.repeatCount = .infinity
                recDot.layer.add(blink, forKey: "blink")
            }
        }
        warningBox.isHidden = !m.showsStoppedWarning
        setNeedsLayout()
    }

    @objc private func warningTapped() {
        RecordingMonitor.shared.dismissWarning()
    }

    /// 警告の札の上だけタッチを受け取り、それ以外は下の画面へ素通しする
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard dismissible, !warningBox.isHidden, warningBox.frame.contains(point) else { return nil }
        return warningBox
    }
}
