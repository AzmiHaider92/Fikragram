import Combine
import SwiftUI

@MainActor final class FeedStore: ObservableObject {
    @Published var videos: [Video] = []
    @Published var saved: [Video] = []
    @Published var interests = Set(Interest.allCases)
    @Published var liked: Set<String> = []
    @Published var hidden: Set<String> = []
    @Published var watched: Set<String> = []
    @Published var hideWatched = true
    @Published var loading = false
    @Published var message: String?
    /// YouTube works without an account or key. A key only adds wider search.
    @Published var connected = false
    @Published var hasKey = false
    @Published var autoplay = true
    @Published var captions = false
    private var loadedTopics: Set<Interest> = []
    private let feed = ShortsFeed()
    @Published var group: TopicGroup?

    // Explore: videos from outside the chosen topics. Kept apart, so looking around never changes the feed.
    @Published var explore: [Video] = []
    @Published var exploreLoading = false
    @Published var exploreTopic: Interest?
    private var exploreQueue: [Source] = []
    private var exploreRun = 0
    private var seenCreators: Set<String> = []
    private var cachedVisible: [Video]?
    private var changes: Any?
    @Published var strictness: Strictness = .balanced
    @Published var taste = Taste()
    @Published var blockedCreators: Set<String> = []
    @Published var judging = false
    // Cards already on screen stay put even if a later verdict is low.
    private var shown: Set<String> = []
    private var variants: [String: Int] = [:]
    private var newestFirst = false
    private var passed: Set<String> = []
    private var judgeTask: Task<Void, Never>?
    private var key = ""
    private var pages: [Interest: String] = [:]
    private var exhausted: Set<Interest> = []
    private var turn = 0
    private var generation = 0
    private let service = YouTubeService()
    private let defaults = UserDefaults.standard

