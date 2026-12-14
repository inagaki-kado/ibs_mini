import AVFoundation
import UIKit

/// 監視カメラ画面（「設定」→ BeyHUD →「監視カメラとして使う」がオンのとき）。
///
/// スタジアムの横に置いた iPhone で 240fps 撮影し、空中接触の疑いを見つけたら、
/// 同じペア番号のメイン機（score.html を出している BeyHUD）へ無線で知らせる。
/// 映像はメイン機には送らない（警告だけ）。
final class MonitorViewController: UIViewController {
    private let camera = CameraController()
    private let previewView = CameraPreviewView()
    private let detector = AirContactDetector()
    private let link = AirLink(role: .monitor)
    private let zoneView = ZoneOverlayView()

    private let statusBox = UIView()
    private let linkLabel = UILabel()
    private let stateLabel = UILabel()
    private let countLabel = UILabel()
    private let testButton = UIButton(type: .system)
    private let resetButton = UIButton(type: .system)
    private let guideButton = UIButton(type: .system)
    private let guideView = SetupGuideView()
    private let banner = UILabel()
    private var bannerWork: DispatchWorkItem?

    private var lastGrid: [CGPoint] = []
    private var gridTimer: Timer?
    private var measuredFPS: Double = 0
    private var lastSnapshot: AirContactDetector.Snapshot?

