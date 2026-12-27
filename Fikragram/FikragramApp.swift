import SwiftUI

@main struct FikragramApp: App {
    @StateObject private var store = FeedStore()
    init() {
        // Room for the sharp images of the next videos. The default is too small to keep them.
        URLCache.shared = URLCache(memoryCapacity: 48 << 20, diskCapacity: 250 << 20)
    }
    var body: some Scene {
        WindowGroup {
            RootView().environmentObject(store)
                .preferredColorScheme(.dark)
                .tint(Palette.accent)
        }
    }
}

enum Palette {
    static let accent = Color(red: 0.16, green: 0.78, blue: 0.49)
    static let background = Color(red: 0.055, green: 0.058, blue: 0.065)
    static let card = Color(red: 0.105, green: 0.11, blue: 0.12)
}
