import SwiftUI

@main struct FikragramApp: App {
    @StateObject private var store = FeedStore()
    var body: some Scene {
        WindowGroup {
            RootView().environmentObject(store)
                .preferredColorScheme(.dark)
                .tint(Palette.accent)
        }
    }
}

enum Palette {
    static let accent = Color(red: 0.486, green: 0.859, blue: 0.647)
    static let background = Color(red: 0.055, green: 0.058, blue: 0.065)
    static let card = Color(red: 0.105, green: 0.11, blue: 0.12)
}
