// 縦型ハイライト集ショート（1080x1920）を書き出す。
// usage: short <config.json>                       … 本番書き出し
//        short <config.json> --preview <dir> t1 t2 … … 編集後の t 秒の静止画
//
// config.json:
// {
//   "source": "/path/RPReplay.MP4", "output": "/path/short.mp4",
//   "title": "板橋ベイブレード会", "subtitle": "1周年記念大会 HIGHLIGHTS",
//   "fgScale": 0.62,                 // 元動画（縦持ち収録 2622x1206）を中央に置く倍率
//   "bgm": {"path": "...mp3", "volume": 0.75, "offset": 0},   // ハイライト集は音楽が主役
//   "sourceVolume": 0.55,            // 会場の声・実況
//   "clips": [ {"from": 618.8, "to": 626.8, "caption": "Aブロック1回戦", "sub": "ティス BURST FINISH"} ]
// }
import AVFoundation
import CoreImage
import AppKit

struct Config: Decodable {
  struct Clip: Decodable { let from: Double; let to: Double; let caption: String; let sub: String? }
  struct BGM: Decodable { let path: String; let volume: Float?; let offset: Double? }
  let source: String; let output: String
  let title: String; let subtitle: String
  let fgScale: Double?; let bgm: BGM?; let sourceVolume: Float?; let preset: String?
  let clips: [Clip]
}

let args = CommandLine.arguments
let configURL = URL(fileURLWithPath: args[1])
let baseDir = configURL.deletingLastPathComponent()
func resolve(_ p: String) -> URL { p.hasPrefix("/") ? URL(fileURLWithPath: p) : baseDir.appendingPathComponent(p).standardizedFileURL }
let cfg = try! JSONDecoder().decode(Config.self, from: Data(contentsOf: configURL))
let isPreview = args.count > 2 && args[2] == "--preview"
let previewDir = isPreview ? args[3] : ""
let previewTimes = isPreview ? args.dropFirst(4).compactMap { Double($0) } : []

let W = 1080.0, H = 1920.0
let ts: CMTimeScale = 60000
func ct(_ s: Double) -> CMTime { CMTime(seconds: s, preferredTimescale: ts) }
let full = CGRect(x: 0, y: 0, width: W, height: H)
let pink = NSColor(srgbRed: 1, green: 0, blue: 0.333, alpha: 1)
let gold = NSColor(srgbRed: 1, green: 0.784, blue: 0.239, alpha: 1)

func textImage(_ s: String, size: CGFloat, color: NSColor, weight: String = "HiraginoSans-W8") -> CIImage {
  let font = NSFont(name: weight, size: size) ?? NSFont.boldSystemFont(ofSize: size)
  let shadow = NSShadow(); shadow.shadowColor = NSColor(white: 0, alpha: 0.85); shadow.shadowBlurRadius = 10; shadow.shadowOffset = NSSize(width: 0, height: -3)
  let img = CIFilter(name: "CIAttributedTextImageGenerator", parameters: [
    "inputText": NSAttributedString(string: s, attributes: [.font: font, .foregroundColor: color, .shadow: shadow]),
    "inputScaleFactor": 1.0])!.outputImage!
  return img.transformed(by: CGAffineTransform(translationX: -img.extent.minX, y: -img.extent.minY))
}
func centered(_ img: CIImage, y: Double, maxW: Double = W - 80) -> CIImage {
  var i = img
  if i.extent.width > maxW { let k = maxW / i.extent.width; i = i.transformed(by: CGAffineTransform(scaleX: k, y: k)) }
  return i.transformed(by: CGAffineTransform(translationX: (W - i.extent.width) / 2, y: y))
}

