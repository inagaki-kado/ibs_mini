import MultipeerConnectivity
import UIKit

// MARK: - 空中接触の監視：設定

/// 「設定」アプリ → BeyHUD の「空中接触の監視」（Settings.bundle）。
enum AirSettings {
    /// この iPhone を監視カメラ（横からの撮影・検知役）として使うか
    static var isMonitor: Bool { UserDefaults.standard.bool(forKey: "airMonitorMode") }
    /// メイン機（score.html）として、監視カメラの警告を受け取るか
    static var receivesAlerts: Bool { UserDefaults.standard.bool(forKey: "airReceive") }
    /// 監視カメラとメイン機を組み合わせる番号。両方で同じにする（スタジアムが複数あっても取り違えない）
    static var pairCode: String {
        let s = (UserDefaults.standard.string(forKey: "airPairCode") ?? "").trimmingCharacters(in: .whitespaces)
        return s.isEmpty ? "1" : s
    }
}

// MARK: - 無線のつなぎ（MultipeerConnectivity）

/// 監視カメラとメイン機を、ネットや会場 Wi-Fi なしで直接つなぐ（Bluetooth / 端末どうしの Wi-Fi）。
/// PeerJS とは別系統。監視カメラが広告し、メイン機が同じペア番号のものを見つけて招待する。
///
/// やり取りする内容（JSON）:
///  - 監視→メイン `{"t":"hb"}`   … 2秒ごとの生存確認
///  - 監視→メイン `{"t":"air","n":回数}` … 空中接触の疑い
///  - 監視→メイン `{"t":"test"}` … つながっているかのテスト
///  - 監視→メイン `{"t":"launch"}` … シュートが始まった（前回の「疑い」の印を消す）
final class AirLink: NSObject, MCSessionDelegate, MCNearbyServiceAdvertiserDelegate, MCNearbyServiceBrowserDelegate {
    enum Role { case monitor, main }

    static let serviceType = "beyhud-air" // Info.plist の NSBonjourServices と合わせる

    let role: Role
    let pairCode: String
    private let peerID: MCPeerID
    private let session: MCSession
    private var advertiser: MCNearbyServiceAdvertiser?
    private var browser: MCNearbyServiceBrowser?
    private var heartbeatTimer: Timer?

    /// つながっている相手の名前（メインスレッドで呼ばれる）
    var onPeersChanged: (([String]) -> Void)?
    /// 相手から届いた内容（メインスレッドで呼ばれる）
    var onMessage: (([String: Any]) -> Void)?

    private(set) var connectedNames: [String] = []

    init(role: Role) {
        self.role = role
        self.pairCode = AirSettings.pairCode
        let name = (role == .monitor ? "監視" : "メイン") + "-" + AirSettings.pairCode + "-" + String(Int.random(in: 1000...9999))
        peerID = MCPeerID(displayName: name)
        session = MCSession(peer: peerID, securityIdentity: nil, encryptionPreference: .required)
        super.init()
        session.delegate = self
    }

