import SwiftUI
import WebKit

/// Where a video was when the viewer paused it.
struct PausedAt: Equatable { let time: Double; let duration: Double }

/// Keeps up to three official YouTube players running and reuses them: the video on screen,
/// the next one and the previous one. A swipe then only has to press play.
/// Waiting players are cued, never played, so nothing plays or counts as a view off screen.
@MainActor final class PlayerPool: ObservableObject {
    /// Holds waiting players behind the feed. WebKit pauses pages that aren't in a window.
    let parking = UIView()
    var onBlocked: @MainActor (String) -> Void = { _ in }
    private var slots: [PlayerSlot] = []
    /// Subtitles are off unless the viewer turns them on.
    var captions = false {
        didSet { if captions != oldValue { slots.forEach { $0.setCaptions(captions) } } }
    }
    /// iOS stops videos when the app is left. Remember what was playing, to carry on when the viewer returns.
    private weak var interrupted: PlayerSlot?
    func noteLeaving() { interrupted = slots.first { $0.isPlaying && $0.isWanted } }
    func resumeAfterLeaving() {
        if let slot = interrupted, slot.isWanted { slot.play() }
        interrupted = nil
    }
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
        slots.forEach { $0.seekNewLayout() }
    }

    /// Only a player that is neither on screen nor up next may reload, so nothing being watched is disturbed.
    fileprivate func isSpare(_ slot: PlayerSlot) -> Bool {
        !slot.isWanted && slot.webView.superview === parking && !wanted.prefix(2).contains(slot.videoID)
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
        slot.webView.alpha = 1
        parking.addSubview(slot.webView)
    }

    func attach(_ id: String, to container: UIView, onStarted: @escaping () -> Void,
                onPaused: @escaping (PausedAt) -> Void, onFailure: @escaping (String) -> Void) {
        let slot = self.slot(for: id)
        #if DEBUG
        print("CHECK attach \(id) prepared=\(slot.isReady)")
        #endif
        for other in slots where other !== slot { other.pause() }
        slot.onStarted = onStarted
        slot.onPaused = onPaused
        slot.onFailure = onFailure
        slot.play()
        // The card's thumbnail stays until the video starts. Until then YouTube shows only its big start button.
        slot.showWhenStarted(in: container)
    }

    func seek(_ id: String, to time: Double) { slots.first { $0.videoID == id }?.seek(to: time) }
    func resume(_ id: String) { slots.first { $0.videoID == id }?.play() }
    func tapped(in container: UIView) { slots.first { $0.webView.superview === container }?.tapped() }

    func release(_ container: UIView) {
        for slot in slots where slot.webView.superview === container || slot.waitingContainer === container {
            slot.waitingContainer = nil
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
    /// YouTube gives each loaded player one of two layouts at random. The newer one has no pause sign.
    private var hasNewLayout: Bool?
    private var reloads = 0
    private var reloadTask: Task<Void, Never>?
    /// Only reads which layout the page came with. Changes nothing in YouTube's page.
    private static let layoutCheck = """
    if(window!==top&&location.pathname.indexOf('/embed/')===0){
      var on=document.documentElement.innerHTML.indexOf('"embeds_enable_shorts_ui":true')>=0;
      window.webkit.messageHandlers.player.postMessage((on?'new':'old')+'|layout');
    }
    """

    /// Reloads a spare player with the older layout, a limited number of times, a little apart.
    func seekNewLayout() {
        guard hasNewLayout == false, reloads < 10, reloadTask == nil, pool?.isSpare(self) == true else { return }
        reloadTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            guard let self else { return }
            self.reloadTask = nil
            guard self.hasNewLayout == false, self.pool?.isSpare(self) == true else { return }
            self.reloads += 1
            self.hasNewLayout = nil
            self.boot()
        }
    }
    var isWanted: Bool { wantsPlay }
    private var booted = false
    private(set) var isPlaying = false
    weak var pool: PlayerPool?
    /// The card this player will move to once its video starts.
    weak var waitingContainer: UIView?
    func showWhenStarted(in container: UIView) {
        waitingContainer = container
        // If nothing happens, show the player anyway, so its own start button can be used.
        DispatchQueue.main.asyncAfter(deadline: .now() + 7) { [weak self, weak container] in
            if let self, let container, self.waitingContainer === container { self.show() }
        }
    }
    private func show() {
        guard let container = waitingContainer else { return }
        waitingContainer = nil
        webView.frame = container.bounds
        webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        // A quick fade from the still image to the video.
        webView.alpha = 0
        container.addSubview(webView)
        UIView.animate(withDuration: 0.18) { self.webView.alpha = 1 }
    }
    var onStarted: (() -> Void)?
    var onPaused: ((PausedAt) -> Void)?
    var onFailure: ((String) -> Void)?
    override init() {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        webView = WKWebView(frame: .zero, configuration: configuration)
        super.init()
        configuration.userContentController.add(self, name: "player")
        configuration.userContentController.addUserScript(WKUserScript(source: Self.layoutCheck, injectionTime: .atDocumentEnd, forMainFrameOnly: false))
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
        if isReady { run("play('\(videoID)')") }
    }
    func setCaptions(_ on: Bool) { if isReady { run("setCaptions(\(on))") } }
    func pause() {
        wantsPlay = false
        isPlaying = false
        if isReady { run("pause()") }
    }
    func clearCallbacks() { onStarted = nil; onPaused = nil; onFailure = nil }
    func seek(to time: Double) { if isReady { run("player.seekTo(\(time),true)") } }
    /// Gives YouTube's own tap handling a moment. If nothing changed, toggles play and pause.
    func tapped() {
        guard isReady, wantsPlay else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in self?.run("tapped()") }
    }
    private func run(_ script: String) { webView.evaluateJavaScript(script + ";null") }

    fileprivate func boot() {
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
        var player, captions=\(pool?.captions == true), changed=0, id='\(videoID)';
        function post(event){window.webkit.messageHandlers.player.postMessage(event+'|'+id)}
        function cue(next){id=next;player.cueVideoById(next)}
        function play(next){if(id!==next){id=next;player.loadVideoById(next)}else{player.playVideo()}}
        function pause(){player.pauseVideo()}
        // Loops just before the end, so YouTube's end screen doesn't appear.
        setInterval(function(){if(!player||!player.getPlayerState||player.getPlayerState()!==1)return;
          var d=player.getDuration();if(d>1&&d-player.getCurrentTime()<0.35)player.seekTo(0,true)},150);
        function applyCaptions(){try{
          if(!captions){player.unloadModule('captions');return}
          player.loadModule('captions');
          var list=player.getOption('captions','tracklist')||[];
          if(list.length)player.setOption('captions','track',list[0]);
        }catch(e){}}
        function setCaptions(on){captions=on;applyCaptions()}
        function tapped(){if(Date.now()-changed<600)return;
          var s=player.getPlayerState();if(s===1||s===3)player.pauseVideo();else player.playVideo()}
        function onYouTubeIframeAPIReady(){player=new YT.Player('player',{
          videoId:id,width:'100%',height:'100%',
          playerVars:{playsinline:1,controls:0,autoplay:0,rel:0,origin:'\(origin)'},
          events:{onReady:function(){post('ready')},
          onApiChange:function(){if(!captions)applyCaptions()},
          onStateChange:function(e){
            changed=Date.now();
            if(e.data===1){
              post('started');
              applyCaptions()}
            if(e.data===2)post('paused:'+player.getCurrentTime()+':'+player.getDuration());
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
        if id == "layout" {
            hasNewLayout = event == "new"
            seekNewLayout()
            return
        }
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
            isPlaying = true
            show()
            pool?.started(id)
            onStarted?()
        } else if event.hasPrefix("paused:"), wantsPlay {
            isPlaying = false
            let numbers = event.split(separator: ":").compactMap { Double($0) }
            if numbers.count == 2 { onPaused?(PausedAt(time: numbers[0], duration: numbers[1])) }
        } else if ["error:100", "error:101", "error:150"].contains(event) {
            // 100: removed. 101 and 150: the owner only allows it on YouTube.
            pool?.refused(self)
        } else if event.hasPrefix("error:"), wantsPlay {
            show()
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
    var onPaused: (PausedAt) -> Void
    var onFailure: (String) -> Void

    @MainActor final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var videoID: String?
        let pool: PlayerPool
        init(_ pool: PlayerPool) { self.pool = pool }
        @objc func tapped(_ tap: UITapGestureRecognizer) { if let view = tap.view { pool.tapped(in: view) } }
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }
    }
    func makeCoordinator() -> Coordinator { Coordinator(pool) }
    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.tapped(_:)))
        tap.cancelsTouchesInView = false
        tap.delegate = context.coordinator
        view.addGestureRecognizer(tap)
        return view
    }
    func updateUIView(_ view: UIView, context: Context) {
        guard context.coordinator.videoID != videoID else { return }
        context.coordinator.videoID = videoID
        pool.release(view)
        pool.attach(videoID, to: view, onStarted: onStarted, onPaused: onPaused, onFailure: onFailure)
    }
    static func dismantleUIView(_ view: UIView, coordinator: Coordinator) { coordinator.pool.release(view) }
}

struct PlayerParking: UIViewRepresentable {
    let pool: PlayerPool
    func makeUIView(context: Context) -> UIView { pool.parking.isUserInteractionEnabled = false; return pool.parking }
    func updateUIView(_ view: UIView, context: Context) {}
}