    init() {
        changes = objectWillChange.sink { [weak self] _ in self?.cachedVisible = nil }
        key = KeyStore.read()
        hasKey = !key.isEmpty
        connected = hasKey || defaults.bool(forKey: "youtubeConnected")
        captions = defaults.bool(forKey: "captions")
        seenCreators = Set(defaults.stringArray(forKey: "seenCreators") ?? [])
        autoplay = defaults.object(forKey: "autoplay") as? Bool ?? true
        if let names = defaults.array(forKey: "interests") as? [String] {
            let restored = Set(names.compactMap(Interest.init(rawValue:)))
            if !restored.isEmpty { interests = restored }
            // Topics added in 0.6 start switched on for people who already had the app.
            if defaults.integer(forKey: "topicsVersion") < 2 {
                interests.formUnion([.space, .history, .psychology, .thinking, .philosophy, .maths, .coding, .writing, .music, .cooking, .money, .health, .everyday])
            }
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
        // Every launch opens on a new mix, straight from what is already on the phone.
        videos = FeedRanker.order(FeedRules.fresh(decode("catalog")).filter { !hideWatched || !watched.contains($0.id) }, taste: taste, variety: 14)
        #if DEBUG
        if defaults.bool(forKey: "demo") { loadDemo(); return }
        if defaults.bool(forKey: "autoConnect") {
            Task {
                // Let the launch finish first, as it has when a person taps Connect.
                try? await Task.sleep(nanoseconds: 3_000_000_000)
                print("CHECK before connect connected=\(connected)")
                await connectYouTube()
                print("CHECK feed visible=\(visible.count) of \(videos.count) message=\(message ?? "none")")
                for video in visible.prefix(12) { print("CHECK card \(video.interest.rawValue) | \(video.creator) | \(video.score) | \(video.title)") }
                for _ in 0..<8 {
                    try? await Task.sleep(nanoseconds: 12_000_000_000)
                    print("CHECK later visible=\(visible.count) loading=\(loading) shown=\(shown.count) watched=\(watched.count) hidden=\(hidden.count)")
                }
            }
        }
        #endif
        persist()
        startJudging()
    }

    /// Worked out once per change: the feed asks for it many times per swipe.
    var visible: [Video] {
        if let cachedVisible { return cachedVisible }
        let result = videos.filter {
            interests.contains($0.interest) && !hidden.contains($0.id) && !unplayable.contains($0.id) && !blockedCreators.contains($0.creatorKey)
                && (group == nil || $0.interest.group == group)
                && ($0.score >= strictness.minimum || shown.contains($0.id))
        }
        cachedVisible = result
        return result
    }
    private var searchable: Set<Interest> {
        group.map { interests.intersection($0.topics) } ?? interests
    }
    var hasMore: Bool {
        connected && (!searchable.isSubset(of: loadedTopics) || (hasKey && !searchable.isSubset(of: exhausted)))
    }
    func didShow(_ video: Video) {
        shown.insert(video.id)
        if !judging { startJudging() }
    }
    /// The owner doesn't allow this video outside YouTube. Skip it without counting it as a dislike.
    func skipUnplayable(_ id: String) { unplayable.insert(id) }
    /// Only for this session, so a temporary YouTube problem never removes videos for good.
    @Published private var unplayable: Set<String> = []

    func connectYouTube() async {
        connected = true
        persist()
        await refresh()
    }
    /// Called at launch. The saved videos show at once; new uploads are mixed in behind the first card.
    func start() async {
        guard connected, !loading else { return }
        if videos.isEmpty { await refresh() } else { await loadMore(); rerankUpcoming() }
    }
    func addSearchKey(_ input: String) async {
        let input = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty else { message = "Enter a YouTube Data API key first."; return }
        do {
            try KeyStore.save(input)
            key = input
            hasKey = true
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
        hasKey = false
        loadedTopics = []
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
        passed = shown
        shown = []
        newestFirst = true
        // Move each topic to its next search so a refresh brings different videos.
        for interest in Interest.allCases where pages[interest] != nil || exhausted.contains(interest) {
            variants[interest.rawValue, default: 0] += 1
        }
        pages = [:]
        exhausted = []
        loadedTopics = []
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
        // Searches finish as one ranked batch. A failure still keeps what was already found.
        var batch: [Video] = []
        defer {
            if generation == requestGeneration {
                let omitted = hidden.union(hideWatched ? watched : [])
                let wanted = batch.filter { !blockedCreators.contains($0.creatorKey) && taste.affinity($0) > -30 }
                let oldCount = videos.count
                let merged = FeedRules.merge(videos, FeedRanker.order(wanted, taste: taste), blocked: omitted)
                // After a refresh the new batch goes on top; while scrolling it goes at the end.
                if newestFirst {
                    // A refresh mixes everything again. Videos already scrolled past go to the back.
                    let fresh = Set(merged[oldCount...].map(\.id))
                    let mixed = FeedRanker.order(merged, taste: taste, variety: 14)
                    videos = mixed.filter { !passed.contains($0.id) || fresh.contains($0.id) } + mixed.filter { passed.contains($0.id) && !fresh.contains($0.id) }
                } else { videos = merged }
                newestFirst = false
                if message == nil && visible.isEmpty {
                    message = "Nothing passed your usefulness filter. Try a more relaxed setting or more topics."
                }
                persist()
                startJudging()
            }
        }
        // First the hand-picked channels, all at once. These are free and unlimited.
        let missing = searchable.subtracting(loadedTopics)
        if !missing.isEmpty {
            let feed = self.feed
            let results = await withTaskGroup(of: (Interest, [Video]?).self) { group in
                // Twelve at a time: asking for every channel at once can get turned away.
                var waiting = Source.all.filter { missing.contains($0.interest) }.shuffled()[...]
                func addNext() {
                    guard let source = waiting.popFirst() else { return }
                    group.addTask { (source.interest, try? await feed.load(source)) }
                }
                for _ in 0..<12 { addNext() }
                var all: [(Interest, [Video]?)] = []
                for await result in group { all.append(result); addNext() }
                return all
            }
            guard requestGeneration == generation else { return }
            // Shuffled so that equal scores don't always favor the same channel.
            batch = results.flatMap { $0.1 ?? [] }.shuffled()
            // A topic with a failed channel stays open, so reaching the end of the feed tries it again.
            let failed = Set(results.filter { $0.1 == nil }.map(\.0))
            loadedTopics.formUnion(missing.subtracting(failed))
            #if DEBUG
            print("CHECK channels loaded=\(results.filter { $0.1 != nil }.count) of \(results.count)")
            #endif
            if batch.isEmpty { message = "Couldn’t reach YouTube. Check your connection and try again." }
            else { message = nil }
            return
        }
        guard hasKey else { return }
        let available = Interest.allCases.filter { searchable.contains($0) && !exhausted.contains($0) }
        guard !available.isEmpty else { return }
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

    func isRemoved(_ video: Video) -> Bool {
        hidden.contains(video.id) || unplayable.contains(video.id) || blockedCreators.contains(video.creatorKey)
    }

    /// A new mix: mostly topics that are switched off, plus channels of the chosen topics not watched yet.
    func refreshExplore() async {
        guard connected else { return }
        exploreRun += 1
        if let exploreTopic {
            exploreQueue = Source.all.filter { $0.interest == exploreTopic }.shuffled()
        } else {
            var unseen = Source.all.filter { interests.contains($0.interest) && !seenCreators.contains($0.id) }.shuffled()
            // One channel from each topic in turn, so no topic takes over.
            var topics = Interest.allCases.filter { !interests.contains($0) }.shuffled().map { topic in
                Source.all.filter { $0.interest == topic }.shuffled()
            }
            var queue: [Source] = []
            while topics.contains(where: { !$0.isEmpty }) {
                for index in topics.indices {
                    guard let source = topics[index].popLast() else { continue }
                    queue.append(source)
                    if queue.count % 4 == 3, let own = unseen.popLast() { queue.append(own) }
                }
            }
            exploreQueue = queue + unseen
            if exploreQueue.isEmpty { exploreQueue = Source.all.shuffled() }
        }
        exploreLoading = false
        await loadMoreExplore(replacing: true)
    }

    func loadMoreExplore(replacing: Bool = false) async {
        guard connected, !exploreLoading, !exploreQueue.isEmpty else { return }
        exploreLoading = true
        let run = exploreRun
        let next = Array(exploreQueue.prefix(16))
        exploreQueue.removeFirst(next.count)
        let feed = self.feed
        let found = await withTaskGroup(of: [Video].self) { group in
            for source in next { group.addTask { (try? await feed.load(source)) ?? [] } }
            var all: [[Video]] = []
            for await videos in group { all.append(videos) }
            return all
        }
        guard run == exploreRun else { return }
        exploreLoading = false
        let known = replacing ? [] : Set(explore.map(\.id))
        let perChannel = exploreTopic == nil ? 5 : 15
        let fresh = found.flatMap { videos in
            videos.filter { $0.score >= strictness.minimum && !isRemoved($0) && !watched.contains($0.id) && !known.contains($0.id) }.shuffled().prefix(perChannel)
        }
        let ordered = FeedRanker.order(fresh, taste: taste, variety: 30)
        if !replacing { explore += ordered } else if !ordered.isEmpty { explore = ordered }
    }

    func toggleSaved(_ video: Video) {
        if saved.contains(where: { $0.id == video.id }) { saved.removeAll { $0.id == video.id } }
        else { saved.insert(video, at: 0) }
        persist()
    }
    func toggleLike(_ video: Video) {
        if liked.contains(video.id) { liked.remove(video.id); taste.learn(video, -1) }
        else { liked.insert(video.id); taste.learn(video, 1) }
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
            // Let the swipe and the video start finish before using the processor for scoring.
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            guard !Task.isCancelled else { return }
            var failures = 0
            var attempted: Set<String> = []
            while !Task.isCancelled, failures < 3 {
                guard let self, let next = self.visible.lazy.filter({ !self.shown.contains($0.id) }).prefix(15)
                    .first(where: { $0.modelScore == nil && !attempted.contains($0.id) }) else { break }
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
    }
    #endif
    func didWatch(_ video: Video) { if watched.insert(video.id).inserted { seenCreators.insert(video.creatorKey); persist() } }
    func toggleInterest(_ interest: Interest) {
        if interests.contains(interest) {
            guard interests.count > 1 else { return }
            interests.remove(interest)
            if let group, interests.isDisjoint(with: group.topics) { self.group = nil }
        } else { interests.insert(interest) }
        persist()
    }
    private var saveTask: Task<Void, Never>?
    /// Saves shortly after the last change. Writing hundreds of videos right as one starts made it stutter.
    func persist() {
        saveTask?.cancel()
        saveTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            guard !Task.isCancelled, let self else { return }
            self.saveSettings()
            let catalog = Array(self.videos.prefix(800))
            let data = await Task.detached(priority: .utility) { try? JSONEncoder().encode(catalog) }.value
            guard !Task.isCancelled else { return }
            self.defaults.set(data, forKey: "catalog")
        }
    }
    /// Called when the app leaves the screen, so nothing waits in memory.
    func saveNow() {
        saveTask?.cancel()
        saveSettings()
        defaults.set(try? JSONEncoder().encode(Array(videos.prefix(800))), forKey: "catalog")
    }
    private func saveSettings() {
        defaults.set(interests.map(\.rawValue).sorted(), forKey: "interests")
        defaults.set(2, forKey: "topicsVersion")
        defaults.set(Array(liked), forKey: "liked")
        defaults.set(Array(hidden), forKey: "hidden")
        defaults.set(Array(watched), forKey: "watched")
        defaults.set(hideWatched, forKey: "hideWatched")
        defaults.set(connected, forKey: "youtubeConnected")
        defaults.set(autoplay, forKey: "autoplay")
        defaults.set(captions, forKey: "captions")
        defaults.set(Array(seenCreators), forKey: "seenCreators")
        defaults.set(strictness.rawValue, forKey: "strictness")
        defaults.set(Array(blockedCreators), forKey: "blockedCreators")
        defaults.set(variants, forKey: "variants")
        defaults.set(try? JSONEncoder().encode(taste), forKey: "taste")
        defaults.set(try? JSONEncoder().encode(saved), forKey: "saved")
    }
    private func decode(_ name: String) -> [Video] {
        guard let data = defaults.data(forKey: name) else { return [] }
        return (try? JSONDecoder().decode([Video].self, from: data)) ?? []
    }
}
