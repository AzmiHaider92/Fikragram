import Foundation

/// How picky the feed is. A video needs at least `minimum` points out of 100 to appear.
enum Strictness: String, CaseIterable, Codable, Identifiable {
    case relaxed, balanced, strict
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var minimum: Int {
        switch self {
        case .relaxed: return 35
        case .balanced: return 50
        case .strict: return 65
        }
    }
}

/// Rule-based score from the text YouTube provides. It runs on every phone, and is the
/// only score on phones without Apple Intelligence.
enum Usefulness {
    private static let helpful: Set<String> = [
        "how", "why", "learn", "learning", "tutorial", "explained", "explains", "explanation", "tips", "tip",
        "technique", "techniques", "guide", "experiment", "lesson", "process", "handmade", "build", "building",
        "beginner", "beginners", "science", "engineering", "history", "sketch", "drawing", "composition",
        "vocabulary", "grammar", "restoration", "woodworking", "pottery", "craft", "biology", "physics", "design",
        "recipe", "cook", "cooking", "mistake", "mistakes", "meaning", "proof", "puzzle", "philosophy", "psychology", "code", "coding",
        "difference", "origin", "fix", "repair", "chord", "chords", "writing", "characters", "budget", "economics", "exercise", "exercises"
    ]
    private static let junk: Set<String> = [
        "prank", "pranks", "giveaway", "meme", "memes", "funny", "reaction", "drama", "viral", "fyp", "foryou",
        "roast", "exposed", "gossip", "celebrity", "lol", "trending", "crush", "tiktok"
    ]
    private static let bait = [
        "wait for it", "wait for the end", "won't believe", "won’t believe", "gone wrong", "watch till the end",
        "watch until the end", "get rich", "make money fast", "shocking", "only 1%", "paid content", "giveaway", "free money", "merch", "pre-order", "like and subscribe"
    ]

    /// Hand-picked channels start ahead of unknown search results.
    static let trustedBonus = 12

    static func words(_ text: String) -> [String] {
        text.lowercased().components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }
    }

    static func score(title: String, summary: String, tags: [String], category: String?, seconds: Int) -> Int {
        let titleWords = Set(words(title))
        let otherWords = Set(words(summary + " " + tags.joined(separator: " ")))
        var score = 50
        score += min(24, titleWords.intersection(helpful).count * 8)
        score += min(12, otherWords.subtracting(titleWords).intersection(helpful).count * 3)
        score -= min(45, titleWords.intersection(junk).count * 15)
        score -= min(15, otherWords.subtracting(titleWords).intersection(junk).count * 4)
        let lowered = title.lowercased()
        score -= min(40, bait.filter { lowered.contains($0) }.count * 20)
        switch category {
        case "27": score += 12            // Education
        case "26": score += 10            // How-to & style
        case "28": score += 8             // Science & technology
        case "23": score -= 15            // Comedy
        case "20": score -= 12            // Gaming
        case "24": score -= 6             // Entertainment
        default: break
        }
        let letters = title.filter(\.isLetter)
        if letters.count > 10, Double(letters.filter(\.isUppercase).count) / Double(letters.count) > 0.7 { score -= 10 }
        if title.filter({ $0 == "#" }).count > 3 { score -= 8 }
        if title.filter({ $0 == "!" }).count > 2 { score -= 6 }
        if (1..<10).contains(seconds) { score -= 8 }
        return min(100, max(0, score))
    }

    /// The model reads meaning, so it counts three times as much as the word rules.
    static func combined(rules: Int, model: Int) -> Int {
        min(100, max(0, (min(100, max(0, model)) * 3 + rules) / 4))
    }
}

/// What likes and "Not for me" have taught the feed. Stored only on this device.
struct Taste: Codable, Equatable {
    var creators: [String: Double] = [:]
    var topics: [String: Double] = [:]
    var words: [String: Double] = [:]
    var isEmpty: Bool { creators.isEmpty && topics.isEmpty && words.isEmpty }

    private static let ignored: Set<String> = [
        "this", "that", "with", "from", "your", "have", "what", "when", "shorts", "short", "video", "youtube", "about", "they", "will", "into"
    ]
    static func keywords(_ video: Video) -> Set<String> {
        Set(Usefulness.words(video.title).filter { $0.count >= 4 && !ignored.contains($0) })
    }

    /// +1 for a like, -1 for a dislike; the opposite call undoes it.
    mutating func learn(_ video: Video, _ amount: Double) {
        Self.add(amount, to: &creators, video.creatorKey)
        Self.add(amount, to: &topics, video.interest.rawValue)
        for word in Self.keywords(video) { Self.add(amount, to: &words, word) }
        if words.count > 600 {
            words = Dictionary(uniqueKeysWithValues: words.sorted { abs($0.value) > abs($1.value) }.prefix(400).map { ($0.key, $0.value) })
        }
    }
    private static func add(_ amount: Double, to table: inout [String: Double], _ key: String) {
        let value = min(5, max(-5, (table[key] ?? 0) + amount))
        table[key] = value == 0 ? nil : value
    }

    /// Points added to or taken from a video's score when choosing what comes next.
    func affinity(_ video: Video) -> Double {
        let wordPoints = Self.keywords(video).reduce(0) { $0 + (words[$1] ?? 0) } * 3
        let total = (creators[video.creatorKey] ?? 0) * 12 + (topics[video.interest.rawValue] ?? 0) * 2 + min(18, max(-18, wordPoints))
        return min(40, max(-40, total))
    }
}

enum FeedRanker {
    private static func freshness(_ video: Video, now: Date) -> Double {
        guard let date = video.publishedAt else { return 0 }
        let days = now.timeIntervalSince(date) / 86400
        return days < 7 ? 8 : days < 30 ? 4 : 0
    }
    /// `variety` adds up to that many random points, so each refresh gives a different mix.
    /// Best first, while avoiding runs of the same topic or creator.
    static func order(_ videos: [Video], taste: Taste, variety: Double = 0, now: Date = Date()) -> [Video] {
        let ranked = videos.map { (video: $0, points: Double($0.score) + taste.affinity($0) + freshness($0, now: now) + (variety > 0 ? .random(in: 0...variety) : 0)) }
            .sorted { $0.points > $1.points }
        // Mix the best of every topic first. The rest follow in plain order, which keeps this quick with thousands of videos.
        var pool: [(video: Video, points: Double)] = [], rest: [Video] = [], taken: [Interest: Int] = [:]
        for item in ranked {
            taken[item.video.interest, default: 0] += 1
            if taken[item.video.interest]! <= 25 { pool.append((item.video, item.points)) } else { rest.append(item.video) }
        }
        var result: [Video] = []
        var used: [Interest: Int] = [:]
        while !pool.isEmpty {
            let recentCreators = Set(result.suffix(3).map(\.creatorKey))
            let lastTopic = result.last?.interest
            let recentTopics = Set(result.suffix(6).map(\.interest))
            var best = 0
            var bestPoints = -Double.infinity
            for (index, item) in pool.enumerated() {
                // Each topic already shown steps back a little, so every topic gets its turn.
                var points = item.points - Double(used[item.video.interest] ?? 0) * 6
                if item.video.interest == lastTopic { points -= 16 } else if recentTopics.contains(item.video.interest) { points -= 10 }
                if recentCreators.contains(item.video.creatorKey) { points -= 30 }
                if points > bestPoints { best = index; bestPoints = points }
            }
            let chosen = pool.remove(at: best).video
            used[chosen.interest, default: 0] += 1
            result.append(chosen)
        }
        return result + rest
    }
}
