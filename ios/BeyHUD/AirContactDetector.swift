import AVFoundation
import CoreGraphics
import QuartzCore

/// 横から撮った映像で「ベイ同士の空中接触の疑い」を見つける。
///
/// 前提: 監視用 iPhone をスタジアムの横に置き、床面とほぼ同じ高さから撮る。画面上で
/// 「床の線」と「上限の線（ランチャーの少し下）」、左右の端を合わせた枠（監視枠）を、高さ方向 nv 段 × 横 nu 列の
/// 格子に区切り、各マスの明るさが背景から変わったか（＝何かが動いているか）を毎コマ調べる。
///
/// 判定の流れ（シュート1回ごと）:
///  1. 枠の上の方が0.8秒静か → 「準備OK」（シュート待ち）
///  2. 床から浮いた動く塊が現れる → 「シュート中」
///  3. 浮いた塊を含む2つの塊が見えていたのに、それが1つの幅広い塊にくっついた → 「空中接触の疑い」
///  4. 2つとも床に着く／0.7秒たつ → 「バトル中」。枠の大部分が動く（手が入る＝ベイの回収）か、
///     枠全体が3秒静かになるまで次のシュートを待たない（バトル中に跳ねたベイを誤検知しないため）
///
/// 限界: 横からの1台では奥行きが分からない。奥と手前ですれ違っただけでも、画面上で重なれば「疑い」になる。
/// 「疑い」を知らせ、やり直すかは人が決める。
final class AirContactDetector {
    static let nu = 120 // 横の列数
    static let nv = 48  // 高さ方向の段数（0 段目が床側）

    // 調整値（素材を集めて詰める）
    private let diffThreshold: Float = 20     // 背景との明るさの差がこれを超えたマスを「動いている」とみなす
    private let floorRows = 3                 // 床から何段以内に塊の下端があれば「着地」とみなすか（約6%）
    private let upperFromRow = 17             // ここから上の段の動きで「シュート前の静けさ」を判断する（約35%）
    private let armQuietSeconds = 0.8
    private let launchMaxSeconds = 0.7
    private let mergeWidthRatio: Float = 1.3  // くっついた塊が、1個分の幅の何倍以上なら「2個が接触」とみなすか
    private let mergeMinSeconds = 1.0 / 120   // くっついた状態がこの時間以上続いたら（240fps で約2コマ）
    private let resetBusyFraction: Float = 0.15 // 枠のこの割合以上が動いたら「手が入った」とみなす

    enum Phase: String {
        case warmup = "準備中"
        case waiting = "待機中"
        case armed = "準備OK（シュート待ち）"
        case launch = "シュート中"
        case battle = "バトル中"
    }

    struct Segment {
        var u0: Int
        var u1: Int
        var minJ: Int
        var airborne: Bool
        var width: Int { u1 - u0 + 1 }
    }

    struct Snapshot {
        var phase: Phase
        var segments: [Segment]
        var launches: Int
        var suspects: Int
        var lastSuspect: Date?
    }

    /// 疑いを見つけた（メインスレッドで呼ばれる）
    var onSuspect: (() -> Void)?
    /// シュートが始まった（メインスレッドで呼ばれる。メイン機の前回の印を消すのに使う）
    var onLaunch: (() -> Void)?
    /// 画面表示用の状態（約15回/秒・メインスレッドで呼ばれる）
    var onSnapshot: ((Snapshot) -> Void)?

    // 格子の位置（カメラ座標 0〜1。メインスレッドから setGrid で渡し、映像のキューで取り込む）
    private let lock = NSLock()
    private var pendingGrid: [CGPoint]?

    // ここから下は映像のキュー上でのみ触る
    private var grid: [CGPoint] = []
    private var offsets: [Int] = []
    private var layoutKey = (w: 0, h: 0, bpr: 0)
    private var bg: [Float] = []
    private var cur: [Float] = []
    private var fg: [Bool] = []
    private var warmupFrames = 0

    private var phase: Phase = .warmup
    private var quietSince: Double?
    private var allQuietSince: Double?
    private var launchStart = 0.0
    private var singleWidth = 0
    private var lastPairWithAir = -1.0
    private var mergedSince: Double?
    private var bothLandedFrames = 0
    private var lastSeenAnything = 0.0
    private var firedThisLaunch = false
    private var maxSegsThisLaunch = 0