    override var prefersStatusBarHidden: Bool { true }
    override var prefersHomeIndicatorAutoHidden: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }

    override func loadView() {
        view = UIView()
        view.backgroundColor = .black
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        Diagnostics.shared.log("監視カメラモードで起動しました（ペア番号 \(AirSettings.pairCode)）")

        camera.attach(previewLayer: previewView.previewLayer)
        view.addSubview(previewView)
        view.addSubview(zoneView)
        zoneView.onChange = { [weak self] in self?.updateGrid(force: true) }

        // 状態表示（左上）
        statusBox.backgroundColor = UIColor(red: 0x0a / 255, green: 0x0e / 255, blue: 0x17 / 255, alpha: 0.8)
        statusBox.layer.cornerRadius = 10
        for l in [linkLabel, stateLabel, countLabel] {
            l.textColor = UIColor(red: 0xe2 / 255, green: 0xe8 / 255, blue: 0xf0 / 255, alpha: 1)
            l.font = .systemFont(ofSize: 15, weight: .bold)
            l.numberOfLines = 1
            l.adjustsFontSizeToFitWidth = true
            statusBox.addSubview(l)
        }
        view.addSubview(statusBox)

        setupButton(testButton, title: "テスト送信", action: #selector(sendTest))
        setupButton(resetButton, title: "枠を初期位置に戻す", action: #selector(resetZone))
        setupButton(guideButton, title: "設置ガイド", action: #selector(toggleGuide))

        banner.text = "⚠️ 空中接触の疑い"
        banner.textAlignment = .center
        banner.font = .systemFont(ofSize: 40, weight: .heavy)
        banner.textColor = UIColor(red: 1, green: 0xaa / 255, blue: 0, alpha: 1)
        banner.backgroundColor = UIColor(red: 0x0a / 255, green: 0x0e / 255, blue: 0x17 / 255, alpha: 0.9)
        banner.layer.borderColor = banner.textColor.cgColor
        banner.layer.borderWidth = 3
        banner.layer.cornerRadius = 12
        banner.clipsToBounds = true
        banner.isHidden = true
        view.addSubview(banner)

        // 設置ガイド（起動時は開いた状態。「閉じる」で閉じ、「設置ガイド」で開き直す）
        guideView.onClose = { [weak self] in self?.guideView.isHidden = true }
        view.addSubview(guideView)
        UIDevice.current.isBatteryMonitoringEnabled = true
        NotificationCenter.default.addObserver(self, selector: #selector(refreshStatus),
                                               name: UIDevice.batteryStateDidChangeNotification, object: nil)

        detector.onSuspect = { [weak self] in self?.suspected() }
        detector.onLaunch = { [weak self] in self?.link.send(["t": "launch"]) }
        detector.onSnapshot = { [weak self] snap in
            self?.lastSnapshot = snap
            self?.zoneView.segments = snap.segments
            self?.refreshStatus()
        }
        camera.frameTap = { [detector] buffer in detector.process(buffer) }
        // 監視カメラはリプレイを使わない。録画は素材保存のときだけ（iPhone X の負荷・発熱を抑える）
        camera.recordsReplay = UserDefaults.standard.bool(forKey: MaterialArchive.defaultsKey)
        camera.onMeasuredFPS = { [weak self] fps in self?.measuredFPS = fps; self?.refreshStatus() }
        camera.start()
        camera.setFPS(240) // 空中にいるのは0.1秒前後。少しでも多くのコマで見るため常に 240fps

        link.onPeersChanged = { [weak self] _ in self?.refreshStatus() }
        link.start()

        // カメラの向きが決まると格子の位置も変わるので、定期的に計算し直す（変わったときだけ渡す）
        gridTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.updateGrid(force: false) }
        refreshStatus()
    }

    private func setupButton(_ b: UIButton, title: String, action: Selector) {
        var config = UIButton.Configuration.filled()
        config.title = title
        config.baseBackgroundColor = UIColor(red: 0x0e / 255, green: 0xa5 / 255, blue: 0xe9 / 255, alpha: 1) // cyber-blue
        config.baseForegroundColor = UIColor(red: 0x04 / 255, green: 0x26 / 255, blue: 0x3a / 255, alpha: 1) // cyber-on-blue
        config.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16)
        b.configuration = config
        b.titleLabel?.font = .systemFont(ofSize: 16, weight: .bold)
        b.addTarget(self, action: action, for: .touchUpInside)
        view.addSubview(b)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewView.frame = view.bounds
        zoneView.frame = view.bounds
        let safe = view.safeAreaInsets
        let left = max(safe.left, 12)
        statusBox.frame = CGRect(x: left, y: 12, width: 380, height: 96)
        for (i, l) in [linkLabel, stateLabel, countLabel].enumerated() {
            l.frame = CGRect(x: 12, y: 8 + CGFloat(i) * 28, width: 356, height: 26)
        }
        let right = view.bounds.width - max(safe.right, 12)
        testButton.sizeToFit(); resetButton.sizeToFit()
        let bh = max(48, testButton.bounds.height)
        testButton.frame = CGRect(x: right - testButton.bounds.width, y: 12, width: testButton.bounds.width, height: bh)
        // 枠のリセットは押し間違えないよう、テスト送信から離して置く
        resetButton.frame = CGRect(x: right - resetButton.bounds.width, y: view.bounds.height - bh - 12,
                                   width: resetButton.bounds.width, height: bh)
        banner.frame = CGRect(x: (view.bounds.width - 460) / 2, y: 14, width: 460, height: 70)
        guideButton.sizeToFit()
        guideButton.frame = CGRect(x: left, y: view.bounds.height - bh - 12, width: guideButton.bounds.width, height: bh)
        guideView.frame = view.bounds
        updateGrid(force: true)
    }

    // MARK: - 監視枠 → カメラ座標の格子

    private func updateGrid(force: Bool) {
        let r = zoneView.zoneRect
        guard r.width > 10, r.height > 10 else { return }
        let nu = AirContactDetector.nu, nv = AirContactDetector.nv
        let layer = previewView.previewLayer
        var pts: [CGPoint] = []
        pts.reserveCapacity(nu * nv)
        for j in 0..<nv {
            // 0段目が床側
            let y = r.maxY - (CGFloat(j) + 0.5) / CGFloat(nv) * r.height
            for i in 0..<nu {
                let x = r.minX + (CGFloat(i) + 0.5) / CGFloat(nu) * r.width
                pts.append(layer.captureDevicePointConverted(fromLayerPoint: CGPoint(x: x, y: y)))
            }
        }
        if force || pts.count != lastGrid.count || zip(pts, lastGrid).contains(where: { abs($0.x - $1.x) + abs($0.y - $1.y) > 0.002 }) {
            lastGrid = pts
            detector.setGrid(pts)
        }
    }

    // MARK: - 状態

    @objc private func refreshStatus() {
        let names = link.connectedNames
        linkLabel.text = names.isEmpty
            ? "📡 メイン機を探しています（ペア番号 \(AirSettings.pairCode)）"
            : "✅ メイン機とつながっています（\(names.count)台・ペア番号 \(AirSettings.pairCode)）"
        linkLabel.textColor = names.isEmpty ? UIColor(red: 1, green: 0, blue: 0x55 / 255, alpha: 1)
                                            : UIColor(red: 0x22 / 255, green: 0xc5 / 255, blue: 0x5e / 255, alpha: 1)
        let phase = lastSnapshot?.phase.rawValue ?? "準備中"
        stateLabel.text = "状態：\(phase)　\(Int(measuredFPS.rounded()))fps"
        countLabel.text = "シュート \(lastSnapshot?.launches ?? 0) 回 ／ 疑い \(lastSnapshot?.suspects ?? 0) 回"
        if !guideView.isHidden {
            let battery = UIDevice.current.batteryState
            guideView.update(SetupGuideView.Status(
                connected: !names.isEmpty,
                fps: measuredFPS,
                zoneAdjusted: zoneView.isAdjusted,
                launches: lastSnapshot?.launches ?? 0,
                charging: battery == .charging || battery == .full))
        }
    }

    private func suspected() {
        link.send(["t": "air", "n": lastSnapshot?.suspects ?? 0])
        banner.isHidden = false
        bannerWork?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.banner.isHidden = true }
        bannerWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 5, execute: work)
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }

    @objc private func sendTest() {
        link.send(["t": "test"])
        Diagnostics.shared.log("空中接触の監視：テスト送信（つながっている相手 \(link.connectedNames.count) 台）")
    }

    @objc private func resetZone() {
        zoneView.resetZone()
    }

    @objc private func toggleGuide() {
        guideView.isHidden.toggle()
        refreshStatus()
    }
}