    func start() {
        switch role {
        case .monitor:
            let adv = MCNearbyServiceAdvertiser(peer: peerID, discoveryInfo: ["pair": pairCode], serviceType: Self.serviceType)
            adv.delegate = self
            adv.startAdvertisingPeer()
            advertiser = adv
            heartbeatTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
                self?.send(["t": "hb"])
            }
        case .main:
            startBrowsing()
        }
        Diagnostics.shared.log("空中接触の監視：無線のつなぎを開始しました（\(role == .monitor ? "監視カメラ" : "メイン機")・ペア番号 \(pairCode)）")
    }

    private func startBrowsing() {
        browser?.stopBrowsingForPeers()
        let b = MCNearbyServiceBrowser(peer: peerID, serviceType: Self.serviceType)
        b.delegate = self
        b.startBrowsingForPeers()
        browser = b
    }

    /// つながっている相手全員に送る。届かなくても何もしない（生存確認で気づける）
    func send(_ message: [String: Any]) {
        guard !session.connectedPeers.isEmpty,
              let data = try? JSONSerialization.data(withJSONObject: message) else { return }
        try? session.send(data, toPeers: session.connectedPeers, with: .reliable)
    }

    // MARK: 監視カメラ側：招待を受ける

    func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer peerID: MCPeerID,
                    withContext context: Data?, invitationHandler: @escaping (Bool, MCSession?) -> Void) {
        let code = context.flatMap { String(data: $0, encoding: .utf8) }
        invitationHandler(code == pairCode, code == pairCode ? session : nil)
    }

    func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didNotStartAdvertisingPeer error: Error) {
        Diagnostics.shared.log("⚠️ 空中接触の監視：広告を始められません: \(error.localizedDescription)")
    }

    // MARK: メイン機側：同じペア番号の監視カメラを招待する

    func browser(_ browser: MCNearbyServiceBrowser, foundPeer peerID: MCPeerID, withDiscoveryInfo info: [String: String]?) {
        guard info?["pair"] == pairCode, !session.connectedPeers.contains(peerID) else { return }
        browser.invitePeer(peerID, to: session, withContext: pairCode.data(using: .utf8), timeout: 10)
    }

    func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID) {}

    func browser(_ browser: MCNearbyServiceBrowser, didNotStartBrowsingForPeers error: Error) {
        Diagnostics.shared.log("⚠️ 空中接触の監視：監視カメラを探せません: \(error.localizedDescription)")
    }

    // MARK: セッション

    func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState) {
        let names = session.connectedPeers.map(\.displayName)
        DispatchQueue.main.async {
            self.connectedNames = names
            switch state {
            case .connected:
                Diagnostics.shared.log("空中接触の監視：\(peerID.displayName) とつながりました")
            case .notConnected:
                Diagnostics.shared.log("空中接触の監視：\(peerID.displayName) との接続が切れました")
                // 一度見つけた相手は再通知されないことがあるので、探し直す
                if self.role == .main {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1) { self.startBrowsing() }
                }
            default: break
            }
            self.onPeersChanged?(names)
        }
    }

    func session(_ session: MCSession, didReceive data: Data, fromPeer peerID: MCPeerID) {
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
        DispatchQueue.main.async { self.onMessage?(obj) }
    }

    func session(_ session: MCSession, didReceive stream: InputStream, withName streamName: String, fromPeer peerID: MCPeerID) {}
    func session(_ session: MCSession, didStartReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, with progress: Progress) {}
    func session(_ session: MCSession, didFinishReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, at localURL: URL?, withError error: Error?) {}
}

// MARK: - メイン機：警告の受け取り

/// メイン機（score.html を出している iPhone）で、監視カメラからの警告を受け取る。
/// 「設定」で「監視カメラの警告を受け取る」がオンのときだけ動く（オフなら無線を使わない）。
final class AirAlertCenter {
    static let shared = AirAlertCenter()
    static let changed = Notification.Name("BeyAirAlertChanged")

    enum Alert: Equatable {
        case none
        case suspect(Date)
        case test
        case lost
    }

    private(set) var alert: Alert = .none
    private var link: AirLink?
    private var everConnected = false
    private var lastHeartbeat = Date.distantPast
    private var watchTimer: Timer?
    private var hideWork: DispatchWorkItem?

    private init() {}

    func startIfEnabled() {
        #if DEBUG
        // シミュレータ確認用: 起動引数 -AirDebugAlert suspect / test で、5秒後にその表示を出す（本番ビルドには入らない）
        if let debug = UserDefaults.standard.string(forKey: "AirDebugAlert") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
                self.set(debug == "test" ? .test : debug == "lost" ? .lost : .suspect(Date()), autoHide: 120)
            }
        }
        #endif
        guard link == nil, AirSettings.receivesAlerts, !AirSettings.isMonitor else { return }
        let link = AirLink(role: .main)
        link.onMessage = { [weak self] msg in self?.handle(msg) }
        link.onPeersChanged = { [weak self] names in
            guard let self else { return }
            if !names.isEmpty {
                self.everConnected = true
                self.lastHeartbeat = Date()
                if self.alert == .lost { self.set(.none) }
            }
        }
        link.start()
        self.link = link
        // 生存確認が6秒届かなければ「切れた」と知らせる（一度つながった後だけ）
        watchTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            guard let self, self.everConnected, self.alert == .none else { return }
            if Date().timeIntervalSince(self.lastHeartbeat) > 6 {
                Diagnostics.shared.log("⚠️ 空中接触の監視：監視カメラからの生存確認が途絶えました")
                self.set(.lost)
            }
        }
    }

    private func handle(_ msg: [String: Any]) {
        lastHeartbeat = Date()
        switch msg["t"] as? String {
        case "air":
            Diagnostics.shared.log("⚠️ 空中接触の疑いを受け取りました")
            // 次のシュートが始まるまで出しておく（届かなかったときのため、最長60秒）
            set(.suspect(Date()), autoHide: 60)
        case "test":
            set(.test, autoHide: 3)
        case "launch":
            if case .suspect = alert { set(.none) }
        case "hb":
            if alert == .lost { set(.none) }
        default:
            break
        }
    }

    func dismiss() { set(.none) }

    private func set(_ a: Alert, autoHide: TimeInterval? = nil) {
        hideWork?.cancel(); hideWork = nil
        alert = a
        if let autoHide {
            let work = DispatchWorkItem { [weak self] in
                guard let self, self.alert == a else { return }
                self.set(.none)
            }
            hideWork = work
            DispatchQueue.main.asyncAfter(deadline: .now() + autoHide, execute: work)
        }
        NotificationCenter.default.post(name: Self.changed, object: nil)
    }
}

