// 横長のイメージムービー（1920x1080）を書き出す。試合映像・テロップ・タイトルカードを曲の拍に合わせて並べる。
// usage: promo <config.json>                       … 本番書き出し
//        promo <config.json> --preview <dir> t1 t2 … … 編集後の t 秒の静止画
//
// config.json（promo_build.py が作る）
// {
//   "sources": {"t": "/path/RPReplay.MP4"}, "output": "/path/out.mp4", "zoom": 0.8515,
//   "fonts": ["/path/Orbitron-Black.ttf"],
//   "items": [   // 上から順に並ぶ。clip は (to-from)/rate 秒、card は dur 秒
//     {"kind": "clip", "src": "t", "from": 5064, "to": 5070.6, "rate": 1, "vol": 1.0,
//      "zoomEnd": 1.06, "flash": true, "dark": 0.0, "replay": false,
//      "telop": {"style": "lower", "kicker": "LIVE SCOREBOARD", "lines": ["スコアも[決まり手]も、", "その場で。"]}},
//     {"kind": "clip", "src": "x", "from": 0, "to": 3.4, "fill": true, "grade": false},   // extsrc で作った 3D・写真（音なし）
//     {"kind": "card", "dur": 1.7, "bg": {"src": "t", "at": 95}, "dark": 0.7,
//      "image": {"path": "/path/logo.png", "width": 1100, "y": 560},
//      "telop": {"style": "center", "lines": ["..."]}}
//   ],
//   "music": [ {"path": "/path/bgm.mp3", "at": 6.6, "from": 0, "to": 48.0, "vol": 0.8} ],
//   "ducks": [ {"from": 70, "to": 90, "vol": 0.0} ]      // music の音量を一時的に下げる区間（出力の時刻）
// }
import AVFoundation
import CoreImage
import AppKit
import CoreText

struct Telop: Decodable { let style: String; let kicker: String?; let lines: [String]; let size: Double? }
struct BG: Decodable { let src: String; let at: Double }
struct Img: Decodable { let path: String; let width: Double; let y: Double }
struct Item: Decodable {
  let kind: String
  let src: String?; let from: Double?; let to: Double?; let rate: Double?; let vol: Float?
  let zoomEnd: Double?; let panX: Double?; let flash: Bool?; let dark: Double?; let replay: Bool?
  let dur: Double?; let bg: BG?; let image: Img?
  let telop: Telop?
  let fill: Bool?; let grade: Bool?
  let zoomStart: Double?; let panY: Double?   // 手元の寄り：zoomStart 1.8 などで始め、panY（+で下側を映す）で位置を決める   // fill: extsrc で作った 3D・写真の素材を全面に出す / grade: false で色調整なし
}
struct Music: Decodable { let path: String; let at: Double; let from: Double; let to: Double; let vol: Float }
struct Duck: Decodable { let from: Double; let to: Double; let vol: Float }
struct Config: Decodable {
  let sources: [String: String]; let output: String; let zoom: Double?
  let fonts: [String]?; let items: [Item]; let music: [Music]; let ducks: [Duck]?
  let grain: Double?   // 0.03〜0.05：全体に薄い粒子を重ね、CGと写真と画面収録の質感をそろえる（つるつるの「AIっぽさ」を消す）
}

let args = CommandLine.arguments
let cfg = try! JSONDecoder().decode(Config.self, from: Data(contentsOf: URL(fileURLWithPath: args[1])))
let isPreview = args.count > 2 && args[2] == "--preview"
let previewDir = isPreview ? args[3] : ""
let previewTimes = isPreview ? args.dropFirst(4).compactMap { Double($0) } : []
for f in cfg.fonts ?? [] { CTFontManagerRegisterFontsForURL(URL(fileURLWithPath: f) as CFURL, .process, nil) }

let W = 1920.0, H = 1080.0
let full = CGRect(x: 0, y: 0, width: W, height: H)
let ts: CMTimeScale = 60000
func ct(_ s: Double) -> CMTime { CMTime(seconds: s, preferredTimescale: ts) }
let green = NSColor(srgbRed: 0, green: 1, blue: 0.533, alpha: 1)       // サイトの主役色 #00ff88
let black = CIImage(color: .black).cropped(to: full)

