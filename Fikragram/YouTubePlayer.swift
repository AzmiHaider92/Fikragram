import SwiftUI
import WebKit

/// Keeps up to three official YouTube players running and reuses them: the video on screen,
/// the next one and the previous one. A swipe then only has to press play.
/// Waiting players are cued, never played, so nothing plays or counts as a view off screen.
@MainActor final class PlayerPool: ObservableObject {
    /// Holds waiting players behind the feed. WebKit pauses pages that aren't in a window.
    let parking = UIView()
    var onBlocked: @MainActor (String) -> Void = { _ in }
    private var slots: [PlayerSlot] = []
    private var wanted: [String] = []
    private var neighborTask: Task<Void, Never>?

    /// `ids` is the current video first, then its neighbors.
    func prepare(_ ids: [String]) {
        guard ids != wanted, let current = ids.first else { return }
        wanted = ids
        _ = slot(for: current)
        neighborTask?.cancel()
        // The video on screen gets the connection first. Neighbors follow once it plays, or shortly after.
        neighborTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            guard !Task.isCancelled else { return }
            self?.prepareNeighbors()
        }
    }

    private func prepareNeighbors() {
        neighborTask?.cancel()
        for id in wanted.dropFirst() { _ = slot(for: id) }
    }

    private func slot(for id: String) -> PlayerSlot {
        if let existing = slots.first(where: { $0.videoID == id }) { return existing }
        let slot: PlayerSlot
        if slots.count < 3 {
            slot = PlayerSlot()
            slot.pool = self
            slots.append(slot)
            park(slot)
        } else {
            slot = slots.first { !wanted.contains($0.videoID) && $0.webView.superview === parking }
                ?? slots.first { !wanted.contains($0.videoID) } ?? slots[0]
            slot.clearCallbacks()
        }
        slot.cue(id)
        return slot
    }

    private func park(_ slot: PlayerSlot) {
        slot.webView.frame = parking.bounds
        slot.webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        parking.addSubview(slot.webView)
    }

    func attach(_ id: String, to container: UIView, onStarted: @escaping () -> Void, onFailure: @escaping (String) -> Void) {
        let slot = self.slot(for: id)
        #if DEBUG
        print("CHECK attach \(id) prepared=\(slot.isReady)")
        #endif
        for other in slots where other !== slot { other.pause() }
        slot.onStarted = onStarted
        slot.onFailure = onFailure
        slot.webView.frame = container.bounds
        slot.webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        container.addSubview(slot.webView)
        slot.play()
    }

    func release(_ container: UIView) {
        for slot in slots where slot.webView.superview === container {
            slot.pause()
            slot.clearCallbacks()
            park(slot)
        }
    }

    /// Refusals in a row. One means that video's owner blocks it; several mean YouTube is refusing everything.
    private var refusals = 0
    fileprivate func refused(_ slot: PlayerSlot) {
        guard slot.isWanted else { return }
        refusals += 1
        if refusals <= 3 { onBlocked(slot.videoID) }
        else { slot.onFailure?("YouTube isn’t letting videos play here right now. Open this one on YouTube, or try again later.") }
    }
    fileprivate func started(_ id: String) { refusals = 0; if id == wanted.first { prepareNeighbors() } }
}

