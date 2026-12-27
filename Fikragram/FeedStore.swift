import SwiftUI

@MainActor final class FeedStore: ObservableObject {
    @Published var videos: [Video] = []
    @Published var saved: [Video] = []
    @Published var interests: Set<Interest> = [.science, .drawing, .photography]
    @Published var liked: Set<String> = []
    @Published var hidden: Set<String> = []
    @Published var watched: Set<String> = []
    @Published var hideWatched = true
    @Published var loading = false
    @Published var message: String?
    @Published var connected = false
    @Published var topic: Interest?
    @Published var strictness: Strictness = .balanced
    @Published var taste = Taste()
    @Published var blockedCreators: Set<String> = []
    @Published var judging = false
    // Cards already on screen stay put even if a later verdict is low.
    private var shown: Set<String> = []
    private var variants: [String: Int] = [:]
    private var newestFirst = false
    private var judgeTask: Task<Void, Never>?
    private var key = ""
    private var pages: [Interest: String] = [:]
    private var exhausted: Set<Interest> = []
    private var turn = 0
    private var generation = 0
    private let service = YouTubeService()
    private let defaults = UserDefaults.standard

    init() {
        key = KeyStore.read()
        connected = !key.isEmpty
        if let names = defaults.array(forKey: "interests") as? [String] {
            let restored = Set(names.compactMap(Interest.init(rawValue:)))
            if !restored.isEmpty { interests = restored }
        }
        liked = Set(defaults.stringArray(forKey: "liked") ?? [])
        hidden = Set(defaults.stringArray(forKey: "hidden") ?? [])
        watched = Set(defaults.stringArray(forKey: "watched") ?? [])
        hideWatched = defaults.object(forKey: "hideWatched") as? Bool ?? true
        strictness = Strictness(rawValue: defaults.string(forKey: "strictness") ?? "") ?? .balanced
        blockedCreators = Set(defaults.stringArray(forKey: "blockedCreators") ?? [])
        variants = defaults.dictionary(forKey: "variants") as? [String: Int] ?? [:]
        if let data = defaults.data(forKey: "taste"), let stored = try? JSONDecoder().decode(Taste.self, from: data) { taste = stored }
        saved = FeedRules.fresh(decode("saved"))
        videos = FeedRules.fresh(decode("catalog"))
        #if DEBUG
        if defaults.bool(forKey: "demo") { loadDemo(); return }
        #endif
        persist()
        startJudging()
    }

    var visible: [Video] {
        videos.filter {
            interests.contains($0.interest) && !hidden.contains($0.id) && !blockedCreators.contains($0.creatorKey)
                && (topic == nil || $0.interest == topic)
                && ($0.score >= strictness.minimum || shown.contains($0.id))
        }
    }
    private var searchable: Set<Interest> { topic.map { [$0] } ?? interests }
    var hasMore: Bool {
        !searchable.isSubset(of: exhausted) && connected
    }
    func didShow(_ video: Video) { shown.insert(video.id) }
    var connectionLabel: String { connected ? "Key saved" : "Not connected" }

    func connect(_ input: String) async {
        let input = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty else { message = "Enter a YouTube Data API key first."; return }
        do {
            try KeyStore.save(input)
            key = input
            connected = true
            await refresh()
        } catch { message = error.localizedDescription }
    }
    func disconnect() {
        generation += 1
        judgeTask?.cancel()
        judging = false
        KeyStore.remove()
        key = ""
        connected = false
        videos = []
        pages = [:]
        exhausted = []
        message = nil
        loading = false
        persist()
    }
    func refresh() async {
        generation += 1
        // Keep cache visible while refreshing, remove watched clips only between sessions/refreshes.
        videos = FeedRules.fresh(videos).filter { !hideWatched || !watched.contains($0.id) }
        shown = []
        newestFirst = true
        // Move each topic to its next search so a refresh brings different videos.
        for interest in interests where pages[interest] != nil || exhausted.contains(interest) {
            variants[interest.rawValue, default: 0] += 1
        }
        pages = [:]
        exhausted = []
        turn = 0
        loading = false
        message = nil
        await loadMore()
    }

    func loadMore() async {
        guard !loading, connected, hasMore else { return }
        loading = true
        let requestGeneration = generation
        defer { if generation == requestGeneration { loading = false } }
        let available = Interest.allCases.filter { searchable.contains($0) && !exhausted.contains($0) }
        guard !available.isEmpty else { return }
        let visibleBefore = visible.count
        // Searches finish as one ranked batch. A failure still keeps what was already found.
        var batch: [Video] = []
        defer {
            if generation == requestGeneration {
                let omitted = hidden.union(hideWatched ? watched : [])
                let wanted = batch.filter { !blockedCreators.contains($0.creatorKey) && taste.affinity($0) > -30 }
                let oldCount = videos.count
                let merged = FeedRules.merge(videos, FeedRanker.order(wanted, taste: taste), blocked: omitted)
                // After a refresh the new batch goes on top; while scrolling it goes at the end.
                videos = newestFirst ? Array(merged[oldCount...] + merged[..<oldCount]) : merged
                newestFirst = false
                if message == nil && visible.count == visibleBefore {
                    message = "Nothing new passed your usefulness filter this time. Try again, or relax the filter in You."
                }
                persist()
                startJudging()
            }
        }
        // Bounded work: avoid burning through quota when a page has no usable results.
        for offset in 0..<min(available.count, 3) {
            let interest = available[(turn + offset) % available.count]
            do {
                let page = try await service.discover(interest: interest, variant: variants[interest.rawValue] ?? 0, key: key, page: pages[interest])
                guard requestGeneration == generation else { return }
                if let token = page.nextPage { pages[interest] = token } else { exhausted.insert(interest) }
                batch += page.videos
                message = nil
            } catch {
                guard requestGeneration == generation else { return }
                message = error.localizedDescription
                return
            }
        }
        turn += 1
    }