// [ ] で囲んだ語を緑で強調する。縁取り＋影で映像の上でも読めるようにする
func styled(_ s: String, size: CGFloat, font: String, color: NSColor = .white, hi: NSColor = green, kern: CGFloat = 0) -> NSAttributedString {
  let f = NSFont(name: font, size: size) ?? NSFont.boldSystemFont(ofSize: size)
  let sh = NSShadow(); sh.shadowColor = NSColor(white: 0, alpha: 0.9); sh.shadowBlurRadius = 18; sh.shadowOffset = NSSize(width: 0, height: -4)
  let out = NSMutableAttributedString()
  var on = false
  for part in s.split(separator: "[", omittingEmptySubsequences: false).enumerated().flatMap({ i, seg -> [(String, Bool)] in
    if i == 0 { return [(String(seg), false)] }
    let p = seg.split(separator: "]", maxSplits: 1, omittingEmptySubsequences: false)
    return [(String(p[0]), true)] + (p.count > 1 ? [(String(p[1]), false)] : [])
  }) {
    on = part.1
    out.append(NSAttributedString(string: part.0, attributes: [.font: f, .foregroundColor: on ? hi : color, .shadow: sh,
      .strokeColor: NSColor(white: 0, alpha: 0.85), .strokeWidth: -2.5, .kern: kern]))
  }
  return out
}
func render(_ a: NSAttributedString) -> CIImage {
  if a.length == 0 { return CIImage(color: .clear).cropped(to: CGRect(x: 0, y: 0, width: 1, height: 120)) }   // 空行は余白
  let img = CIFilter(name: "CIAttributedTextImageGenerator", parameters: ["inputText": a, "inputScaleFactor": 1.0])!.outputImage!
  return img.transformed(by: CGAffineTransform(translationX: -img.extent.minX, y: -img.extent.minY))
}
func fit(_ i: CIImage, maxW: Double) -> CIImage {
  i.extent.width > maxW ? i.transformed(by: CGAffineTransform(scaleX: maxW / i.extent.width, y: maxW / i.extent.width)) : i
}
func alpha(_ i: CIImage, _ a: Double) -> CIImage {
  a >= 0.999 ? i : i.applyingFilter("CIColorMatrix", parameters: ["inputAVector": CIVector(x: 0, y: 0, z: 0, w: CGFloat(max(0, a)))])
}

// テロップを1枚の画像にしておき、時刻に合わせて動かす
struct Overlay { let img: CIImage; let style: String }
func makeTelop(_ t: Telop) -> Overlay {
  var layer = CIImage.empty()
  if t.style == "center" {
    let lines = t.lines.map { fit(render(styled($0, size: CGFloat(t.size ?? 108), font: "HiraginoSans-W9", kern: 2)), maxW: W - 200) }
    let gap = 26.0
    let totalH = lines.reduce(0) { $0 + $1.extent.height } + gap * Double(max(0, lines.count - 1))
    var y = (H + totalH) / 2
    if let k = t.kicker {
      let ki = render(styled(k, size: lines.isEmpty ? 46 : 40, font: "Orbitron-Black", color: green, kern: 8))
      layer = ki.transformed(by: CGAffineTransform(translationX: (W - ki.extent.width) / 2, y: y + 30)).composited(over: layer)
    }
    for l in lines {
      y -= l.extent.height
      layer = l.transformed(by: CGAffineTransform(translationX: (W - l.extent.width) / 2, y: y)).composited(over: layer)
      y -= gap
    }
  } else {   // lower: 左下 / left: 左の縦中央。緑の縦線＋英字の見出し＋日本語。後ろに左から薄れる暗い帯
    let x0 = 110.0
    let size = CGFloat(t.size ?? (t.style == "left" ? 70 : 84))
    let lines = t.lines.reversed().map { fit(render(styled($0, size: size, font: "HiraginoSans-W9", kern: 1)), maxW: W - 300) }
    let ki = t.kicker.map { render(styled($0, size: 34, font: "Orbitron-Black", color: green, kern: 6)) }
    let blockH = lines.reduce(0) { $0 + $1.extent.height + 6 } + (ki.map { $0.extent.height + 8 } ?? 0)
    let base = t.style == "left" ? (H - blockH) / 2 : 130.0
    var y = base, maxW = 0.0
    for l in lines {
      layer = l.transformed(by: CGAffineTransform(translationX: x0 + 34, y: y)).composited(over: layer)
      y += l.extent.height + 6; maxW = max(maxW, l.extent.width)
    }
    if let ki {
      layer = ki.transformed(by: CGAffineTransform(translationX: x0 + 36, y: y + 8)).composited(over: layer)
      y += ki.extent.height + 8; maxW = max(maxW, ki.extent.width)
    }
    let bar = CIImage(color: CIColor(red: 0, green: 1, blue: 0.533)).cropped(to: CGRect(x: x0, y: base, width: 10, height: y - base))
    let plateRect = CGRect(x: 0, y: base - 36, width: x0 + 34 + maxW + 260, height: y - base + 72)
    let plate = CIFilter(name: "CILinearGradient", parameters: [
      "inputPoint0": CIVector(x: plateRect.maxX - 300, y: 0), "inputColor0": CIColor(red: 0, green: 0, blue: 0, alpha: 0.72),
      "inputPoint1": CIVector(x: plateRect.maxX, y: 0), "inputColor1": CIColor(red: 0, green: 0, blue: 0, alpha: 0)])!.outputImage!.cropped(to: plateRect)
    layer = layer.composited(over: bar).composited(over: plate)
  }
  return Overlay(img: layer, style: t.style)
}