@MainActor final class PlayerSlot: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
    let webView: WKWebView
    private(set) var videoID = ""
    private(set) var isReady = false
    private var wantsPlay = false
    var isWanted: Bool { wantsPlay }
    private var booted = false
    weak var pool: PlayerPool?
    var onStarted: (() -> Void)?
    var onFailure: ((String) -> Void)?
    #if DEBUG
    private var playAt = Date()
    #endif

    override init() {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        webView = WKWebView(frame: .zero, configuration: configuration)
        super.init()
        configuration.userContentController.add(self, name: "player")
        // See-through until YouTube draws, so the thumbnail underneath shows instead of a black flash.
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.backgroundColor = .clear
        webView.scrollView.isScrollEnabled = false
        webView.navigationDelegate = self
    }

    func cue(_ id: String) {
        guard FeedRules.validID(id), id != videoID else { return }
        videoID = id
        wantsPlay = false
        if isReady { run("cue('\(id)')") } else if !booted { boot() }
    }
    func play() {
        wantsPlay = true
        #if DEBUG
        playAt = Date()
        #endif
        if isReady { run("play('\(videoID)')") }
    }
    func pause() {
        wantsPlay = false
        if isReady { run("pause()") }
    }
    func clearCallbacks() { onStarted = nil; onFailure = nil }
    private func run(_ script: String) { webView.evaluateJavaScript(script + ";null") }

    private func boot() {
        booted = true
        isReady = false
        let bundle = (Bundle.main.bundleIdentifier ?? "com.azmihaider.Fikragram").lowercased()
        // The base URL identifies a sideloaded app by its actual installed bundle ID.
        let origin = "https://\(bundle)"
        let html = """
        <!doctype html><html><head><meta name="viewport" content="width=device-width, initial-scale=1">
        <meta name="referrer" content="strict-origin-when-cross-origin">
        <link rel="preconnect" href="https://www.youtube.com"><link rel="preconnect" href="https://i.ytimg.com">
        <style>html,body{margin:0;width:100%;height:100%;background:transparent}#player{width:100%;height:100%}</style>
        </head><body><div id="player"></div><script>
        var player, id='\(videoID)';
        function post(event){window.webkit.messageHandlers.player.postMessage(event+'|'+id)}
        function cue(next){id=next;player.cueVideoById(next)}
        function play(next){if(id!==next){id=next;player.loadVideoById(next)}else{player.playVideo()}}
        function pause(){player.pauseVideo()}
        function onYouTubeIframeAPIReady(){player=new YT.Player('player',{
          videoId:id,width:'100%',height:'100%',
          playerVars:{playsinline:1,controls:1,autoplay:0,rel:0,origin:'\(origin)'},
          events:{onReady:function(){post('ready')},
          onStateChange:function(e){
            if(e.data===1)post('started');
            if(e.data===0){player.seekTo(0);player.playVideo()}},
          onError:function(e){post('error:'+e.data)}}
        });}
        </script><script src="https://www.youtube.com/iframe_api"></script></body></html>
        """
        webView.loadHTMLString(html, baseURL: URL(string: origin))
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let parts = (message.body as? String)?.split(separator: "|"), parts.count == 2 else { return }
        let event = String(parts[0]), id = String(parts[1])
        #if DEBUG
        print("CHECK player \(id) \(event) after \(String(format: "%.2f", Date().timeIntervalSince(playAt)))s")
        #endif
        if event == "ready" {
            isReady = true
            // The wanted video may have changed while the player was starting.
            if wantsPlay { run("play('\(videoID)')") } else if id != videoID { run("cue('\(videoID)')") }
            return
        }
        // Ignore late news about a video this player no longer holds.
        guard id == videoID else { return }
        if event == "started" {
            // A play request can land just after the viewer has moved on.
            guard wantsPlay else { run("pause()"); return }
            pool?.started(id)
            onStarted?()
        } else if ["error:100", "error:101", "error:150"].contains(event) {
            // 100: removed. 101 and 150: the owner only allows it on YouTube.
            pool?.refused(self)
        } else if event.hasPrefix("error:"), wantsPlay {
            onFailure?("This video can’t play here. Open it on YouTube or swipe to the next one.")
        }
    }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        guard (error as NSError).code != NSURLErrorCancelled else { return }
        booted = false
        onFailure?("The player couldn’t connect. Check your connection and try another video.")
    }
    /// iOS can end a player's process to free memory. Start it again with the same video.
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { boot() }
}

/// Shows the pool's player for one video, and hands it back when the card goes away.
struct YouTubePlayer: UIViewRepresentable {
    let pool: PlayerPool
    let videoID: String
    var onStarted: () -> Void
    var onFailure: (String) -> Void

    final class Coordinator { var videoID: String?; let pool: PlayerPool; init(_ pool: PlayerPool) { self.pool = pool } }
    func makeCoordinator() -> Coordinator { Coordinator(pool) }
    func makeUIView(context: Context) -> UIView { UIView() }
    func updateUIView(_ view: UIView, context: Context) {
        guard context.coordinator.videoID != videoID else { return }
        context.coordinator.videoID = videoID
        pool.release(view)
        pool.attach(videoID, to: view, onStarted: onStarted, onFailure: onFailure)
    }
    static func dismantleUIView(_ view: UIView, coordinator: Coordinator) { coordinator.pool.release(view) }
}

struct PlayerParking: UIViewRepresentable {
    let pool: PlayerPool
    func makeUIView(context: Context) -> UIView { pool.parking.isUserInteractionEnabled = false; return pool.parking }
    func updateUIView(_ view: UIView, context: Context) {}
}