// MARK: - 監視枠の表示と調整

/// 監視枠（上限の線・床の線・左右の端）を描き、指で線をドラッグして合わせる。
/// 位置は画面に対する割合で保存する（監視用 iPhone は据え付けて動かさない前提）。
final class ZoneOverlayView: UIView {
    private static let key = "airZone"
    private static let adjustedKey = "airZoneAdjusted"
    private static let defaultZone: [CGFloat] = [0.1, 0.9, 0.3, 0.75] // 左・右・上限・床（画面に対する割合）

    private var zone: [CGFloat]
    private var dragging: Int? // 0:左 1:右 2:上限 3:床
    var onChange: (() -> Void)?
    var segments: [AirContactDetector.Segment] = [] { didSet { setNeedsDisplay() } }

    override init(frame: CGRect) {
        let saved = UserDefaults.standard.array(forKey: Self.key) as? [Double]
        zone = (saved?.count == 4 ? saved!.map { CGFloat($0) } : Self.defaultZone)
        super.init(frame: frame)
        backgroundColor = .clear
        contentMode = .redraw
        addGestureRecognizer(UIPanGestureRecognizer(target: self, action: #selector(pan(_:))))
    }

    required init?(coder: NSCoder) { fatalError() }

    /// 指で枠を合わせたことがあるか（設置ガイドの確認項目）。「初期位置に戻す」で未調整に戻る
    var isAdjusted: Bool { UserDefaults.standard.bool(forKey: Self.adjustedKey) }

    var zoneRect: CGRect {
        let w = bounds.width, h = bounds.height
        return CGRect(x: zone[0] * w, y: zone[2] * h, width: (zone[1] - zone[0]) * w, height: (zone[3] - zone[2]) * h)
    }

    func resetZone() {
        zone = Self.defaultZone
        UserDefaults.standard.set(false, forKey: Self.adjustedKey)
        save()
    }

    private func save() {
        UserDefaults.standard.set(zone.map { Double($0) }, forKey: Self.key)
        setNeedsDisplay()
        onChange?()
    }

    @objc private func pan(_ g: UIPanGestureRecognizer) {
        let p = g.location(in: self)
        let w = bounds.width, h = bounds.height
        guard w > 0, h > 0 else { return }
        switch g.state {
        case .began:
            let r = zoneRect
            let d: [(Int, CGFloat)] = [(0, abs(p.x - r.minX)), (1, abs(p.x - r.maxX)), (2, abs(p.y - r.minY)), (3, abs(p.y - r.maxY))]
            if let best = d.min(by: { $0.1 < $1.1 }), best.1 < 44 { dragging = best.0 }
        case .changed:
            guard let k = dragging else { return }
            switch k {
            case 0: zone[0] = min(max(p.x / w, 0), zone[1] - 80 / w)
            case 1: zone[1] = max(min(p.x / w, 1), zone[0] + 80 / w)
            case 2: zone[2] = min(max(p.y / h, 0), zone[3] - 40 / h)
            default: zone[3] = max(min(p.y / h, 1), zone[2] + 40 / h)
            }
            setNeedsDisplay()
        default:
            if dragging != nil {
                dragging = nil
                UserDefaults.standard.set(true, forKey: Self.adjustedKey)
                save()
            }
        }
    }

    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        let r = zoneRect
        let cyan = UIColor(red: 0x0e / 255, green: 0xa5 / 255, blue: 0xe9 / 255, alpha: 1)
        let green = UIColor(red: 0x22 / 255, green: 0xc5 / 255, blue: 0x5e / 255, alpha: 1)
        let orange = UIColor(red: 1, green: 0xaa / 255, blue: 0, alpha: 1)

        // 動いている塊（床に着いていれば緑、浮いていればオレンジ）
        let nu = CGFloat(AirContactDetector.nu), nv = CGFloat(AirContactDetector.nv)
        for s in segments {
            let x0 = r.minX + CGFloat(s.u0) / nu * r.width
            let x1 = r.minX + CGFloat(s.u1 + 1) / nu * r.width
            let yLow = r.maxY - CGFloat(s.minJ) / nv * r.height
            (s.airborne ? orange : green).withAlphaComponent(0.35).setFill()
            ctx.fill(CGRect(x: x0, y: r.minY, width: x1 - x0, height: yLow - r.minY))
        }

        ctx.setLineWidth(3)
        // 上限の線（ランチャーの少し下に合わせる）
        cyan.setStroke()
        ctx.strokeLineSegments(between: [CGPoint(x: r.minX, y: r.minY), CGPoint(x: r.maxX, y: r.minY)])
        // 床の線
        green.setStroke()
        ctx.strokeLineSegments(between: [CGPoint(x: r.minX, y: r.maxY), CGPoint(x: r.maxX, y: r.maxY)])
        // 左右の端
        UIColor.white.withAlphaComponent(0.8).setStroke()
        ctx.setLineDash(phase: 0, lengths: [8, 6])
        ctx.strokeLineSegments(between: [CGPoint(x: r.minX, y: r.minY), CGPoint(x: r.minX, y: r.maxY),
                                         CGPoint(x: r.maxX, y: r.minY), CGPoint(x: r.maxX, y: r.maxY)])
        ctx.setLineDash(phase: 0, lengths: [])

        let attrs: (UIColor) -> [NSAttributedString.Key: Any] = { c in
            [.font: UIFont.systemFont(ofSize: 14, weight: .bold), .foregroundColor: c,
             .backgroundColor: UIColor.black.withAlphaComponent(0.6)]
        }
        // 上限のラベルは右寄せ（左上の状態表示と重ならないように）
        let topLabel = "上限（ランチャーの少し下）" as NSString
        let topSize = topLabel.size(withAttributes: attrs(cyan))
        topLabel.draw(at: CGPoint(x: r.maxX - topSize.width - 6, y: r.minY + 4), withAttributes: attrs(cyan))
        ("床" as NSString).draw(at: CGPoint(x: r.minX + 6, y: r.maxY + 4), withAttributes: attrs(green))
    }
}
