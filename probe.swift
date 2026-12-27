import AppKit
import WebKit
setvbuf(stdout, nil, _IOLBF, 0)
let phone = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_7 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Mobile/15E148 Safari/604.1"
final class H: NSObject, WKScriptMessageHandler { func userContentController(_ u: WKUserContentController, didReceive m: WKScriptMessage) { print("AB \(m.body)") } }
let app = NSApplication.shared; app.setActivationPolicy(.regular)
let win = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 800, height: 700), styleMask: [.titled], backing: .buffered, defer: false)
win.makeKeyAndOrderFront(nil)
let h = H()
let sizes = [(360, 640), (360, 340), (640, 360), (360, 420)]
func run(_ i: Int) {
  guard i < sizes.count else { exit(0) }
  let cfg = WKWebViewConfiguration(); cfg.mediaTypesRequiringUserActionForPlayback = []; cfg.websiteDataStore = .nonPersistent()
  cfg.userContentController.add(h, name: "player")
  cfg.userContentController.addUserScript(WKUserScript(source: """
  if(window!==top)setTimeout(function(){
    var p=document.querySelector('.html5-video-player');
    var c=document.querySelector('.new-controls,.player-controls-content');
    window.webkit.messageHandlers.player.postMessage('\(sizes[i]) shorts='+(p&&p.classList.contains('ytp-shorts-mode'))+' phoneControls='+!!c+' api='+(p?Object.keys(p).filter(function(k){return /control|hide|short/i.test(k)}).join(','):'')+' SCRIPTS '+performance.getEntriesByType('resource').map(function(e){return e.name}).filter(function(n){return /\\/js\\/|\\.js|\\/s\\/_/.test(n)}).join(' '));
  },7000)
  """, injectionTime: .atDocumentEnd, forMainFrameOnly: false))
  let w = WKWebView(frame: NSRect(x: 0, y: 0, width: sizes[i].0, height: sizes[i].1), configuration: cfg); w.customUserAgent = phone
  win.contentView!.subviews = [w]
  w.loadHTMLString("""
  <!doctype html><html><head><meta name="viewport" content="width=device-width, initial-scale=1"><meta name="referrer" content="strict-origin-when-cross-origin"><style>html,body{margin:0;height:100%}#player{width:100%;height:100%}</style></head><body><div id="player"></div><script>
  var player;function post(x){window.webkit.messageHandlers.player.postMessage(x)}
  function onYouTubeIframeAPIReady(){player=new YT.Player('player',{videoId:'S_K3dwEgJUk',width:'100%',height:'100%',playerVars:{playsinline:1,controls:0,rel:0,origin:'https://com.azmihaider.fikragram'},events:{onReady:function(){
    var k=[];for(var n in player)if(typeof player[n]==='function')k.push(n);post('PUBLIC '+k.join(','))}}})}
  </script><script src="https://www.youtube.com/iframe_api"></script></body></html>
  """, baseURL: URL(string: "https://com.azmihaider.fikragram"))
  DispatchQueue.main.asyncAfter(deadline: .now() + 14) { run(i + 1) }
}
DispatchQueue.main.async { run(0) }
app.run()
