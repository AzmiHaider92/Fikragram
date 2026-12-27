import Foundation

final class StubProtocol: URLProtocol {
    static var handler: ((URLRequest) throws -> (Int, Data))?
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        do {
            let (code, data) = try Self.handler!(request)
            client?.urlProtocol(self, didReceive: HTTPURLResponse(url: request.url!, statusCode: code, httpVersion: nil, headerFields: nil)!, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch { client?.urlProtocol(self, didFailWithError: error) }
    }
    override func stopLoading() {}
}

@main struct Checks {
    static func main() async throws {
        expect(FeedRules.seconds(from: "PT1M30S") == 90, "ISO minute/second duration")
        expect(FeedRules.seconds(from: "PT1H2M3S") == 3723, "hour duration")
        expect(FeedRules.seconds(from: "PT180S") == 180, "seconds-only duration")
        expect(FeedRules.seconds(from: "PT") == nil, "reject empty duration")
        expect(FeedRules.seconds(from: "garbage") == nil, "reject malformed duration")
        expect(!FeedRules.eligible(seconds: 181, embeddable: true, live: "none", category: "27"), "exclude long videos")
        expect(!FeedRules.eligible(seconds: 40, embeddable: false, live: "none", category: "27"), "exclude disabled embeds")
        expect(!FeedRules.eligible(seconds: 40, embeddable: true, live: "live", category: "27"), "exclude livestreams")
        expect(!FeedRules.eligible(seconds: 40, embeddable: true, live: "none", category: "10"), "exclude music category")
        expect(FeedRules.eligible(seconds: 180, embeddable: true, live: "none", category: "27"), "include three-minute educational candidates")
        expect(!FeedRules.validID("<script>"), "reject unsafe embed IDs")
        let now = Date()
        let first = Video(id: "abcdefghijk", title: "First", creator: "Teacher", thumbnail: nil, seconds: 30, interest: .science, discoveredAt: now)
        let blocked = Video(id: "12345678901", title: "Blocked", creator: "Teacher", thumbnail: nil, seconds: 30, interest: .science, discoveredAt: now)
        expect(FeedRules.merge([first], [first, blocked], blocked: [blocked.id]).count == 1, "deduplicate and hide")
        let expired = Video(id: "oldvideo001", title: "Old", creator: "Teacher", thumbnail: nil, seconds: 30, interest: .science, discoveredAt: now.addingTimeInterval(-29 * 86400))
        expect(FeedRules.fresh([first, expired], now: now).map(\.id) == [first.id], "expire provider metadata")

        func score(_ title: String, _ category: String? = nil) -> Int { Usefulness.score(title: title, summary: "", tags: [], category: category, seconds: 45) }
        expect(score("How to draw hands: beginner tutorial", "26") >= Strictness.strict.minimum, "tutorials pass the strict filter")
        expect(score("Making a walnut bowl by hand", "26") >= Strictness.balanced.minimum, "creative process passes the balanced filter")
        expect(score("You WON'T BELIEVE this funny prank!!! #fyp #viral", "24") < Strictness.relaxed.minimum, "clickbait fails even the relaxed filter")
        expect(Usefulness.combined(rules: 60, model: 0) < Strictness.relaxed.minimum, "a low model verdict removes a video")
        func clip(_ id: String, _ title: String, _ creator: String, _ interest: Interest) -> Video {
            Video(id: id, title: title, creator: creator, thumbnail: nil, seconds: 30, interest: interest, discoveredAt: now, rulesScore: 60)
        }
        let a1 = clip("aaaaaaaaaa1", "Volcano eruption", "A", .science), a2 = clip("aaaaaaaaaa2", "Volcano layers", "A", .science)
        let b1 = clip("bbbbbbbbbb1", "Charcoal portrait", "B", .drawing)
        var taste = Taste()
        expect(FeedRanker.order([a1, a2, b1], taste: taste).map(\.id) == [a1.id, b1.id, a2.id], "mix topics and creators")
        taste.learn(b1, 1)
        expect(FeedRanker.order([a1, b1], taste: taste).first == b1, "a like moves similar videos up")
        taste.learn(b1, -1)
        expect(taste.isEmpty, "removing a like undoes it")
        taste.learn(a1, -1)
        expect(taste.affinity(a2) < 0 && taste.affinity(b1) == 0, "a dislike lowers only similar videos")
        let old = Data(#"{"id":"abcdefghijk","title":"Old","creator":"T","seconds":30,"interest":"science","discoveredAt":0}"#.utf8)
        expect((try? JSONDecoder().decode(Video.self, from: old))?.score == 50, "version 0.1 saves still load")

        let xml = """
        <feed xmlns:yt="y" xmlns:media="m"><title>Short videos</title><author><name>X</name></author>
        <entry><yt:videoId>QazQbr7aFWo</yt:videoId><title>Salt &amp; ice explained</title><published>2026-12-15T14:00:07+00:00</published>
        <media:group><media:title>Other</media:title><media:description>Why it melts</media:description></media:group></entry>
        <entry><yt:videoId>bad</yt:videoId><title>Broken</title></entry></feed>
        """
        let parsed = ShortsFeed.parse(Data(xml.utf8), source: Source.all[0])
        expect(parsed.count == 1 && parsed[0].title == "Salt & ice explained" && parsed[0].summary == "Why it melts", "channel feed parsing")
        expect(parsed[0].publishedAt != nil && parsed[0].duration.isEmpty && parsed[0].score >= Strictness.balanced.minimum, "channel feed details")
        expect(Set(Source.all.map(\.id)).count == Source.all.count && Source.all.allSatisfy { $0.id.count == 24 }, "channel list is valid")
        expect(Set(Source.all.map(\.interest)) == Set(Interest.allCases), "every topic has channels")
        let grouped = TopicGroup.allCases.flatMap(\.topics)
        expect(grouped.count == Interest.allCases.count && Set(grouped) == Set(Interest.allCases), "every topic is in exactly one group")
        let many = Interest.allCases.flatMap { topic in (0..<90).map { clip("\(topic.rawValue)\($0)", "Clip \($0)", "\(topic.rawValue)\($0 % 6)", topic) } }
        let started = Date(), mixed = FeedRanker.order(many, taste: Taste())
        expect(mixed.count == many.count && Set(mixed.map(\.id)).count == many.count, "ranking keeps every video once")
        expect(Set(mixed.prefix(21).map(\.interest)).count >= 18, "For you mixes many topics")
        print("ranked \(many.count) in \(Int(Date().timeIntervalSince(started) * 1000)) ms, topics in first 21: \(Set(mixed.prefix(21).map(\.interest)).count)")
        // Real feeds, no key: what a person gets from one tap on Connect.
        var live = 0, working = 0, everything: [Video] = []
        for source in Source.all { if let videos = try? await ShortsFeed().load(source), !videos.isEmpty { live += videos.count; working += 1; everything += videos } }
        let shown = everything.filter { $0.score >= Strictness.balanced.minimum }
        print("TOPICS: " + Interest.allCases.map { topic in "\(topic.rawValue) \(shown.filter { $0.interest == topic }.count)" }.joined(separator: ", "))
        let opening = FeedRanker.order(shown, taste: Taste(), variety: 14).prefix(21)
        print("FIRST 21 cover \(Set(opening.map(\.interest)).count) topics")
        for video in opening { print("FEED \(video.interest.title) | \(video.creator) | \(video.title.prefix(60))") }
        print("LIVE: \(working) of \(Source.all.count) channels, \(live) videos")

        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubProtocol.self]
        let service = YouTubeService(session: URLSession(configuration: configuration))
        var paths: [String] = []
        StubProtocol.handler = { request in
            let url = request.url!
            let components = URLComponents(url: url, resolvingAgainstBaseURL: false)!
            let params = Dictionary(uniqueKeysWithValues: components.queryItems!.map { ($0.name, $0.value ?? "") })
            expect(request.value(forHTTPHeaderField: "X-Goog-Api-Key") == "test-key", "key sent as header")
            expect(params["key"] == nil, "key absent from URL")
            paths.append(url.lastPathComponent)
            if url.lastPathComponent == "search" {
                expect(params["pageToken"] == "page-two", "page token preserved")
                expect(params["q"] == Interest.science.queries[1], "search variant used")
                expect(params["order"] == "relevance", "stable pagination order")
                expect(params["videoEmbeddable"] == "true", "embeddable discovery")
                return (200, Data(#"{"nextPageToken":"page-three","items":[{"id":{"videoId":"abcdefghijk"}},{"id":{"videoId":"12345678901"}}]}"#.utf8))
            }
            return (200, Data(#"{"items":[{"id":"abcdefghijk","snippet":{"title":"Science in a minute","channelTitle":"Teacher","categoryId":"27","liveBroadcastContent":"none","thumbnails":{}},"contentDetails":{"duration":"PT50S"},"status":{"embeddable":true}},{"id":"12345678901","snippet":{"title":"Too long","channelTitle":"Teacher","thumbnails":{}},"contentDetails":{"duration":"PT10M"},"status":{"embeddable":true}}]}"#.utf8))
        }
        let result = try await service.discover(interest: .science, variant: 5, key: "test-key", page: "page-two")
        expect(result.nextPage == "page-three", "next page retained after filtering")
        expect(result.videos.map(\.id) == [first.id], "metadata duration filter integrated")
        expect(paths == ["search", "videos"], "search followed by metadata validation")
        StubProtocol.handler = { _ in (403, Data(#"{"error":{"errors":[{"reason":"quotaExceeded"}]}}"#.utf8)) }
        do {
            _ = try await service.discover(interest: .science, key: "test-key", page: nil)
            fatalError("Expected quota error")
        } catch DiscoveryError.quota { }
        print("PASS: usefulness scoring, learning, ranking, feed eligibility, duplicate handling, cache expiry, API decoding, pagination, key handling and quota errors")
    }
    static func expect(_ condition: @autoclosure () -> Bool, _ name: String) {
        guard condition() else { fatalError("FAIL: \(name)") }
    }
}
