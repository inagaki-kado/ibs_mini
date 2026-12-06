// 3Dの連番画像・写真（1920x1080）を、iPhone の画面収録と同じ形（縦 1206x2622＋90°回転）の1本の動画にまとめる。
// promo は1本の映像トラックに素材を並べるので、回転と大きさをそろえておけば試合映像と同じように扱える。
// usage: extsrc <config.json>
// { "ref": "/path/RPReplay.MP4",  "output": "/path/ext.mov",
//   "segs": [ {"name": "arena", "frames": "/dir/of/jpgs", "fps": 60},
//             {"name": "venue", "image": "/path/photo.jpg", "dur": 5} ] }
// 出力の各素材の開始秒を表示する（promo の from に使う）。1920x1080 の絵は高さ 1206 に合わせて中央に置く（promo 側は "fill": true で全面に出す）
import AVFoundation
import CoreImage
import AppKit

struct Seg: Decodable { let name: String; let frames: String?; let fps: Double?; let image: String?; let dur: Double? }
struct Cfg: Decodable { let ref: String; let output: String; let segs: [Seg] }
let cfg = try! JSONDecoder().decode(Cfg.self, from: Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1])))
let ctx = CIContext()

let sem = DispatchSemaphore(value: 0)
Task {
  do {
    let ref = try await AVURLAsset(url: URL(fileURLWithPath: cfg.ref)).loadTracks(withMediaType: .video).first!
    let (raw, tf) = try await ref.load(.naturalSize, .preferredTransform)
    let o = raw.applying(tf); let LW = abs(o.width), LH = abs(o.height)        // 横の見た目の大きさ（2622x1206）
    let outURL = URL(fileURLWithPath: cfg.output)
    try? FileManager.default.removeItem(at: outURL)
    let w = try AVAssetWriter(outputURL: outURL, fileType: .mov)
    let inp = AVAssetWriterInput(mediaType: .video, outputSettings: [AVVideoCodecKey: AVVideoCodecType.hevc,
      AVVideoWidthKey: raw.width, AVVideoHeightKey: raw.height,
      AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 40_000_000]])
    inp.transform = tf; inp.expectsMediaDataInRealTime = false
    let ad = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: inp, sourcePixelBufferAttributes: [
      kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
      kCVPixelBufferWidthKey as String: raw.width, kCVPixelBufferHeightKey as String: raw.height])
    w.add(inp); w.startWriting(); w.startSession(atSourceTime: .zero)

    let k = LH / 1080.0
    let place = CGAffineTransform(scaleX: k, y: k).concatenating(CGAffineTransform(translationX: (LW - 1920 * k) / 2, y: 0))
    let black = CIImage(color: .black).cropped(to: CGRect(x: 0, y: 0, width: LW, height: LH))
    func put(_ img: CIImage, _ t: Double) async throws {
      var land = img.transformed(by: CGAffineTransform(translationX: -img.extent.minX, y: -img.extent.minY)).transformed(by: place).composited(over: black)
      land = land.cropped(to: black.extent)
      var r = land.transformed(by: tf)   // CI は y が上向きなので、回転を戻すのは逆行列ではなく tf そのもの（逆行列だと180°ずれる）
      r = r.transformed(by: CGAffineTransform(translationX: -r.extent.minX, y: -r.extent.minY))
      while !inp.isReadyForMoreMediaData { try await Task.sleep(nanoseconds: 2_000_000) }
      var pb: CVPixelBuffer?
      CVPixelBufferPoolCreatePixelBuffer(nil, ad.pixelBufferPool!, &pb)
      ctx.render(r, to: pb!, bounds: CGRect(x: 0, y: 0, width: raw.width, height: raw.height), colorSpace: CGColorSpace(name: CGColorSpace.sRGB))
      ad.append(pb!, withPresentationTime: CMTime(seconds: t, preferredTimescale: 60000))
    }
    var cur = 0.0
    for s in cfg.segs {
      let start = cur
      if let dir = s.frames {
        let fps = s.fps ?? 60
        let files = try FileManager.default.contentsOfDirectory(atPath: dir).filter { $0.hasSuffix(".jpg") || $0.hasSuffix(".png") }.sorted()
        for (i, f) in files.enumerated() {
          try await put(CIImage(contentsOf: URL(fileURLWithPath: dir + "/" + f))!, start + Double(i) / fps)
        }
        cur = start + Double(files.count) / fps
      } else if let p = s.image {
        let img = CIImage(contentsOf: URL(fileURLWithPath: p))!
        let n = Int((s.dur ?? 5) * 30)
        for i in 0..<n { try await put(img, start + Double(i) / 30) }
        cur = start + Double(n) / 30
      }
      print(String(format: "%@ %.4f %.4f", s.name, start, cur))
      cur += 0.5   // 素材の間に少し余白（境目のコマが混ざらないように）
    }
    inp.markAsFinished()
    await w.finishWriting()
    print("status", w.status == .completed ? "ok" : "FAILED \(String(describing: w.error))")
  } catch { print("ERROR", error) }
  sem.signal()
}
sem.wait()
