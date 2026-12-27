import Foundation

enum Interest: String, CaseIterable, Codable, Identifiable {
    // The names are saved on the phone, so keep them as they are.
    case science, space, nature, history, technology, coding, psychology, thinking, philosophy, maths, languages, drawing, photography, design, making, writing, music, cooking, money, health, everyday
    var id: String { rawValue }
    var title: String {
        switch self {
        case .science: return "Science"
        case .space: return "Space"
        case .nature: return "Nature"
        case .history: return "History & culture"
        case .technology: return "Technology"
        case .coding: return "Coding & AI"
        case .psychology: return "Psychology"
        case .thinking: return "Critical thinking"
        case .philosophy: return "Philosophy"
        case .maths: return "Maths & puzzles"
        case .languages: return "Languages"
        case .drawing: return "Drawing"
        case .photography: return "Photography"
        case .design: return "Design"
        case .making: return "Making"
        case .writing: return "Writing"
        case .music: return "Music"
        case .cooking: return "Cooking"
        case .money: return "Money"
        case .health: return "Health"
        case .everyday: return "Everyday skills"
        }
    }
    var symbol: String {
        switch self {
        case .science: return "atom"
        case .space: return "moon.stars"
        case .nature: return "leaf"
        case .history: return "building.columns"
        case .technology: return "cpu"
        case .coding: return "chevron.left.forwardslash.chevron.right"
        case .psychology: return "brain.head.profile"
        case .thinking: return "checkmark.seal"
        case .philosophy: return "questionmark.bubble"
        case .maths: return "function"
        case .languages: return "character.bubble"
        case .drawing: return "pencil.and.outline"
        case .photography: return "camera.aperture"
        case .design: return "square.on.circle"
        case .making: return "hammer"
        case .writing: return "text.book.closed"
        case .music: return "music.note"
        case .cooking: return "fork.knife"
        case .money: return "banknote"
        case .health: return "heart"
        case .everyday: return "wrench.and.screwdriver"
        }
    }
    var group: TopicGroup { TopicGroup.allCases.first { $0.topics.contains(self) } ?? .world }
    /// Several searches per topic. Each refresh moves to the next, so the feed doesn't repeat one result list.
    var queries: [String] {
        switch self {
        case .science: return ["science explanation experiment shorts -music -prank", "physics chemistry demonstration explained shorts", "space astronomy facts explained shorts", "how the human body works shorts"]
        case .drawing: return ["drawing sketching tutorial shorts -music -prank", "how to draw beginner tips shorts", "watercolor painting technique shorts", "perspective shading lesson shorts"]
        case .photography: return ["photography composition tutorial shorts -music", "camera settings explained shorts", "phone photography tips shorts", "lighting portrait photo technique shorts"]
        case .technology: return ["technology engineering explained shorts -music", "how machines work shorts", "programming computer science explained shorts", "robotics electronics project shorts"]
        case .making: return ["woodworking pottery craft tutorial shorts -music", "handmade process craftsmanship shorts", "tool restoration process shorts", "diy workshop technique shorts"]
        case .nature: return ["nature biology explained shorts -music", "animal behavior explained shorts", "plants gardening how it works shorts", "ocean geology explained shorts"]
        case .languages: return ["language learning vocabulary lesson shorts -music", "pronunciation tips language shorts", "word origins etymology shorts", "everyday phrases lesson shorts"]
        case .design: return ["design architecture process shorts -music", "graphic design tips typography shorts", "industrial product design process shorts", "architecture explained building shorts"]
        case .space: return ["space astronomy explained shorts", "rocket launch how it works shorts"]
        case .history: return ["history explained shorts", "ancient civilization culture facts shorts"]
        case .psychology: return ["psychology habits memory explained shorts", "emotions motivation psychologist shorts"]
        case .thinking: return ["critical thinking logical fallacy explained shorts", "fact check misinformation how to spot shorts"]
        case .philosophy: return ["philosophy explained shorts", "ethics thought experiment shorts"]
        case .maths: return ["math visual proof shorts", "logic puzzle explained shorts"]
        case .coding: return ["programming tips explained shorts", "how AI works machine learning explained shorts"]
        case .writing: return ["writing tips storytelling shorts", "public speaking communication tips shorts"]
        case .music: return ["music theory explained shorts", "how instruments work lesson shorts"]
        case .cooking: return ["cooking technique tips shorts", "food science explained shorts"]
        case .money: return ["economics explained shorts", "budgeting basics explained shorts"]
        case .health: return ["sleep exercise explained doctor shorts", "human body how it works hospital shorts"]
        case .everyday: return ["home repair how to shorts", "first aid how to red cross shorts"]
        }
    }
    func query(_ variant: Int) -> String { queries[abs(variant % queries.count)] }
}

