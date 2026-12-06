import Foundation
import QuartzCore

/// 素材保存モード（自動判定の開発用）。HUD の乗らないカメラ映像と、点数ボタンを押した時刻を端末に残す。
///
/// - オン・オフは iPhone の「設定」→ BeyHUD →「素材を保存」（Settings.bundle、キー `materialSave`）。初期値オフ
/// - 映像: リプレイ用に約2秒ごとに書き出している区切り（ReplayRecorder）を、捨てる前にハードリンクで残す。
///   作り直さないので、撮影・リプレイの負荷は増えない
/// - 保存先: Documents/material/<起動日時>/
///     seg_00001.mp4 …   区切りの映像（向きはカメラ表示と同じ）
///     segments.csv      file, start, end（ホスト時刻の秒。events.csv と同じ時計）
///     events.csv        host, wall, ev, p, t, pts（決まり手ボタン・UNDO・新しい試合）
/// - 空き容量が 3GB を切ったら保存を止める（診断ログに記録）
/// - 取り出し: 「ファイル」→ このiPhone内 → BeyHUD → material、または Mac から devicectl でフォルダごと
final class MaterialArchive {
    static let shared = MaterialArchive()
    static let defaultsKey = "materialSave"
    static let minFreeBytes: Int64 = 3_000_000_000

    private let queue = DispatchQueue(label: "beyhud.material")
    private var enabled = false
    private var stoppedForSpace = false
    private var folder: URL?
    private var segmentCount = 0
    private var segmentsHandle: FileHandle?
    private var eventsHandle: FileHandle?
    private let wallFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
        return f
    }()

    private init() {
        refresh()
        NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: nil, queue: nil) { [weak self] _ in
            self?.refresh()
        }
    }

    /// 「設定」アプリでの切替を反映する（アプリに戻ったときに通知が届く）
    func refresh() {
        let on = UserDefaults.standard.bool(forKey: Self.defaultsKey)
        queue.async {
            guard on != self.enabled else { return }
            self.enabled = on
            if on {
                self.stoppedForSpace = false
                Diagnostics.shared.log("素材保存モード: オン")
            } else {
                self.closeSession()
                Diagnostics.shared.log("素材保存モード: オフ")
            }
        }
    }

    // MARK: - 映像（ReplayRecorder から、区切りが書き終わるたびに呼ばれる）

    /// start / end はカメラのフレーム時刻（ホスト時計の秒）
    func addSegment(url: URL, start: Double, end: Double) {
        queue.async {
            guard self.enabled, !self.stoppedForSpace, let dir = self.ensureSession() else { return }
            if Self.freeBytes() < Self.minFreeBytes {
                self.stoppedForSpace = true
                Diagnostics.shared.log("⚠️ 空き容量が 3GB を切ったため、素材の保存を止めました（\(self.segmentCount) 区切り保存済み）")
                return
            }
            self.segmentCount += 1
            let name = String(format: "seg_%05d.mp4", self.segmentCount)
            let dest = dir.appendingPathComponent(name)
            do {
                try FileManager.default.linkItem(at: url, to: dest)
            } catch {
                do { try FileManager.default.copyItem(at: url, to: dest) } catch {
                    self.segmentCount -= 1
                    return
                }
            }
            self.write(String(format: "%@,%.4f,%.4f\n", name, start, end), to: self.segmentsHandle)
        }
    }

    // MARK: - 操作の記録（score.html の matchEvent。メインスレッドから呼ばれる）

    func logEvent(_ body: [String: Any]) {
        let host = CACurrentMediaTime() // カメラのフレーム時刻と同じ時計
        let wall = Date()
        queue.async {
            guard self.enabled, !self.stoppedForSpace, self.ensureSession() != nil else { return }
            func field(_ key: String) -> String {
                guard let v = body[key] else { return "" }
                return "\(v)".replacingOccurrences(of: ",", with: " ")
            }
            let line = String(format: "%.4f,%@,%@,%@,%@,%@\n", host, self.wallFormatter.string(from: wall),
                              field("ev"), field("p"), field("t"), field("pts"))
            self.write(line, to: self.eventsHandle)
        }
    }

    // MARK: - 内部

    private func ensureSession() -> URL? {
        if let folder { return folder }
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyyMMdd_HHmmss"
        let dir = docs.appendingPathComponent("material", isDirectory: true)
            .appendingPathComponent(f.string(from: Date()), isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        } catch {
            return nil
        }
        segmentsHandle = Self.openCSV(dir.appendingPathComponent("segments.csv"), header: "file,start,end\n")
        eventsHandle = Self.openCSV(dir.appendingPathComponent("events.csv"), header: "host,wall,ev,p,t,pts\n")
        folder = dir
        segmentCount = 0
        Diagnostics.shared.log("素材の保存を始めました: material/\(dir.lastPathComponent)")
        return dir
    }

    private func closeSession() {
        try? segmentsHandle?.close()
        try? eventsHandle?.close()
        segmentsHandle = nil
        eventsHandle = nil
        if folder != nil {
            Diagnostics.shared.log("素材の保存を終えました（\(segmentCount) 区切り）")
        }
        folder = nil
    }

    private func write(_ s: String, to handle: FileHandle?) {
        guard let handle, let data = s.data(using: .utf8) else { return }
        try? handle.write(contentsOf: data)
    }

    private static func openCSV(_ url: URL, header: String) -> FileHandle? {
        FileManager.default.createFile(atPath: url.path, contents: header.data(using: .utf8))
        let h = try? FileHandle(forWritingTo: url)
        _ = try? h?.seekToEnd()
        return h
    }

    private static func freeBytes() -> Int64 {
        let home = URL(fileURLWithPath: NSHomeDirectory())
        let v = try? home.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
        return v?.volumeAvailableCapacityForImportantUsage ?? 0
    }
}
