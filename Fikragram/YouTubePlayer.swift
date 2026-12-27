import SwiftUI
import WebKit

struct YouTubePlayer: UIViewRepresentable {
    let videoID: String
    var onStarted: () -> Void
    var onFailure: (String) -> Void
    var onBlocked: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onStarted: onStarted, onFailure: onFailure, onBlocked: onBlocked) }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.userContentController.add(context.coordinator, name: "player")
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.isScrollEnabled = false
        webView.navigationDelegate = context.coordinator
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        guard FeedRules.validID(videoID), context.coordinator.loadedID != videoID else { return }
        context.coordinator.loadedID = videoID
        #if DEBUG
        print("CHECK player created \(videoID)")
        #endif
        let bundle = (Bundle.main.bundleIdentifier ?? "com.azmihaider.Fikragram").lowercased()
        let origin = "https://\(bundle)"
        let html = """
        <!doctype html><html><head><meta name="viewport" content="width=device-width, initial-scale=1">
        <meta name="referrer" content="strict-origin-when-cross-origin">
        <style>html,body{margin:0;width:100%;height:100%;background:#000}#player{width:100%;height:100%}</style>
        </head><body><div id="player"></div><script>
        var player;
        function onYouTubeIframeAPIReady(){player=new YT.Player('player',{
          videoId:'\(videoID)',width:'100%',height:'100%',
          playerVars:{playsinline:1,controls:1,autoplay:1,origin:'\(origin)'},
          events:{onReady:function(e){window.webkit.messageHandlers.player.postMessage('ready');e.target.playVideo()},
          onStateChange:function(e){window.webkit.messageHandlers.player.postMessage('state:'+e.data);if(e.data===1)window.webkit.messageHandlers.player.postMessage('started')},
          onError:function(e){window.webkit.messageHandlers.player.postMessage('error:'+e.data)}}
        });}
        </script><script src="https://www.youtube.com/iframe_api"></script></body></html>
        """
        // The base URL identifies a sideloaded app by its actual installed bundle ID.
        webView.loadHTMLString(html, baseURL: URL(string: origin))
    }

    static func dismantleUIView(_ uiView: WKWebView, coordinator: Coordinator) {
        uiView.stopLoading()
        uiView.loadHTMLString("", baseURL: nil)
        uiView.configuration.userContentController.removeScriptMessageHandler(forName: "player")
        uiView.navigationDelegate = nil
    }

    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        var loadedID: String?
        let onStarted: () -> Void
        let onFailure: (String) -> Void
        let onBlocked: () -> Void
        init(onStarted: @escaping () -> Void, onFailure: @escaping (String) -> Void, onBlocked: @escaping () -> Void) {
            self.onStarted = onStarted
            self.onFailure = onFailure
            self.onBlocked = onBlocked
        }
        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard let value = message.body as? String else { return }
            #if DEBUG
            print("CHECK player \(loadedID ?? "") \(value)")
            #endif
            // 100: removed. 101 and 150: the owner only allows it on YouTube.
            if ["error:100", "error:101", "error:150"].contains(value) { onBlocked(); return }
            if value == "started" { onStarted() }
            if value.hasPrefix("error:") { onFailure("This video can’t play here. Open it on YouTube or swipe to the next one.") }
        }
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            if (error as NSError).code != NSURLErrorCancelled { onFailure("The player couldn’t connect. Check your connection and try another video.") }
        }
    }
}