    private var launches = 0
    private var suspects = 0
    private var lastSuspect: Date?
    private var lastSnapshotTime = 0.0

    /// 監視枠の格子（nu×nv 個・段ごと、0段目が床側）をカメラ座標（0〜1）で渡す
    func setGrid(_ points: [CGPoint]) {
        lock.lock(); pendingGrid = points; lock.unlock()
    }

    // MARK: - 毎コマの処理（映像のキュー）

    func process(_ sampleBuffer: CMSampleBuffer) {
        lock.lock()
        if let g = pendingGrid { grid = g; pendingGrid = nil; layoutKey = (w: 0, h: 0, bpr: 0) }
        lock.unlock()
        guard grid.count == Self.nu * Self.nv,
              let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let t = CMSampleBufferGetPresentationTimeStamp(sampleBuffer).seconds

        CVPixelBufferLockBaseAddress(pixelBuffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pixelBuffer, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddressOfPlane(pixelBuffer, 0) else { return }
        let w = CVPixelBufferGetWidthOfPlane(pixelBuffer, 0)
        let h = CVPixelBufferGetHeightOfPlane(pixelBuffer, 0)
        let bpr = CVPixelBufferGetBytesPerRowOfPlane(pixelBuffer, 0)
        if layoutKey.w != w || layoutKey.h != h || layoutKey.bpr != bpr { rebuildOffsets(w: w, h: h, bpr: bpr) }

        // 各マスの明るさ（2×2 画素の平均。Y＝輝度の面だけを読む）
        let px = base.assumingMemoryBound(to: UInt8.self)
        let n = offsets.count
        var sum: Float = 0
        for k in 0..<n {
            let o = offsets[k]
            let v = (Float(px[o]) + Float(px[o + 2]) + Float(px[o + 2 * bpr]) + Float(px[o + 2 * bpr + 2])) * 0.25
            cur[k] = v
            sum += v
        }

        if warmupFrames < 30 {
            // 最初の数コマで背景を覚える
            if warmupFrames == 0 { bg = cur } else { for k in 0..<n { bg[k] += (cur[k] - bg[k]) * 0.2 } }
            warmupFrames += 1
            if warmupFrames == 30 { phase = .waiting }
            publish(t)
            return
        }

        // 照明のちらつき（会場の照明は 240fps だと明暗が揺れる）を、枠全体の明るさをそろえて打ち消す
        var bgSum: Float = 0
        for k in 0..<n { bgSum += bg[k] }
        let scale = sum > 1 ? min(max(bgSum / sum, 0.7), 1.4) : 1

        var fgCount = 0, upperFg = 0
        for k in 0..<n {
            let v = cur[k] * scale
            let isFg = abs(v - bg[k]) > diffThreshold
            fg[k] = isFg
            // 背景は少しずつ今の映像に寄せる（動いているマスはごくゆっくり）
            bg[k] += (v - bg[k]) * (isFg ? 0.003 : 0.05)
            if isFg {
                fgCount += 1
                if k / Self.nu >= upperFromRow { upperFg += 1 }
            }
        }

        let segs = segments()
        step(t: t, segs: segs, fgFraction: Float(fgCount) / Float(n), upperFg: upperFg)
        publish(t, segs)
    }

    private func rebuildOffsets(w: Int, h: Int, bpr: Int) {
        layoutKey = (w: w, h: h, bpr: bpr)
        offsets = grid.map { p in
            let x = min(max(Int(p.x * CGFloat(w)), 0), w - 3)
            let y = min(max(Int(p.y * CGFloat(h)), 0), h - 3)
            return y * bpr + x
        }
        let n = offsets.count
        cur = [Float](repeating: 0, count: n)
        fg = [Bool](repeating: false, count: n)
        bg = []
        warmupFrames = 0
        phase = .warmup
        quietSince = nil
        allQuietSince = nil
    }

    /// 動いているマスを列ごとにまとめ、横に続く塊（ベイ1個分など）に分ける
    private func segments() -> [Segment] {
        let nu = Self.nu, nv = Self.nv
        var active = [Bool](repeating: false, count: nu)
        var minJ = [Int](repeating: nv, count: nu)
        for i in 0..<nu {
            var count = 0
            for j in 0..<nv where fg[j * nu + i] {
                count += 1
                if j < minJ[i] { minJ[i] = j }
            }
            active[i] = count >= 2
        }
        var result: [Segment] = []
        var i = 0
        while i < nu {
            guard active[i] else { i += 1; continue }
            var end = i, low = minJ[i], k = i + 1
            // 1列だけの切れ目はつなぐ
            while k < nu, active[k] || (k + 1 < nu && active[k + 1]) {
                if active[k] { end = k; low = min(low, minJ[k]) }
                k += 1
            }
            if end - i + 1 >= 3 {
                result.append(Segment(u0: i, u1: end, minJ: low, airborne: low > floorRows))
            }
            i = end + 1
        }
        return result
    }

    // MARK: - シュート1回ごとの状態

    private func step(t: Double, segs: [Segment], fgFraction: Float, upperFg: Int) {
        if upperFg <= 3 { if quietSince == nil { quietSince = t } } else { quietSince = nil }
        if fgFraction < 0.002 { if allQuietSince == nil { allQuietSince = t } } else { allQuietSince = nil }
        if !segs.isEmpty { lastSeenAnything = t }

        switch phase {
        case .warmup:
            break
        case .waiting:
            if let q = quietSince, t - q >= armQuietSeconds { phase = .armed }
        case .armed:
            if quietSince == nil, segs.contains(where: { $0.airborne }) {
                phase = .launch
                launchStart = t
                singleWidth = 0
                lastPairWithAir = -1
                mergedSince = nil
                bothLandedFrames = 0
                firedThisLaunch = false
                maxSegsThisLaunch = 0
                launches += 1
                DispatchQueue.main.async { self.onLaunch?() }
            }
        case .launch:
            checkLaunch(t: t, segs: segs)
        case .battle:
            // ベイの回収で手が入ったか、枠全体が静かになったら、次のシュートを待つ
            if fgFraction >= resetBusyFraction || (allQuietSince.map { t - $0 >= 3 } ?? false) {
                phase = .waiting
                quietSince = nil
            }
        }
    }

    private func checkLaunch(t: Double, segs: [Segment]) {
        maxSegsThisLaunch = max(maxSegsThisLaunch, segs.count)
        let airCount = segs.filter(\.airborne).count

        if segs.count >= 2 {
            // 2つに分かれて見えている間に、1個分の幅を覚える
            singleWidth = max(singleWidth, segs.map(\.width).max() ?? 0)
            if airCount >= 1 { lastPairWithAir = t }
        }

        // 浮いた塊を含む2つの塊が、直前（50ms以内）まで分かれていたのに、1つの幅広い塊になった
        if !firedThisLaunch, segs.count == 1, singleWidth > 0, lastPairWithAir >= 0, t - lastPairWithAir < 0.05,
           Float(segs[0].width) >= Float(singleWidth) * mergeWidthRatio {
            if mergedSince == nil { mergedSince = t }
            if let m = mergedSince, t - m >= mergeMinSeconds - 1e-4 {
                firedThisLaunch = true
                suspects += 1
                lastSuspect = Date()
                Diagnostics.shared.log(String(format: "⚠️ 空中接触の疑い（シュート開始から %.0f ms）", (t - launchStart) * 1000))
                DispatchQueue.main.async { self.onSuspect?() }
            }
        } else if segs.count != 1 {
            mergedSince = nil
        }

        // 終わり: 2つとも着地した／時間切れ／何も見えなくなった
        if segs.count >= 2, airCount == 0 { bothLandedFrames += 1 } else { bothLandedFrames = 0 }
        if bothLandedFrames >= 3 || t - launchStart > launchMaxSeconds || t - lastSeenAnything > 0.2 {
            Diagnostics.shared.log(String(format: "空中接触の監視：シュート %d 回目 %@（%.0f ms・塊の最大数 %d）",
                                          launches, firedThisLaunch ? "疑いあり" : "問題なし",
                                          (t - launchStart) * 1000, maxSegsThisLaunch))
            phase = .battle
            allQuietSince = nil
        }
    }

    private func publish(_ t: Double, _ segs: [Segment] = []) {
        guard t - lastSnapshotTime >= 1.0 / 15 else { return }
        lastSnapshotTime = t
        let snap = Snapshot(phase: phase, segments: segs, launches: launches, suspects: suspects, lastSuspect: lastSuspect)
        DispatchQueue.main.async { self.onSnapshot?(snap) }
    }
}
