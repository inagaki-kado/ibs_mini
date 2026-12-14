import UIKit

/// 監視カメラの設置ガイド。監視カメラ画面に重ね、置き方の図と、確認項目（自動で ✅ になるもの・目で見て確かめるもの）を出す。
/// 起動時に開いた状態で出し、「閉じる」で閉じる。「設置ガイド」ボタンでいつでも開き直せる。
final class SetupGuideView: UIView {
    struct Status {
        var connected = false
        var fps: Double = 0
        var zoneAdjusted = false
        var launches = 0
        var charging = false
    }

    var onClose: (() -> Void)?

    private let panel = UIView()
    private let titleLabel = UILabel()
    private let diagram = SetupDiagramView()
    private let listLabel = UILabel()
    private let closeButton = UIButton(type: .system)

    private static let bg = UIColor(red: 0x0a / 255, green: 0x0e / 255, blue: 0x17 / 255, alpha: 0.96)
    private static let text = UIColor(red: 0xe2 / 255, green: 0xe8 / 255, blue: 0xf0 / 255, alpha: 1)
    private static let green = UIColor(red: 0x22 / 255, green: 0xc5 / 255, blue: 0x5e / 255, alpha: 1)
    private static let orange = UIColor(red: 1, green: 0xaa / 255, blue: 0, alpha: 1)
    private static let blue = UIColor(red: 0x0e / 255, green: 0xa5 / 255, blue: 0xe9 / 255, alpha: 1)

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        panel.backgroundColor = Self.bg
        panel.layer.cornerRadius = 14
        panel.layer.borderColor = Self.blue.withAlphaComponent(0.6).cgColor
        panel.layer.borderWidth = 1.5
        addSubview(panel)

        titleLabel.text = "設置ガイド"
        titleLabel.font = .systemFont(ofSize: 20, weight: .heavy)
        titleLabel.textColor = Self.blue
        panel.addSubview(titleLabel)
        panel.addSubview(diagram)

        listLabel.numberOfLines = 0
        panel.addSubview(listLabel)

        var config = UIButton.Configuration.filled()
        config.title = "閉じる"
        config.baseBackgroundColor = Self.blue
        config.baseForegroundColor = UIColor(red: 0x04 / 255, green: 0x26 / 255, blue: 0x3a / 255, alpha: 1) // cyber-on-blue
        closeButton.configuration = config
        closeButton.addTarget(self, action: #selector(close), for: .touchUpInside)
        panel.addSubview(closeButton)
        update(Status())
    }

    required init?(coder: NSCoder) { fatalError() }

    @objc private func close() { onClose?() }

    /// 確認項目を、今の状態に合わせて描き直す
    func update(_ s: Status) {
        // ok: true=できている / false=まだ / nil=目で見て確かめる
        let items: [(Bool?, String)] = [
            (nil, "スタジアムの真横に置き、レンズを床と同じ高さに（三脚で固定）"),
            (nil, "ブレーダー2人が画面の左右に来る向きにする"),
            (nil, "床が水平に見え、スタジアム全体が画面に収まる"),
            (s.zoneAdjusted, "青い線をランチャーの少し下、緑の線を床に合わせる"),
            (s.fps >= 200, "240fps で撮れている（いま \(Int(s.fps.rounded()))fps）"),
            (s.connected, "メイン機とつながっている（テスト送信で BATTLE の下に青い点）"),
            (s.launches > 0, "試し打ちでシュートが数えられる（いま \(s.launches) 回）"),
            (s.charging, "充電ケーブルをつないでいる"),
        ]
        let out = NSMutableAttributedString()
        let para = NSMutableParagraphStyle()
        para.paragraphSpacing = 6
        para.headIndent = 26
        for (i, item) in items.enumerated() {
            let mark: String, color: UIColor
            switch item.0 {
            case .some(true): mark = "✅"; color = Self.green
            case .some(false): mark = "⬜️"; color = Self.orange
            case .none: mark = "👀"; color = Self.text
            }
            out.append(NSAttributedString(string: "\(mark) \(item.1)\(i < items.count - 1 ? "\n" : "")", attributes: [
                .font: UIFont.systemFont(ofSize: 14, weight: .bold),
                .foregroundColor: color,
                .paragraphStyle: para,
            ]))
        }
        out.append(NSAttributedString(string: "\n✅ 自動で確認済み　⬜️ まだ　👀 目で見て確かめる", attributes: [
            .font: UIFont.systemFont(ofSize: 12, weight: .regular),
            .foregroundColor: Self.text.withAlphaComponent(0.7),
        ]))
        listLabel.attributedText = out
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        // 下のボタン（設置ガイド・枠を初期位置に戻す）を隠さない範囲で、横いっぱいに出す。
        // 左上の状態表示は隠れるが、つながり・fps・シュート回数はガイドの確認項目に出ている
        let safeLeft = max(safeAreaInsets.left, 12), safeRight = max(safeAreaInsets.right, 12)
        let w = bounds.width - safeLeft - safeRight
        let h = min(bounds.height - 12 - 72, 360)
        panel.frame = CGRect(x: safeLeft, y: 12, width: w, height: h)
        titleLabel.frame = CGRect(x: 16, y: 12, width: w - 140, height: 28)
        closeButton.frame = CGRect(x: w - 16 - 96, y: 8, width: 96, height: 44)
        let diagramW: CGFloat = min(240, w * 0.3)
        diagram.frame = CGRect(x: 12, y: 60, width: diagramW, height: h - 72)
        listLabel.frame = CGRect(x: diagramW + 24, y: 58, width: w - diagramW - 36, height: h - 68)
    }

