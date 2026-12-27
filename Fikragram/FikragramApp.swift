import SwiftUI

@main struct FikragramApp: App {
    @StateObject private var store = FeedStore()
    var body: some Scene {
        WindowGroup {
            RootView().environmentObject(store)
                .preferredColorScheme(.dark)
                .tint(Palette.yellow)
        }
    }
}

enum Palette {
    static let yellow = Color(red: 1, green: 0.86, blue: 0.35)
    static let background = Color(red: 0.055, green: 0.058, blue: 0.065)
    static let card = Color(red: 0.105, green: 0.11, blue: 0.12)
}
