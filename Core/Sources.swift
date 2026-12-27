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
        Source(id: "UC415bOPUcGSamy543abLmRA", name: "Cleo Abram", interest: .science),
        Source(id: "UClM2LuQ1q5WEc23462tQzBg", name: "Proko", interest: .drawing),
        Source(id: "UCHu2KNu6TtJ0p4hpSW7Yv7Q", name: "Jazza", interest: .drawing),
        Source(id: "UCnzCSbvTWDvty7Hr9Ind4ow", name: "Draw like a Sir", interest: .drawing),
        Source(id: "UCsDxB-CSMQ0Vu_hTag7-2UQ", name: "Marco Bucci", interest: .drawing),
        Source(id: "UC3DkFux8Iv-aYnTRWzwaiBA", name: "Peter McKinnon", interest: .photography),
        Source(id: "UC5bp5_6h-ZxkBz6S_33ZUVg", name: "Mango Street", interest: .photography),
        Source(id: "UCkD-9tfURAMfqyf-8U5dSxw", name: "Brandon Woelfel", interest: .photography),
        Source(id: "UCMrvLMUITAImCHMOhX88PYQ", name: "PiXimperfect", interest: .photography),
        Source(id: "UCsBjURrPoezykLs9EqgamOA", name: "Fireship", interest: .coding),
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
        Source(id: "UCoeJKtPJLoIBqWq4o8TDLpA", name: "Satori Graphics", interest: .design),
        Source(id: "UCLA_DiR1FfKNvjuUpBHmylQ", name: "NASA", interest: .space),
        Source(id: "UC-9b7aDP6ZN0coj9-xFnrtw", name: "Astrum", interest: .space),
        Source(id: "UCYNbYGl89UUowy8oXkipC-Q", name: "Dr. Becky", interest: .space),
        Source(id: "UCIBaDdAbGlFDeS33shmlD0A", name: "European Space Agency, ESA", interest: .space),
        Source(id: "UCqoAEDirJPjEUFcF2FklnBA", name: "StarTalk", interest: .space),
        Source(id: "UCGHZpIpAWJQ-Jy_CeCdXhMA", name: "Cool Worlds", interest: .space),
        Source(id: "UC7_gcs09iThXybpVgjHZ_7g", name: "PBS Space Time", interest: .space),
        Source(id: "UC6uKrU_WqJ1R2HMTY3LIx5Q", name: "Everyday Astronaut", interest: .space),
        Source(id: "UCAY-SMFNfynqz1bdoaV8BeQ", name: "NASA Goddard", interest: .space),
        Source(id: "UCCODtTcd5M1JavPCOr_Uydg", name: "Extra History", interest: .history),
        Source(id: "UCMmaBzfCCwZ2KqaBJjkj0fw", name: "Kings and Generals", interest: .history),
        Source(id: "UCsaGKqPZnGp_7N80hcHySGQ", name: "Tasting History with Max Miller", interest: .history),
        Source(id: "UCvpQ-l09fCVxJd3urZbxzHg", name: "The British Museum", interest: .history),
        Source(id: "UCXjB5CYw3yCS8soFozLhPFQ", name: "World History Encyclopedia", interest: .history),
        Source(id: "UCuCuEKq1xuRA0dFQj1qg9-Q", name: "Knowledgia", interest: .history),
        Source(id: "UCaQzyr4MWn1b9W4TdpxxeKw", name: "History Abridged", interest: .history),
        Source(id: "UCct9aR7HC79Cv2g-9oDOTLw", name: "ReligionForBreakfast", interest: .history),
        Source(id: "UC7IcJI8PUf5Z3zKxnZvTBog", name: "The School of Life", interest: .psychology),
        Source(id: "UCl8TEoIOnMq_5ntJOYMq-Zg", name: "Dr Julie", interest: .psychology),
        Source(id: "UCL2QpphEeZFYwk6-WXD6hpA", name: "Dr. Tracey Marks", interest: .psychology),
        Source(id: "UCpuqYFKLkcEryEieomiAv3Q", name: "Therapy in a Nutshell", interest: .psychology),
        Source(id: "UCvQECJukTDE2i6aCoMnS-Vg", name: "Big Think", interest: .psychology),
        Source(id: "UC2DPyDJLFycNPgPcH0jaeHw", name: "MediaWise", interest: .thinking),
        Source(id: "UCEOXxzW2vU0P-0THehuIIeg", name: "Captain Disillusion", interest: .thinking),
        Source(id: "UCOT2iLov0V7Re7ku_3UBtcQ", name: "Hank Green", interest: .thinking),
        Source(id: "UCX6b17PVsYBQ0ip5gyeme-Q", name: "CrashCourse", interest: .thinking),
        Source(id: "UC20oEMuKgfaNBfpV7JlFRQQ", name: "Abbie Emmons", interest: .writing),
        Source(id: "UCpo0MkTAyEl73PmIVs8CQvQ", name: "Reedsy", interest: .writing),
        Source(id: "UCWp90fsJtx4BScXsxRoCMoA", name: "Bookfox", interest: .writing),
        Source(id: "UChqAmyhEejCMMIxJmvUrdYw", name: "Writer Brandon McNulty", interest: .writing),
        Source(id: "UCUFoQUaVRt3MVFxqwPUMLCQ", name: "StudioBinder", interest: .writing),
        Source(id: "UCFQMO-YL87u-6Rt8hIVsRjA", name: "Hello Future Me", interest: .writing),
        Source(id: "UCYO_jab_esuFRV4b17AJtAw", name: "3Blue1Brown", interest: .maths),
        Source(id: "UCoxcjq-8xIDTYp3uz647V5A", name: "Numberphile", interest: .maths),
        Source(id: "UCT9Fyqn0izh-wX-wDzKBwAA", name: "Mathematical Visual Proofs", interest: .maths),
        Source(id: "UCHnj59g7jezwTy5GeL8EA_g", name: "MindYourDecisions", interest: .maths),
        Source(id: "UChVUSXFzV8QCOKNWGfE56YQ", name: "BriTheMathGuy", interest: .maths),
        Source(id: "UCRfo-DAifrP3lzcxUHtGm_A", name: "Tom Rocks Maths", interest: .maths),
        Source(id: "UC52kszkc08-acFOuogFl5jw", name: "Tibees", interest: .maths),
        Source(id: "UC8butISFwT-Wl7EV0hUK0BQ", name: "freeCodeCamp.org", interest: .coding),
        Source(id: "UCFbNIlppjAuEX4znoulh0Cw", name: "Web Dev Simplified", interest: .coding),
        Source(id: "UCZgt6AzoyjslHTC9dz0UoTw", name: "ByteByteGo", interest: .coding),
        Source(id: "UC9-y-6csu5WGm29I7JiwpnA", name: "Computerphile", interest: .coding),
        Source(id: "UCtYLUTtgS3k1Fg4y5tAhLbw", name: "StatQuest with Josh Starmer", interest: .coding),
        Source(id: "UCbfYPyITQ-7l4upoX8nvctg", name: "Two Minute Papers", interest: .coding),
        Source(id: "UCcIXc5mJsHVYTZR1maL5l9w", name: "DeepLearningAI", interest: .coding),
        Source(id: "UC4JX40jDee_tINbkjycV4Sg", name: "Tech With Tim", interest: .coding),
        Source(id: "UCxAS_aK7sS2x_bqnlJHDSHw", name: "America's Test Kitchen", interest: .cooking),
        Source(id: "UCDq5v10l4wkV5-ZBIJJFbzQ", name: "Ethan Chlebowski", interest: .cooking),
        Source(id: "UCcjhYlL1WRBjKaJsMH_h7Lg", name: "Epicurious", interest: .cooking),
        Source(id: "UCqqJQ_cXSat0KIAVfIfKkVA", name: "J. Kenji López-Alt", interest: .cooking),
        Source(id: "UCWj_rUMGYCP0DjffybE2nbg", name: "Middle Eats", interest: .cooking),
        Source(id: "UCLGNeElk4sNgzUrZr0c9krA", name: "Chef Jean-Pierre", interest: .cooking),
        Source(id: "UCRIZtPl9nb9RiXc9btSTQNw", name: "Food Wishes", interest: .cooking),
        Source(id: "UC9_p50tH3WmMslWRWKnM7dQ", name: "Adam Ragusea", interest: .cooking),
        Source(id: "UCA0g3liRXdpqyhxiQiE55tA", name: "MinuteFood", interest: .cooking),
        Source(id: "UCL8w_A8p8P1HWI3k6PR5Z6w", name: "Two Cents", interest: .money),
        Source(id: "UCwlvY6_2iza-QkE5CIWpIFA", name: "NPR's Planet Money", interest: .money),
        Source(id: "UCZ4AMrDcNrfy3X6nsU8-rPg", name: "Economics Explained", interest: .money),
        Source(id: "UCkCGANrihzExmu9QiqZpPlQ", name: "How Money Works", interest: .money),
        Source(id: "UCnkEhPBMZcEO0QGu51fDFDg", name: "Marginal Revolution University", interest: .money),
        Source(id: "UCCKpicnIwBP3VPxBAZWDeNA", name: "Money & Macro", interest: .money),
        Source(id: "UCz2iUx-Imr6HgDC3zAFpjOw", name: "David Bennett", interest: .music),
        Source(id: "UCnkp4xDOwqqJD7sSM3xdUiQ", name: "Adam Neely", interest: .music),
        Source(id: "UC8R8FRt1KcPiR-rtAflXmeg", name: "Nahre Sol", interest: .music),
        Source(id: "UCdcemy56JtVTrsFIOoqvV8g", name: "ANDREW HUANG", interest: .music),
        Source(id: "UCyDZai57BfE_N0SaBkKQyXg", name: "Rob Scallon", interest: .music),
        Source(id: "UC4PIiYewI1YGyiZvgNlJNrA", name: "Charles Cornell", interest: .music),
        Source(id: "UCBNkm8o5LiEVLxO8w0p2sfQ", name: "JustinGuitar", interest: .music),
        Source(id: "UCxyiSz4m161Z6frOsFxJpgw", name: "Cleveland Clinic", interest: .health),
        Source(id: "UCbVg41jzM8UroywvEr73Pdw", name: "NHS", interest: .health),
        Source(id: "UC8fQzKHIhSoZeSq3bwQx4mw", name: "Mayo Clinic", interest: .health),
        Source(id: "UC9J8xYJ7GyKl1VU1RMRXGIw", name: "British Heart Foundation", interest: .health),
        Source(id: "UC07-dOwgza1IguKA86jqxNA", name: "World Health Organization (WHO)", interest: .health),
        Source(id: "UCb_JYhqnSdEejiznUm3XNqQ", name: "UCLA Health", interest: .health),
        Source(id: "UCjdxelARHGq3-3dN_neMOAQ", name: "AskDoctorJo", interest: .health),
        Source(id: "UCybBViio_TH_uiFFDJuz5tg", name: "Einzelgänger", interest: .philosophy),
        Source(id: "UCkUaT0T03TJvafYkfATM2Ag", name: "Daily Stoic", interest: .philosophy),
        Source(id: "UCl9StMQ79LtEvlrskzjoYbQ", name: "Closer To Truth", interest: .philosophy),
        Source(id: "UC88WrCBH7BJi1je9q5AMf4Q", name: "Aeon Video", interest: .philosophy),
        Source(id: "UCW71hQg1kDxmFIfijA8dL0Q", name: "Unsolicited advice", interest: .philosophy),
        Source(id: "UC9dRb4fbJQIbQ3KHJZF_z0g", name: "Let's Talk Religion", interest: .philosophy),
        Source(id: "UC7kIy8fZavEni8Gzl8NLjOQ", name: "Alex O'Connor", interest: .philosophy),
        Source(id: "UCraGaDLfWec67xl9FEPndtw", name: "seejanedrill", interest: .everyday),
        Source(id: "UCnorhjQR4zJkT7AVNhu395Q", name: "Home RenoVision DIY", interest: .everyday),
        Source(id: "UCbZdXox6mKHdcT2QdVT-goQ", name: "Vancouver Carpenter", interest: .everyday),
        Source(id: "UC0aMPje3ZACnQPKM_qzY0vw", name: "American Red Cross", interest: .everyday),
        Source(id: "UCHbx9IUW7eCeJsC4sBCTNBA", name: "iFixit", interest: .everyday),
        Source(id: "UCes1EvRjcKU4sY_UEavndBw", name: "ChrisFix", interest: .everyday),
        Source(id: "UCvFGf8HZGZWFzpcDCqb3Lhw", name: "All Things Secured", interest: .everyday),
        Source(id: "UCNepEAWZH0TBu7dkxIbluDw", name: "Dad, how do I?", interest: .everyday),
        Source(id: "UCP2vaEZS8MvZrFklwBtW1GA", name: "Home Repair Tutor", interest: .everyday),
        Source(id: "UCS66aeKQNvJSOOGPjVHDE3Q", name: "EFForg", interest: .everyday)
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
