import Foundation

enum Interest: String, CaseIterable, Codable, Identifiable {
    case science, drawing, photography, technology, making, nature, languages, design
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var symbol: String {
        switch self {
        case .science: return "atom"
        case .drawing: return "pencil.and.outline"
        case .photography: return "camera.aperture"
        case .technology: return "cpu"
        case .making: return "hammer"
        case .nature: return "leaf"
        case .languages: return "character.bubble"
        case .design: return "square.on.circle"
        }
    }
    var query: String {
        switch self {
        case .science: return "science explanation experiment shorts -music -prank"
        case .drawing: return "drawing sketching tutorial shorts -music -prank"
        case .photography: return "photography composition tutorial shorts -music"
        case .technology: return "technology engineering explained shorts -music"
        case .making: return "woodworking pottery craft tutorial shorts -music"
        case .nature: return "nature biology explained shorts -music"
        case .languages: return "language learning vocabulary lesson shorts -music"
        case .design: return "design architecture process shorts -music"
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
    var watchURL: URL { URL(string: "https://www.youtube.com/watch?v=\(id)")! }
    var duration: String { String(format: "%d:%02d", seconds / 60, seconds % 60) }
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
