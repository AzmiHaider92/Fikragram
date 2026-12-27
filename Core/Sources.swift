import Foundation

/// A hand-picked YouTube channel whose public Shorts feed was checked on 27 December 2026.
struct Source: Hashable {
    let id: String
    let name: String
    let interest: Interest
    /// YouTube publishes a Shorts-only feed per channel. It needs no key and no sign-in.
    var feedURL: URL { URL(string: "https://www.youtube.com/feeds/videos.xml?playlist_id=UUSH\(id.dropFirst(2))")! }

    static let all: [Source] = [
        Source(id: "UCHnyfMqiRRG1u-2MsSQLbXA", name: "Veritasium", interest: .science),
        Source(id: "UCEIwxahdLz7bap-VDs9h35A", name: "Steve Mould", interest: .science),
        Source(id: "UCFhXFikryT4aFcLkLw2LBLA", name: "NileRed", interest: .science),
        Source(id: "UCUHW94eEFW7hkUMVaZz4eDg", name: "minutephysics", interest: .science),
        Source(id: "UCZYTClx2T1of7BRZ86-8fow", name: "SciShow", interest: .science),
        Source(id: "UCsXVk37bltHxD1rDPwtNM8Q", name: "Kurzgesagt", interest: .science),
        Source(id: "UCY1kMZp36IQSyNx_9h4mpCg", name: "Mark Rober", interest: .science),
        Source(id: "UCA19mAJURyYHbJzhfpqhpCA", name: "Action Lab Shorts", interest: .science),
        Source(id: "UCLA_DiR1FfKNvjuUpBHmylQ", name: "NASA", interest: .science),
        Source(id: "UC415bOPUcGSamy543abLmRA", name: "Cleo Abram", interest: .science),
        Source(id: "UClM2LuQ1q5WEc23462tQzBg", name: "Proko", interest: .drawing),
        Source(id: "UCHu2KNu6TtJ0p4hpSW7Yv7Q", name: "Jazza", interest: .drawing),
        Source(id: "UCnzCSbvTWDvty7Hr9Ind4ow", name: "Draw like a Sir", interest: .drawing),
        Source(id: "UCsDxB-CSMQ0Vu_hTag7-2UQ", name: "Marco Bucci", interest: .drawing),
        Source(id: "UC3DkFux8Iv-aYnTRWzwaiBA", name: "Peter McKinnon", interest: .photography),
        Source(id: "UC5bp5_6h-ZxkBz6S_33ZUVg", name: "Mango Street", interest: .photography),
        Source(id: "UCkD-9tfURAMfqyf-8U5dSxw", name: "Brandon Woelfel", interest: .photography),
        Source(id: "UCMrvLMUITAImCHMOhX88PYQ", name: "PiXimperfect", interest: .photography),
        Source(id: "UCsBjURrPoezykLs9EqgamOA", name: "Fireship", interest: .technology),
        Source(id: "UCR1IuLEqb6UEA_zQ81kwXfg", name: "Real Engineering", interest: .technology),
        Source(id: "UC2bkHVIDjXS7sgrgjFtzOXQ", name: "engineerguy", interest: .technology),
        Source(id: "UCdp4_l1vPmpN-gDbUwhaRUQ", name: "Branch Education", interest: .technology),
        Source(id: "UCKWaEZ-_VweaEx1j62do_vQ", name: "IBM Technology", interest: .technology),
        Source(id: "UC6mIxFTvXkWQVEHPsEdflzQ", name: "GreatScott!", interest: .technology),
        Source(id: "UCiDJtJKMICpb9B1qf7qjEOA", name: "Adam Savage's Tested", interest: .making),
        Source(id: "UCRix1GJvSBNDpEFY561eSzw", name: "Laura Kampf", interest: .making),
        Source(id: "UC6x7GwJxuoABSosgVXDYtTw", name: "I Like To Make Stuff", interest: .making),
        Source(id: "UCqZL_f4Jp8yHnv2KNvcsWeg", name: "Florian Gadsby", interest: .making),
        Source(id: "UCstwpLSByklww1YojZN-KiQ", name: "Stumpy Nubs", interest: .making),
        Source(id: "UCworsKCR-Sx6R6-BnIjS2MA", name: "Clickspring", interest: .making),
        Source(id: "UC-3SbfTPJsL8fJAPKiVqBLg", name: "Deep Look", interest: .nature),
        Source(id: "UCpVm7bg6pXKo1Pr6k5kxG9A", name: "National Geographic", interest: .nature),
        Source(id: "UCwmZiChSryoWQCZMIQezgTg", name: "BBC Earth", interest: .nature),
        Source(id: "UCeiYXex_fwgYDonaTcSIk6w", name: "MinuteEarth", interest: .nature),
        Source(id: "UCSbyncU597LMwb3HhnAI_4w", name: "Epic Gardening", interest: .nature),
        Source(id: "UCnM5iMGiKsZg-iOlIO2ZkdQ", name: "Monterey Bay Aquarium", interest: .nature),
        Source(id: "UCz4tgANd4yy8Oe0iXCdSWfA", name: "English with Lucy", interest: .languages),
        Source(id: "UC4a9LfdavRlVMaSSWFdIciA", name: "RobWords", interest: .languages),
        Source(id: "UCNhX3WQEkraW3VHPyup8jkQ", name: "Langfocus", interest: .languages),
        Source(id: "UCbxb2fqe9oNgglAoYqsYOtQ", name: "Easy German", interest: .languages),
        Source(id: "UCHaHD477h-FeBbVh9Sh7syA", name: "BBC Learning English", interest: .languages),
        Source(id: "UCouyFdE9-Lrjo3M_2idKq1A", name: "Dreaming Spanish", interest: .languages),
        Source(id: "UCvn_XCl_mgQmt3sD753zdJA", name: "Rachel's English", interest: .languages),
        Source(id: "UCJ_2hNMxOzNjviJBiLWHMqg", name: "DamiLee", interest: .design),
        Source(id: "UC-b3c7kxa5vU-bnmaROgvog", name: "The Futur", interest: .design),
        Source(id: "UCoeJKtPJLoIBqWq4o8TDLpA", name: "Satori Graphics", interest: .design)
    ]
}