let sem = DispatchSemaphore(value: 0)
Task {
  do {
    var vTracks: [String: AVAssetTrack] = [:], aTracks: [String: AVAssetTrack?] = [:]
    var transform = CGAffineTransform.identity
    var natural = CGSize.zero
    var assets: [AVURLAsset] = []   // トラックだけ持つと元の asset が解放されて挿入に失敗する
    for (k, p) in cfg.sources {
      let asset = AVURLAsset(url: URL(fileURLWithPath: p))
      assets.append(asset)
      let v = try await asset.loadTracks(withMediaType: .video).first!
      vTracks[k] = v
      aTracks[k] = try await asset.loadTracks(withMediaType: .audio).first   // 3D・写真の素材は音なし
      let (raw, tf) = try await v.load(.naturalSize, .preferredTransform)
      transform = tf
      let o = raw.applying(tf); natural = CGSize(width: abs(o.width), height: abs(o.height))
    }
    let comp = AVMutableComposition()
    comp.naturalSize = natural
    let v = comp.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)!
    let a = comp.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)!
    v.preferredTransform = transform

    // 並べる。card は背景の1コマを伸ばす（背景なしでも何か入れておき、描画で黒にする）
    var cursor = CMTime.zero
    var spans: [(Double, Double)] = []
    var audioVol: [(Double, Double, Float)] = []
    var replays: [(Double, Double)] = []
    let firstKey = cfg.sources.keys.sorted().first!
    for it in cfg.items {
      if it.kind == "clip" {
        let r = CMTimeRange(start: ct(it.from!), end: ct(it.to!))
        let rate = it.rate ?? 1
        let len = ct(r.duration.seconds / rate)
        try v.insertTimeRange(r, of: vTracks[it.src!]!, at: cursor)
        let at_ = aTracks[it.src!] ?? nil
        if let at_ { try a.insertTimeRange(r, of: at_, at: cursor) } else { a.insertEmptyTimeRange(CMTimeRange(start: cursor, duration: r.duration)) }
        if rate != 1 {
          v.scaleTimeRange(CMTimeRange(start: cursor, duration: r.duration), toDuration: len)
          if at_ != nil { a.scaleTimeRange(CMTimeRange(start: cursor, duration: r.duration), toDuration: len) }
          else { a.removeTimeRange(CMTimeRange(start: cursor, duration: r.duration)); a.insertEmptyTimeRange(CMTimeRange(start: cursor, duration: len)) }
        }
        spans.append((cursor.seconds, (cursor + len).seconds))
        audioVol.append((cursor.seconds, (cursor + len).seconds, it.vol ?? 0.5))
        if it.replay == true { replays.append((cursor.seconds, (cursor + len).seconds)) }
        cursor = cursor + len
      } else {
        let len = ct(it.dur!)
        let key = it.bg?.src ?? firstKey, at = it.bg?.at ?? 10
        try v.insertTimeRange(CMTimeRange(start: ct(at), duration: ct(0.05)), of: vTracks[key]!, at: cursor)
        v.scaleTimeRange(CMTimeRange(start: cursor, duration: ct(0.05)), toDuration: len)
        spans.append((cursor.seconds, (cursor + len).seconds))
        cursor = cursor + len
      }
    }
    let endTime = cursor, total = endTime.seconds
    defer { _ = assets.count }

    // 曲を置く
    var musicTracks: [(AVMutableCompositionTrack, Music)] = []
    for m in cfg.music {
      let ma = AVURLAsset(url: URL(fileURLWithPath: m.path))
      assets.append(ma)
      let ms = try await ma.loadTracks(withMediaType: .audio).first!
      let t = comp.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)!
      let len = min(m.to - m.from, total - m.at)
      if len > 0 { try t.insertTimeRange(CMTimeRange(start: ct(m.from), duration: ct(len)), of: ms, at: ct(m.at)) }
      musicTracks.append((t, m))
    }
    print(String(format: "total %.2f", total))

    // 絵づくり
    let srcW = natural.width, srcH = natural.height
    let scale = cfg.zoom.map { W / (srcW * $0) } ?? (W / srcW)
    let overlays: [Overlay?] = cfg.items.map { $0.telop.map(makeTelop) }
    let images: [CIImage?] = cfg.items.map { it in
      guard let im = it.image, let src = CIImage(contentsOf: URL(fileURLWithPath: im.path)) else { return nil }
      let k = im.width / src.extent.width
      return src.transformed(by: CGAffineTransform(scaleX: k, y: k))
        .transformed(by: CGAffineTransform(translationX: (W - src.extent.width * k) / 2, y: im.y - src.extent.height * k / 2))
    }
    let grainBase = CIFilter(name: "CIRandomGenerator")!.outputImage!
      .applyingFilter("CIColorMatrix", parameters: ["inputRVector": CIVector(x: 0, y: 1, z: 0, w: 0), "inputGVector": CIVector(x: 0, y: 1, z: 0, w: 0),
        "inputBVector": CIVector(x: 0, y: 1, z: 0, w: 0), "inputAVector": CIVector(x: 0, y: 0, z: 0, w: 0), "inputBiasVector": CIVector(x: 0, y: 0, z: 0, w: 0)])
      .applyingFilter("CIColorMatrix", parameters: ["inputRVector": CIVector(x: CGFloat(2 * (cfg.grain ?? 0)), y: 0, z: 0, w: 0),
        "inputGVector": CIVector(x: 0, y: CGFloat(2 * (cfg.grain ?? 0)), z: 0, w: 0), "inputBVector": CIVector(x: 0, y: 0, z: CGFloat(2 * (cfg.grain ?? 0)), w: 0),
        "inputBiasVector": CIVector(x: -CGFloat(cfg.grain ?? 0), y: -CGFloat(cfg.grain ?? 0), z: -CGFloat(cfg.grain ?? 0), w: 0)])   // 平均0の粒子（黒を持ち上げない）
    let replayTag = render(styled("◀◀ REPLAY", size: 44, font: "Orbitron-Black", color: green, kern: 6))
    let replayImg = replayTag.transformed(by: CGAffineTransform(translationX: W - replayTag.extent.width - 90, y: H - 120))

    let vc = try await AVMutableVideoComposition.videoComposition(with: comp) { req in
      let t = req.compositionTime.seconds
      let idx = spans.firstIndex(where: { t >= $0.0 - 0.0005 && t < $0.1 }) ?? (spans.count - 1)
      let it = cfg.items[idx]
      let (s0, s1) = spans[idx]
      let p = max(0, min(1, (t - s0) / max(0.001, s1 - s0)))
      let since = t - s0, until = s1 - t
      var out: CIImage
      if it.kind == "card" && it.bg == nil {
        out = black
      } else {
        let z0 = it.zoomStart ?? 1.0
        let z = z0 + ((it.zoomEnd ?? z0) - z0) * p
        let k = (it.fill == true ? H / srcH : scale) * z
        let src = req.sourceImage.transformed(by: CGAffineTransform(translationX: -req.sourceImage.extent.minX, y: -req.sourceImage.extent.minY))
        out = src.transformed(by: CGAffineTransform(scaleX: k, y: k))
          .transformed(by: CGAffineTransform(translationX: (W - srcW * k) / 2 + (it.panX ?? 0), y: (H - srcH * k) / 2 + (it.panY ?? 0)))
          .composited(over: black).cropped(to: full)
        if it.kind == "card" { out = out.applyingGaussianBlur(sigma: 14).cropped(to: full) }
        if it.grade != false {
          out = out.applyingFilter("CIColorControls", parameters: ["inputContrast": 1.1, "inputSaturation": 1.15, "inputBrightness": -0.02])
            .applyingFilter("CIVignette", parameters: ["inputIntensity": 0.9, "inputRadius": 1.8]).cropped(to: full)
        }
        if let d = it.dark, d > 0 {
          out = CIImage(color: CIColor(red: 0, green: 0, blue: 0, alpha: CGFloat(d))).cropped(to: full).composited(over: out)
        }
      }
      if let im = images[idx] {
        let a = min(1, since / 0.25)
        let s = 1.04 - 0.04 * min(1, since / 0.4)
        let c = CGAffineTransform(translationX: -W / 2, y: -H / 2).concatenating(CGAffineTransform(scaleX: s, y: s)).concatenating(CGAffineTransform(translationX: W / 2, y: H / 2))
        out = alpha(im.transformed(by: c), a).composited(over: out)
      }
      if replays.contains(where: { t >= $0.0 && t < $0.1 }) { out = replayImg.composited(over: out) }
      if let ov = overlays[idx] {
        // 入り 0.3 秒で左から（中央は下から）すべり込み、最後の 0.2 秒で消える
        let e = 1 - pow(1 - min(1, since / 0.3), 3)
        let a = min(e, min(1, until / 0.2))
        let shift = ov.style == "center" ? CGAffineTransform(translationX: 0, y: -30 * (1 - e)) : CGAffineTransform(translationX: -60 * (1 - e), y: 0)
        out = alpha(ov.img.transformed(by: shift), a).composited(over: out)
      }
      if it.flash == true && since < 0.14 {
        out = CIImage(color: CIColor(red: 1, green: 1, blue: 1, alpha: CGFloat(0.7 * (1 - since / 0.14)))).cropped(to: full).composited(over: out)
      }
      if let g = cfg.grain, g > 0 {
        let f = Double(Int(t * 59.94))
        let off = CGAffineTransform(translationX: CGFloat((f * 733).truncatingRemainder(dividingBy: 2000)), y: CGFloat((f * 419).truncatingRemainder(dividingBy: 2000)))
        out = grainBase.transformed(by: off).cropped(to: full).applyingFilter("CIAdditionCompositing", parameters: ["inputBackgroundImage": out]).cropped(to: full)
      }
      if t > total - 0.6 {
        let k = max(0, (total - t) / 0.6)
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
          .write(to: URL(fileURLWithPath: "\(previewDir)/m_\(String(format: "%07.2f", t)).jpg"))
      }
      print("preview done")
    } else {
      let mix = AVMutableAudioMix()
      let p = AVMutableAudioMixInputParameters(track: a)
      let d = 0.04
      for (s, e, vol) in audioVol {
        p.setVolumeRamp(fromStartVolume: 0, toEndVolume: vol, timeRange: CMTimeRange(start: ct(s), duration: ct(d)))
        p.setVolumeRamp(fromStartVolume: vol, toEndVolume: 0, timeRange: CMTimeRange(start: ct(e - d), duration: ct(d)))
      }
      mix.inputParameters = [p]
      for (t, m) in musicTracks {
        let mp = AVMutableAudioMixInputParameters(track: t)
        let end = min(total, m.at + (m.to - m.from))
        mp.setVolumeRamp(fromStartVolume: 0, toEndVolume: m.vol, timeRange: CMTimeRange(start: ct(m.at), duration: ct(0.03)))
        for dk in cfg.ducks ?? [] where dk.from >= m.at && dk.to <= end {
          mp.setVolumeRamp(fromStartVolume: m.vol, toEndVolume: dk.vol, timeRange: CMTimeRange(start: ct(dk.from), duration: ct(0.3)))
          mp.setVolumeRamp(fromStartVolume: dk.vol, toEndVolume: m.vol, timeRange: CMTimeRange(start: ct(dk.to - 0.3), duration: ct(0.3)))
        }
        if end >= total - 0.01 {
          mp.setVolumeRamp(fromStartVolume: m.vol, toEndVolume: 0, timeRange: CMTimeRange(start: ct(total - 1.2), end: endTime))
        } else {
          mp.setVolumeRamp(fromStartVolume: m.vol, toEndVolume: 0, timeRange: CMTimeRange(start: ct(end - 0.05), duration: ct(0.05)))
        }
        mix.inputParameters.append(mp)
      }
      let outURL = URL(fileURLWithPath: cfg.output)
      try? FileManager.default.removeItem(at: outURL)
      let ex = AVAssetExportSession(asset: comp, presetName: AVAssetExportPreset1920x1080)!
      ex.videoComposition = vc
      ex.audioMix = mix
      ex.audioTimePitchAlgorithm = .spectral
      ex.outputURL = outURL
      ex.outputFileType = .mp4
      await ex.export()
      print("status", ex.status == .completed ? "ok" : "FAILED \(ex.error.map { "\($0)" } ?? "")")
    }
  } catch { print("ERROR", error) }
  sem.signal()
}
sem.wait()