/// The four groups shown in the feed, Settings and Explore.
enum TopicGroup: String, CaseIterable, Identifiable {
    case world, mind, create, life
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var symbol: String {
        switch self {
        case .world: return "globe"
        case .mind: return "lightbulb"
        case .create: return "pencil"
        case .life: return "house"
        }
    }
    var topics: [Interest] {
        switch self {
        case .world: return [.science, .space, .nature, .history, .technology, .coding]
        case .mind: return [.psychology, .thinking, .philosophy, .maths, .languages]
        case .create: return [.drawing, .photography, .design, .making, .writing, .music]
        case .life: return [.cooking, .money, .health, .everyday]
        }
    }
}

struct Video: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let creator: String
    let thumbnail: URL?
    let seconds: Int
    let interest: Interest
    let discoveredAt: Date
    var creatorID: String? = nil
    var summary: String? = nil
    var rulesScore: Int? = nil
    var modelScore: Int? = nil
    var takeaway: String? = nil
    var publishedAt: Date? = nil
    var creatorKey: String { creatorID ?? creator }
    /// A sharp image in the video's own tall shape. `thumbnail` is the small one, for grids.
    var fullImage: URL { URL(string: "https://i.ytimg.com/vi/\(id)/oar2.jpg")! }
    var score: Int {
        let rules = rulesScore ?? 50
        return modelScore.map { Usefulness.combined(rules: rules, model: $0) } ?? rules
    }
    var watchURL: URL { URL(string: "https://www.youtube.com/watch?v=\(id)")! }
    /// Empty when unknown: channel feeds don't include a length.
    var duration: String { seconds == 0 ? "" : String(format: "%d:%02d", seconds / 60, seconds % 60) }
}

enum FeedRules {
    static func seconds(from duration: String) -> Int? {
        guard let regex = try? NSRegularExpression(pattern: "^PT(?:(\\d+)H)?(?:(\\d+)M)?(?:(\\d+)S)?$"),
              let match = regex.firstMatch(in: duration, range: NSRange(duration.startIndex..., in: duration)) else { return nil }
        var total = 0
        var found = false
        for (index, multiplier) in [(1, 3600), (2, 60), (3, 1)] {
            if let range = Range(match.range(at: index), in: duration), let number = Int(duration[range]) {
                total += number * multiplier
                found = true
            }
        }
        return found ? total : nil
    }

    static func validID(_ id: String) -> Bool {
        id.range(of: "^[A-Za-z0-9_-]{11}$", options: .regularExpression) != nil
    }

    static func eligible(seconds: Int, embeddable: Bool, live: String, category: String?) -> Bool {
        seconds > 0 && seconds <= 180 && embeddable && live == "none" && category != "10"
    }

    static func merge(_ existing: [Video], _ incoming: [Video], blocked: Set<String>) -> [Video] {
        var seen = Set(existing.map(\.id))
        return existing + incoming.filter { !blocked.contains($0.id) && seen.insert($0.id).inserted }
    }

    static func fresh(_ videos: [Video], now: Date = Date()) -> [Video] {
        videos.filter { now.timeIntervalSince($0.discoveredAt) < 28 * 86400 && now >= $0.discoveredAt }
    }
}
