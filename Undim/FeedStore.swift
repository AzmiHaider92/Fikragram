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
        saved = FeedRules.fresh(decode("saved"))
        videos = FeedRules.fresh(decode("catalog"))
        persist()
    }

    var visible: [Video] {
        videos.filter { interests.contains($0.interest) && !hidden.contains($0.id) && (topic == nil || $0.interest == topic) }
    }
    var hasMore: Bool {
        !interests.isSubset(of: exhausted) && connected
    }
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
        let available = Interest.allCases.filter { interests.contains($0) && !exhausted.contains($0) }
        guard !available.isEmpty else { return }
        // Bounded work: avoid burning through quota when a page has no usable results.
        for offset in 0..<min(available.count, 3) {
            let interest = available[(turn + offset) % available.count]
            do {
                let page = try await service.discover(interest: interest, key: key, page: pages[interest])
                guard requestGeneration == generation else { return }
                if let token = page.nextPage { pages[interest] = token } else { exhausted.insert(interest) }
                let omitted = hidden.union(hideWatched ? watched : [])
                videos = FeedRules.merge(videos, page.videos, blocked: omitted)
                message = nil
                persist()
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
        if liked.contains(video.id) { liked.remove(video.id) }
        else { liked.insert(video.id); interests.insert(video.interest) }
        persist()
    }
    func hide(_ video: Video) {
        hidden.insert(video.id)
        persist()
    }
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
        defaults.set(try? JSONEncoder().encode(saved), forKey: "saved")
        defaults.set(try? JSONEncoder().encode(Array(videos.suffix(300))), forKey: "catalog")
    }
    private func decode(_ name: String) -> [Video] {
        guard let data = defaults.data(forKey: name) else { return [] }
        return (try? JSONDecoder().decode([Video].self, from: data)) ?? []
    }
}