let sem = DispatchSemaphore(value: 0)
Task {
  do {
    let asset = AVURLAsset(url: resolve(cfg.source))
    let vSrc = try await asset.loadTracks(withMediaType: .video).first!
    let aSrc = try await asset.loadTracks(withMediaType: .audio).first!
    let (rawSize, srcTransform) = try await vSrc.load(.naturalSize, .preferredTransform)
    let oriented = rawSize.applying(srcTransform)
    let natural = CGSize(width: abs(oriented.width), height: abs(oriented.height))

    let comp = AVMutableComposition()
    comp.naturalSize = natural
    let v = comp.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)!
    let a = comp.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)!
    v.preferredTransform = srcTransform
    var cursor = CMTime.zero
    var ranges: [(Double, Double, Int)] = []
    for (i, c) in cfg.clips.enumerated() {
      let r = CMTimeRange(start: ct(c.from), end: ct(c.to))
      try v.insertTimeRange(r, of: vSrc, at: cursor)
      try a.insertTimeRange(r, of: aSrc, at: cursor)
      ranges.append((cursor.seconds, (cursor + r.duration).seconds, i))
      cursor = cursor + r.duration
    }
    let endTime = cursor, total = endTime.seconds

    var bgmTrack: AVMutableCompositionTrack? = nil
    if let b = cfg.bgm {
      let ba = AVURLAsset(url: resolve(b.path))
      let bs = try await ba.loadTracks(withMediaType: .audio).first!
      let bd = try await ba.load(.duration)
      let t = comp.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)!
      var bc = CMTime.zero; var off = ct(b.offset ?? 0)
      while bc < endTime {
        let len = CMTimeMinimum(bd - off, endTime - bc)
        try t.insertTimeRange(CMTimeRange(start: off, duration: len), of: bs, at: bc)
        bc = bc + len; off = .zero
      }
      bgmTrack = t
    }
    print(String(format: "total %.2f", total))

    // 背景：同じ映像を全面に拡大してぼかし・暗く。前景：中央に元動画
    let fgS = cfg.fgScale ?? 0.62
    let bgS = H / natural.height
    let fgY = (H - natural.height * fgS) / 2 - 40
    let titleImg = centered(textImage(cfg.title, size: 64, color: .white), y: H - 230)
    let subImg = centered(textImage(cfg.subtitle, size: 76, color: gold), y: H - 340)
    let bar = CIImage(color: CIColor(red: 1, green: 0, blue: 0.333)).cropped(to: CGRect(x: 0, y: H - 372, width: W, height: 8))
    let caps: [CIImage] = cfg.clips.map { c in
      var img = centered(textImage(c.caption, size: 70, color: .white), y: 470)
      if let s = c.sub { img = centered(textImage(s, size: 92, color: pink, weight: "HiraginoSans-W9"), y: 330).composited(over: img) }
      return img
    }
    let vc = try await AVMutableVideoComposition.videoComposition(with: comp) { req in
      let src = req.sourceImage.transformed(by: CGAffineTransform(translationX: -req.sourceImage.extent.minX, y: -req.sourceImage.extent.minY))
      let bg = src.transformed(by: CGAffineTransform(scaleX: bgS, y: bgS).concatenating(CGAffineTransform(translationX: (W - natural.width * bgS) / 2, y: 0)))
        .clampedToExtent().applyingGaussianBlur(sigma: 60).cropped(to: full)
        .applyingFilter("CIColorControls", parameters: ["inputBrightness": -0.4, "inputSaturation": 0.8])
      let fg = src.transformed(by: CGAffineTransform(scaleX: fgS, y: fgS).concatenating(CGAffineTransform(translationX: (W - natural.width * fgS) / 2, y: fgY)))
      var out = fg.composited(over: bg).cropped(to: full)
      out = bar.composited(over: subImg.composited(over: titleImg.composited(over: out)))
      let t = req.compositionTime.seconds
      if let r = ranges.first(where: { t >= $0.0 && t < $0.1 }) {
        out = caps[r.2].composited(over: out)
        let since = t - r.0
        if since < 0.12 {   // カットの頭に白フラッシュ
          let k = 0.55 * (1 - since / 0.12)
          out = CIImage(color: CIColor(red: 1, green: 1, blue: 1, alpha: k)).cropped(to: full).composited(over: out)
        }
      }
      if t > total - 0.8 {
        let k = max(0, (total - t) / 0.8)
        out = out.applyingFilter("CIColorMatrix", parameters: ["inputRVector": CIVector(x: k, y: 0, z: 0, w: 0),
          "inputGVector": CIVector(x: 0, y: k, z: 0, w: 0), "inputBVector": CIVector(x: 0, y: 0, z: k, w: 0)])
      }
      req.finish(with: out.cropped(to: full), context: nil)
    }
    vc.renderSize = CGSize(width: W, height: H)
    vc.frameDuration = CMTime(value: 1001, timescale: ts)

    if isPreview {
      let g = AVAssetImageGenerator(asset: comp)
      g.videoComposition = vc
      g.requestedTimeToleranceBefore = .zero; g.requestedTimeToleranceAfter = .zero
      for t in previewTimes {
        let (cg, _) = try await g.image(at: ct(t))
        try NSBitmapImageRep(cgImage: cg).representation(using: .jpeg, properties: [.compressionFactor: 0.8])!
          .write(to: URL(fileURLWithPath: "\(previewDir)/s_\(String(format: "%07.2f", t)).jpg"))
      }
      print("preview done")
    } else {
      let mix = AVMutableAudioMix()
      let sv = cfg.sourceVolume ?? 0.55
      let p = AVMutableAudioMixInputParameters(track: a)
      let d = ct(0.04)
      for (s, e, _) in ranges {
        p.setVolumeRamp(fromStartVolume: 0, toEndVolume: sv, timeRange: CMTimeRange(start: ct(s), duration: d))
        p.setVolumeRamp(fromStartVolume: sv, toEndVolume: 0, timeRange: CMTimeRange(start: ct(e) - d, duration: d))
      }
      mix.inputParameters = [p]
      if let bgmTrack {
        let bv = cfg.bgm?.volume ?? 0.75
        let bp = AVMutableAudioMixInputParameters(track: bgmTrack)
        bp.setVolume(bv, at: .zero)
        bp.setVolumeRamp(fromStartVolume: bv, toEndVolume: 0, timeRange: CMTimeRange(start: endTime - ct(1.5), end: endTime))
        mix.inputParameters.append(bp)
      }
      let outURL = resolve(cfg.output)
      try? FileManager.default.removeItem(at: outURL)
      let ex = AVAssetExportSession(asset: comp, presetName: cfg.preset ?? AVAssetExportPresetHighestQuality)!
      ex.videoComposition = vc
      ex.audioMix = mix
      ex.outputURL = outURL
      ex.outputFileType = .mp4
      await ex.export()
      print("status", ex.status == .completed ? "ok" : "FAILED \(ex.error.map { "\($0)" } ?? "")")
    }
  } catch { print("ERROR", error) }
  sem.signal()
}
sem.wait()