    /// パネルの外はタッチを素通しする（監視枠の調整を妨げない）
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let v = super.hitTest(point, with: event)
        return v === self ? nil : v
    }
}

/// 上から見た置き方の図（スタジアム・ブレーダー2人・監視カメラ）
final class SetupDiagramView: UIView {
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        contentMode = .redraw
    }

    required init?(coder: NSCoder) { fatalError() }

    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        let w = bounds.width, h = bounds.height
        let text = UIColor(red: 0xe2 / 255, green: 0xe8 / 255, blue: 0xf0 / 255, alpha: 1)
        let blue = UIColor(red: 0x0e / 255, green: 0xa5 / 255, blue: 0xe9 / 255, alpha: 1)
        let orange = UIColor(red: 1, green: 0xaa / 255, blue: 0, alpha: 1)
        let font = UIFont.systemFont(ofSize: 11, weight: .bold)

        func label(_ s: String, _ center: CGPoint, _ color: UIColor) {
            let str = s as NSString
            let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
            let size = str.size(withAttributes: attrs)
            str.draw(at: CGPoint(x: center.x - size.width / 2, y: center.y - size.height / 2), withAttributes: attrs)
        }

        ("上から見た図" as NSString).draw(at: CGPoint(x: 0, y: 0), withAttributes: [.font: font, .foregroundColor: text.withAlphaComponent(0.7)])

        // スタジアム
        let r = min(w * 0.24, h * 0.18)
        let c = CGPoint(x: w / 2, y: h * 0.38)
        ctx.setStrokeColor(text.cgColor)
        ctx.setLineWidth(2)
        ctx.strokeEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
        label("スタジアム", c, text)

        // ブレーダー（左右）
        ctx.setFillColor(orange.cgColor)
        let pr: CGFloat = 7
        let pl = CGPoint(x: c.x - r - 18, y: c.y), pRt = CGPoint(x: c.x + r + 18, y: c.y)
        ctx.fillEllipse(in: CGRect(x: pl.x - pr, y: pl.y - pr, width: 2 * pr, height: 2 * pr))
        ctx.fillEllipse(in: CGRect(x: pRt.x - pr, y: pRt.y - pr, width: 2 * pr, height: 2 * pr))
        label("ブレーダー", CGPoint(x: c.x, y: c.y - r - 14), orange)
        // 2人の点とラベルを細い線で結ぶ
        ctx.setStrokeColor(orange.withAlphaComponent(0.6).cgColor)
        ctx.setLineWidth(1)
        ctx.strokeLineSegments(between: [CGPoint(x: c.x - 30, y: c.y - r - 8), pl, CGPoint(x: c.x + 30, y: c.y - r - 8), pRt])

        // 監視カメラ（手前・スタジアムに向ける）
        let cam = CGPoint(x: c.x, y: c.y + r + 46)
        ctx.setFillColor(blue.cgColor)
        ctx.fill(CGRect(x: cam.x - 16, y: cam.y - 8, width: 32, height: 16))
        ctx.setStrokeColor(blue.cgColor)
        ctx.setLineWidth(2)
        ctx.setLineDash(phase: 0, lengths: [4, 3])
        ctx.strokeLineSegments(between: [CGPoint(x: cam.x, y: cam.y - 10), CGPoint(x: cam.x, y: c.y + r + 4)])
        ctx.setLineDash(phase: 0, lengths: [])
        label("監視 iPhone", CGPoint(x: cam.x, y: cam.y + 20), blue)
        label("床の高さから撮る", CGPoint(x: cam.x, y: cam.y + 36), blue)
    }
}