    func toggleSaved(_ video: Video) {
        if saved.contains(where: { $0.id == video.id }) { saved.removeAll { $0.id == video.id } }
        else { saved.insert(video, at: 0) }
        persist()
    }
    func toggleLike(_ video: Video) {
        if liked.contains(video.id) { liked.remove(video.id); taste.learn(video, -1) }
        else { liked.insert(video.id); interests.insert(video.interest); taste.learn(video, 1) }
        rerankUpcoming()
        persist()
    }
    func hide(_ video: Video) {
        guard hidden.insert(video.id).inserted else { return }
        if liked.remove(video.id) != nil { taste.learn(video, -1) }
        taste.learn(video, -1)
        rerankUpcoming()
        persist()
    }
    func block(_ video: Video) {
        blockedCreators.insert(video.creatorKey)
        persist()
    }
    func resetLearning() {
        taste = Taste()
        liked = []
        hidden = []
        blockedCreators = []
        persist()
    }

    /// Reorders only videos not shown yet, so nothing moves under the viewer.
    private func rerankUpcoming() {
        let seen = videos.filter { shown.contains($0.id) }
        let upcoming = videos.filter { !shown.contains($0.id) }
        videos = seen + FeedRanker.order(upcoming, taste: taste)
    }

    /// Reads upcoming videos one at a time. Low scorers drop out before the viewer reaches them.
    private func startJudging() {
        guard OnDeviceJudge.isAvailable else { return }
        judgeTask?.cancel()
        judgeTask = Task { [weak self] in
            var failures = 0
            var attempted: Set<String> = []
            while !Task.isCancelled, failures < 3 {
                guard let self, let next = self.visible.first(where: { $0.modelScore == nil && !attempted.contains($0.id) }) else { break }
                attempted.insert(next.id)
                self.judging = true
                do {
                    guard let verdict = try await OnDeviceJudge.judge(next) else { break }
                    guard !Task.isCancelled else { return }
                    failures = 0
                    if let index = self.videos.firstIndex(where: { $0.id == next.id }) {
                        self.videos[index].modelScore = verdict.score
                        self.videos[index].takeaway = verdict.takeaway
                    }
                    if attempted.count % 5 == 0 { self.persist() }
                } catch { failures += 1 }
            }
            guard !Task.isCancelled, let self else { return }
            self.judging = false
            self.persist()
        }
    }

    #if DEBUG
    /// Sample cards for automated screenshots. Not compiled into the iPhone package.
    private func loadDemo() {
        connected = true
        func sample(_ id: String, _ title: String, _ creator: String, _ interest: Interest, _ model: Int, _ takeaway: String) -> Video {
            Video(id: id, title: title, creator: creator, thumbnail: nil, seconds: 48, interest: interest, discoveredAt: Date(),
                  creatorID: creator, summary: "", rulesScore: 60, modelScore: model, takeaway: takeaway)
        }
        videos = [
            sample("demovideo01", "Why ice floats, explained in 48 seconds", "Sample Lab", .science, 88, "Shows why water expands as it freezes."),
            sample("demovideo02", "Three shading techniques for beginners", "Sample Studio", .drawing, 91, "Teaches hatching, stippling and blending."),
            sample("demovideo03", "This should be filtered out", "Sample Clickbait", .science, 5, "Nothing useful.")
        ]
        saved = [videos[1]]
        topic = nil
    }
    #endif
    func didWatch(_ video: Video) { watched.insert(video.id); persist() }
    func toggleInterest(_ interest: Interest) {
        if interests.contains(interest) {
            guard interests.count > 1 else { return }
            interests.remove(interest)
        } else { interests.insert(interest) }
        persist()
    }
    func persist() {
        defaults.set(interests.map(\.rawValue).sorted(), forKey: "interests")
        defaults.set(Array(liked), forKey: "liked")
        defaults.set(Array(hidden), forKey: "hidden")
        defaults.set(Array(watched), forKey: "watched")
        defaults.set(hideWatched, forKey: "hideWatched")
        defaults.set(strictness.rawValue, forKey: "strictness")
        defaults.set(Array(blockedCreators), forKey: "blockedCreators")
        defaults.set(variants, forKey: "variants")
        defaults.set(try? JSONEncoder().encode(taste), forKey: "taste")
        defaults.set(try? JSONEncoder().encode(saved), forKey: "saved")
        defaults.set(try? JSONEncoder().encode(Array(videos.prefix(300))), forKey: "catalog")
    }
    private func decode(_ name: String) -> [Video] {
        guard let data = defaults.data(forKey: name) else { return [] }
        return (try? JSONDecoder().decode([Video].self, from: data)) ?? []
    }
}