/// Reads one channel's public Shorts feed (Atom XML, up to 15 recent videos).
struct ShortsFeed {
    var session: URLSession = .shared

    /// Tries up to three times: YouTube sometimes turns down a feed request that works a moment later.
    func load(_ source: Source) async throws -> [Video] {
        var attempt = 0
        while true {
            do { return try await fetch(source) } catch {
                attempt += 1
                if attempt == 3 || Task.isCancelled { throw error }
                try await Task.sleep(nanoseconds: UInt64.random(in: 600_000_000...1_400_000_000) * UInt64(attempt))
            }
        }
    }

    private func fetch(_ source: Source) async throws -> [Video] {
        var request = URLRequest(url: source.feedURL)
        request.timeoutInterval = 15
        request.cachePolicy = .reloadIgnoringLocalCacheData
        let (data, response) = try await session.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        #if DEBUG
        if status != 200 { print("CHECK feed \(source.name) HTTP \(status)") }
        #endif
        guard status == 200 else { throw URLError(.badServerResponse) }
        return Self.parse(data, source: source)
    }

    static func parse(_ data: Data, source: Source, now: Date = Date()) -> [Video] {
        let reader = Reader()
        let parser = XMLParser(data: data)
        parser.delegate = reader
        parser.parse()
        let dates = ISO8601DateFormatter()
        return reader.entries.compactMap { entry in
            guard let id = entry["yt:videoId"], FeedRules.validID(id), let title = entry["title"], !title.isEmpty else { return nil }
            let summary = String((entry["media:description"] ?? "").prefix(500))
            let rules = Usefulness.score(title: title, summary: summary, tags: [], category: nil, seconds: 0)
            return Video(id: id, title: title, creator: source.name, thumbnail: URL(string: "https://i.ytimg.com/vi/\(id)/hqdefault.jpg"),
                         seconds: 0, interest: source.interest, discoveredAt: now, creatorID: source.id, summary: summary,
                         rulesScore: min(100, rules + Usefulness.trustedBonus), publishedAt: entry["published"].flatMap(dates.date(from:)))
        }
    }

    private final class Reader: NSObject, XMLParserDelegate {
        var entries: [[String: String]] = []
        private var entry: [String: String]?
        private var text = ""
        func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?, attributes: [String: String] = [:]) {
            if name == "entry" { entry = [:] }
            text = ""
        }
        func parser(_ parser: XMLParser, foundCharacters string: String) { text += string }
        func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
            if name == "entry", let done = entry { entries.append(done); entry = nil }
            else if entry != nil, entry?[name] == nil { entry?[name] = text.trimmingCharacters(in: .whitespacesAndNewlines) }
        }
    }
}