/// メイン機の iPhone 側だけに重ねる「監視カメラとの接続が切れました」の警告（HDMI＝観客向けの画面には出さない）。
/// 空中接触の疑いそのものは、知っている人だけが分かるよう、ラウンド表示の下の小さな点で知らせる。
/// 警告が出ていないときはタッチを素通しする。
final class AirAlertOverlayView: UIView {
    private let box = UIView()
    private let title = UILabel()
    private let body = UILabel()

    private static let bg = UIColor(red: 0x0a / 255, green: 0x0e / 255, blue: 0x17 / 255, alpha: 0.94)
    private static let red = UIColor(red: 1, green: 0, blue: 0x55 / 255, alpha: 1)          // cyber-red
    private static let text = UIColor(red: 0xe2 / 255, green: 0xe8 / 255, blue: 0xf0 / 255, alpha: 1)

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        box.backgroundColor = Self.bg
        box.isHidden = true
        title.textAlignment = .center
        title.numberOfLines = 0
        body.textAlignment = .center
        body.numberOfLines = 0
        body.textColor = Self.text
        box.addSubview(title)
        box.addSubview(body)
        addSubview(box)
        box.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapped)))
        NotificationCenter.default.addObserver(self, selector: #selector(refresh), name: AirAlertCenter.changed, object: nil)
        refresh()
    }

    required init?(coder: NSCoder) { fatalError() }

    deinit { NotificationCenter.default.removeObserver(self) }

    @objc private func refresh() {
        let color: UIColor
        switch AirAlertCenter.shared.alert {
        case .none:
            box.isHidden = true
            return
        case .suspect, .test:
            // 疑い・テストは大きく出さない（ラウンド表示の下の小さな点だけ。HUDViewController.applyAirDot）
            box.isHidden = true
            return
        case .lost:
            title.text = "監視カメラとの接続が切れました"
            body.text = "監視用 iPhone の画面と電源を確認してください\n（タップで閉じる）"
            color = Self.red
        }
        title.textColor = color
        box.layer.borderColor = color.cgColor
        box.isHidden = false
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let w = bounds.width, h = bounds.height
        guard w > 0, h > 0 else { return }
        let boxW = w * 0.6
        let inner = boxW - h * 0.08
        title.font = UIFont.systemFont(ofSize: h * 0.07, weight: .heavy)
        body.font = UIFont.systemFont(ofSize: h * 0.034, weight: .bold)
        let th = title.sizeThatFits(CGSize(width: inner, height: .greatestFiniteMagnitude)).height
        let bh = body.sizeThatFits(CGSize(width: inner, height: .greatestFiniteMagnitude)).height
        let vpad = h * 0.035, gap = h * 0.02
        let boxH = vpad + th + gap + bh + vpad
        // スコアや名前を隠しにくいよう、画面の上寄りに出す
        box.frame = CGRect(x: (w - boxW) / 2, y: h * 0.12, width: boxW, height: boxH)
        box.layer.cornerRadius = h * 0.02
        box.layer.borderWidth = max(2, h * 0.006)
        title.frame = CGRect(x: h * 0.04, y: vpad, width: inner, height: th)
        body.frame = CGRect(x: h * 0.04, y: title.frame.maxY + gap, width: inner, height: bh)
    }

    @objc private func tapped() { AirAlertCenter.shared.dismiss() }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard !box.isHidden, box.frame.contains(point) else { return nil }
        return box
    }
}
