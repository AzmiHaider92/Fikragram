import Foundation

struct DiscoveryPage {
    let videos: [Video]
    let nextPage: String?
}

enum DiscoveryError: LocalizedError {
    case quota, rejected, unavailable
    var errorDescription: String? {
        switch self {
        case .quota: return "YouTube’s daily discovery allowance is used up. Your loaded videos are still available. Try again tomorrow."
        case .rejected: return "YouTube couldn’t accept this API key. Check that YouTube Data API v3 is enabled and the key’s restrictions allow this app."
        case .unavailable: return "YouTube is unavailable right now. Check your connection and try again."
        }
    }
}

struct YouTubeService {
    var session: URLSession = .shared

    func discover(interest: Interest, variant: Int = 0, key: String, page: String?) async throws -> DiscoveryPage {
        var params = ["part": "snippet", "type": "video", "q": interest.query(variant),
                      "maxResults": "30", "videoDuration": "short", "videoEmbeddable": "true",
                      "safeSearch": "strict", "relevanceLanguage": "en", "order": "relevance"]
        if let page { params["pageToken"] = page }
        let search: SearchResponse = try await request("search", params: params, key: key)
        let ids = search.items.compactMap(\.id.videoId).filter(FeedRules.validID)
        guard !ids.isEmpty else { return DiscoveryPage(videos: [], nextPage: search.nextPageToken) }
        let details: VideoResponse = try await request("videos", params: ["part": "snippet,contentDetails,status", "id": ids.joined(separator: ",")], key: key)
        let videos = details.items.compactMap { item -> Video? in
            guard FeedRules.validID(item.id),
                  let seconds = FeedRules.seconds(from: item.contentDetails.duration),
                  FeedRules.eligible(seconds: seconds, embeddable: item.status.embeddable,
                                     live: item.snippet.liveBroadcastContent ?? "none", category: interest == .music ? nil : item.snippet.categoryId) else { return nil }
            let image = item.snippet.thumbnails.high ?? item.snippet.thumbnails.medium ?? item.snippet.thumbnails.defaultImage
            let summary = String((item.snippet.description ?? "").prefix(500))
            return Video(id: item.id, title: item.snippet.title, creator: item.snippet.channelTitle,
                         thumbnail: image?.url, seconds: seconds, interest: interest, discoveredAt: Date(),
                         creatorID: item.snippet.channelId, summary: summary,
                         rulesScore: Usefulness.score(title: item.snippet.title, summary: summary, tags: item.snippet.tags ?? [],
                                                      category: item.snippet.categoryId, seconds: seconds))
        }
        return DiscoveryPage(videos: videos, nextPage: search.nextPageToken)
    }

    private func request<T: Decodable>(_ endpoint: String, params: [String: String], key: String) async throws -> T {
        var components = URLComponents(string: "https://www.googleapis.com/youtube/v3/\(endpoint)")!
        components.queryItems = params.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
        var request = URLRequest(url: components.url!)
        // Keep credentials out of URL strings, browser history and ordinary URL logs.
        request.setValue(key, forHTTPHeaderField: "X-Goog-Api-Key")
        request.timeoutInterval = 25
        let (data, response) = try await session.data(for: request)
        guard let response = response as? HTTPURLResponse else { throw DiscoveryError.unavailable }
        guard response.statusCode == 200 else {
            let reasons = (try? JSONDecoder().decode(APIError.self, from: data))?.error.errors?.map(\.reason) ?? []
            if reasons.contains(where: { ["quotaExceeded", "dailyLimitExceeded", "rateLimitExceeded"].contains($0) }) { throw DiscoveryError.quota }
            if [400, 401, 403].contains(response.statusCode) { throw DiscoveryError.rejected }
            throw DiscoveryError.unavailable
        }
        return try JSONDecoder().decode(T.self, from: data)
    }
}

private struct SearchResponse: Decodable {
    let nextPageToken: String?
    let items: [Item]
    struct Item: Decodable {
        let id: ID
        struct ID: Decodable { let videoId: String? }
    }
}
private struct VideoResponse: Decodable {
    let items: [Item]
    struct Item: Decodable {
        let id: String
        let snippet: Snippet
        let contentDetails: Details
        let status: Status
    }
    struct Details: Decodable { let duration: String }
    struct Status: Decodable { let embeddable: Bool }
    struct Snippet: Decodable {
        let title: String
        let channelTitle: String
        let channelId: String?
        let description: String?
        let tags: [String]?
        let categoryId: String?
        let liveBroadcastContent: String?
        let thumbnails: Thumbnails
    }
    struct Thumbnails: Decodable {
        let high: Image?
        let medium: Image?
        let defaultImage: Image?
        enum CodingKeys: String, CodingKey { case high, medium; case defaultImage = "default" }
    }
    struct Image: Decodable { let url: URL }
}
private struct APIError: Decodable {
    let error: Body
    struct Body: Decodable { let errors: [Reason]? }
    struct Reason: Decodable { let reason: String }
}
