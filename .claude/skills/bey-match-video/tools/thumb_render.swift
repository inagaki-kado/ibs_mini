import AppKit
import WebKit

// HTML を 1280x720 で描画して PNG に保存する（Web フォントの読み込み完了を待つ）
// usage: render <in.html> <out.png>
let args = CommandLine.arguments
let app = NSApplication.shared
app.setActivationPolicy(.prohibited)

final class Shot: NSObject, WKNavigationDelegate {
  let web = WKWebView(frame: NSRect(x: 0, y: 0, width: 1280, height: 720))
  let out: URL
  init(_ html: URL, _ out: URL) {
    self.out = out
    super.init()
    web.navigationDelegate = self
    web.loadFileURL(html, allowingReadAccessTo: URL(fileURLWithPath: "/"))
  }
  func webView(_ w: WKWebView, didFinish _: WKNavigation!) {
    w.callAsyncJavaScript("await document.fonts.ready; await new Promise(r => setTimeout(r, 800)); return [...document.fonts].filter(f => f.status === 'loaded').length", arguments: [:], in: nil, in: .page) { res in
      print("fonts loaded:", res)
      let cfg = WKSnapshotConfiguration()
      cfg.rect = CGRect(x: 0, y: 0, width: 1280, height: 720)
      cfg.snapshotWidth = 1280
      w.takeSnapshot(with: cfg) { img, e in
        guard let img, let tiff = img.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff) else { print("snapshot failed", e ?? ""); exit(1) }
        try! rep.representation(using: .png, properties: [:])!.write(to: self.out)
        print("saved", self.out.path, rep.pixelsWide, "x", rep.pixelsHigh)
        exit(0)
      }
    }
  }
}
let shot = Shot(URL(fileURLWithPath: args[1]), URL(fileURLWithPath: args[2]))
DispatchQueue.main.asyncAfter(deadline: .now() + 30) { print("timeout"); exit(1) }
app.run()
