import AppKit
import WebKit
setvbuf(stdout, nil, _IOLBF, 0)
struct Case { let name: String; let vars: String; let first: String; let steps: [(Double, String)] }
let S = "S_K3dwEgJUk", Y = "yeVzqXeKw1E", C = "M7lc1UVf-VE"
let base = "playsinline:1,controls:1,origin:'https://com.azmihaider.fikragram'"
var cases: [Case] = []
for v in [S, Y, C] {
  cases.append(Case(name: "old autoplay1+playVideo \(v)", vars: base + ",autoplay:1", first: v, steps: [(0, "player.playVideo()")]))
  cases.append(Case(name: "autoplay1 only \(v)", vars: base + ",autoplay:1", first: v, steps: []))
  cases.append(Case(name: "autoplay0 rel0 play@3 \(v)", vars: base + ",autoplay:0,rel:0", first: v, steps: [(3, "player.playVideo()")]))
  cases.append(Case(name: "autoplay0 play@0 \(v)", vars: base + ",autoplay:0", first: v, steps: [(0, "player.playVideo()")]))
  cases.append(Case(name: "cue other then play \(v)", vars: base + ",autoplay:0", first: C, steps: [(1, "player.cueVideoById('\(v)')"), (4, "player.playVideo()")]))
  cases.append(Case(name: "loadVideoById \(v)", vars: base + ",autoplay:0", first: C, steps: [(1, "player.loadVideoById('\(v)')")]))
}
final class H: NSObject, WKScriptMessageHandler {
  var t = Date(); var log: [String] = []; var ready: (() -> Void)?
  func userContentController(_ u: WKUserContentController, didReceive m: WKScriptMessage) {
    let s = m.body as! String; log.append(String(format: "%@@%.1f", s, Date().timeIntervalSince(t))); if s == "ready" { ready?() } }
}
let app = NSApplication.shared; app.setActivationPolicy(.regular)
let win = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 390, height: 640), styleMask: [.titled], backing: .buffered, defer: false)
win.makeKeyAndOrderFront(nil); app.activate(ignoringOtherApps: true)
func run(_ i: Int) {
  guard i < cases.count else { exit(0) }
  let c = cases[i], h = H(), cfg = WKWebViewConfiguration()
  cfg.mediaTypesRequiringUserActionForPlayback = []; cfg.userContentController.add(h, name: "player")
  cfg.websiteDataStore = .nonPersistent()
  let w = WKWebView(frame: win.contentView!.bounds, configuration: cfg); win.contentView!.subviews = [w]
  h.ready = { for (d, js) in c.steps { DispatchQueue.main.asyncAfter(deadline: .now() + d) { w.evaluateJavaScript(js + ";null") } } }
  w.loadHTMLString("""
  <!doctype html><html><head><meta name="viewport" content="width=device-width, initial-scale=1"><meta name="referrer" content="strict-origin-when-cross-origin"><style>html,body{margin:0;height:100%}#player{width:100%;height:100%}</style></head><body><div id="player"></div><script>
  var player;function post(x){window.webkit.messageHandlers.player.postMessage(x)}
  function onYouTubeIframeAPIReady(){player=new YT.Player('player',{videoId:'\(c.first)',width:'100%',height:'100%',playerVars:{\(c.vars)},events:{onReady:function(){post('ready')},onStateChange:function(e){post('s'+e.data)},onError:function(e){post('ERR'+e.data)}}})}
  </script><script src="https://www.youtube.com/iframe_api"></script></body></html>
  """, baseURL: URL(string: "https://com.azmihaider.fikragram"))
  DispatchQueue.main.asyncAfter(deadline: .now() + 14) {
    w.evaluateJavaScript("player&&player.getCurrentTime?player.getCurrentTime():-9") { r, _ in
      print("AB \(c.name) => \(h.log.prefix(12).joined(separator: " ")) time=\(r ?? "?")"); cfg.userContentController.removeAllScriptMessageHandlers(); run(i + 1) } }
}
DispatchQueue.main.async { run(0) }
app.run()
