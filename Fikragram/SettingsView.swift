import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: FeedStore
    var showFeed: () -> Void
    @State private var unavailable: String?
    @State private var apiKey = ""
    @State private var connecting = false
    var body: some View {
        NavigationStack {
            Form {
                Section("Your topics") {
                    ForEach(TopicGroup.allCases) { group in
                        DisclosureGroup {
                            ForEach(group.topics) { topic in
                                Toggle(topic.title, isOn: Binding(
                                    get: { store.interests.contains(topic) },
                                    set: { _ in store.toggleInterest(topic); Task { await store.loadMore() } }))
                            }
                        } label: {
                            Label {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(group.title).font(.headline)
                                    Text("\(group.topics.filter { store.interests.contains($0) }.count) of \(group.topics.count) on").font(.caption).foregroundStyle(.secondary)
                                }
                            } icon: { Image(systemName: group.symbol).foregroundStyle(Palette.accent) }
                        }
                    }
                }.listRowBackground(Palette.card)
                Section {
                    HStack {
                        Label("YouTube", systemImage: "play.rectangle.fill")
                        Spacer()
                        if connecting { ProgressView() }
                        else if store.connected {
                            Label("Connected", systemImage: "checkmark.circle.fill").font(.subheadline).foregroundStyle(Palette.accent)
                        } else {
                            Button("Connect") {
                                connecting = true
                                showFeed()
                                Task { await store.connectYouTube(); connecting = false }
                            }.buttonStyle(.borderedProminent).foregroundStyle(.black)
                        }
                    }
                    ForEach(["Instagram", "TikTok"], id: \.self) { name in
                        HStack {
                            Label(name, systemImage: name == "TikTok" ? "music.note" : "camera")
                            Spacer()
                            Button("Connect") { unavailable = name }.buttonStyle(.bordered)
                        }
                    }
                    if store.connected {
                        Button("Disconnect YouTube", role: .destructive) { store.disconnect() }
                    }
                } header: { Text("Connections") }
                footer: { Text("YouTube fills your feed from \(Source.all.count) hand-picked channels. No sign-in needed.") }
                .listRowBackground(Palette.card)
                Section {
                    Picker("Usefulness filter", selection: $store.strictness) {
                        ForEach(Strictness.allCases) { Text($0.title).tag($0) }
                    }.onChange(of: store.strictness) { _, _ in store.persist() }
                    LabeledContent("On-device AI", value: OnDeviceJudge.status)
                    Button("Reset what it has learned", role: .destructive) { store.resetLearning() }
                } header: { Text("What counts as useful") }
                footer: {
                    Text("Educational and creative videos score higher; clickbait scores lower. Scores come from the title and description, not from watching the video. Likes and “Not for me” change what comes next.")
                }.listRowBackground(Palette.card)
                Section {
                    Toggle("Play as I swipe", isOn: $store.autoplay)
                        .onChange(of: store.autoplay) { _, _ in store.persist() }
                    Toggle("Subtitles (CC)", isOn: $store.captions)
                        .onChange(of: store.captions) { _, _ in store.persist() }
                    Toggle("Hide watched videos on refresh", isOn: $store.hideWatched)
                        .onChange(of: store.hideWatched) { _, _ in store.persist() }
                } footer: { Text("A video counts as watched when you start playback. Your current video stays on screen until you leave it.") }
                .listRowBackground(Palette.card)
                Section {
                    DisclosureGroup("Search all of YouTube (optional)") {
                        SecureField("YouTube Data API key", text: $apiKey)
                            .textInputAutocapitalization(.never).autocorrectionDisabled()
                        Button(store.hasKey ? "Update key" : "Add key") {
                            let entered = apiKey
                            apiKey = ""
                            Task { await store.addSearchKey(entered) }
                        }.disabled(apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        Link("Create a key in Google Cloud", destination: URL(string: "https://console.cloud.google.com/apis/library/youtube.googleapis.com")!)
                        Text("You don’t need this. With a key, the feed also searches beyond the hand-picked channels once you reach the end. The key stays in this iPhone’s Keychain and is sent only to Google.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }.listRowBackground(Palette.card)
                Section {
                    Link("YouTube Terms of Service", destination: URL(string: "https://www.youtube.com/t/terms")!)
                    Link("Google Privacy Policy", destination: URL(string: "https://policies.google.com/privacy")!)
                    Text("Fikragram 0.7.1 · Personal alpha\nVideos haven’t been fact-checked. Health videos are general information, not medical advice.\nPreferences and saves stay on your device. YouTube receives requests when you discover or play videos. No videos are downloaded.")
                        .font(.footnote).foregroundStyle(.secondary)
                }.listRowBackground(Palette.card)
            }
            .scrollContentBackground(.hidden).background(Palette.background)
            .navigationTitle("Settings")
            .alert("\(unavailable ?? "") can’t be connected yet", isPresented: Binding(get: { unavailable != nil }, set: { if !$0 { unavailable = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(unavailable == "TikTok"
                     ? "TikTok only shares a login’s own videos with apps, not a feed of public ones. YouTube works now."
                     : "Instagram only opens public Reels to business apps it has approved. YouTube works now.")
            }
        }
    }
}
