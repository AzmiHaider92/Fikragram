import SwiftUI

struct PreferencesView: View {
    @EnvironmentObject private var store: FeedStore
    @Environment(\.dismiss) private var dismiss
    @State private var apiKey = ""
    @State private var connecting = false
    @State private var interestsAtOpen: Set<Interest>?
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        Image(systemName: "sun.max.fill").font(.largeTitle).foregroundStyle(Palette.yellow)
                        Text("Get your spark back.").font(.title2.bold())
                        Text("Make room for things that leave you curious.").foregroundStyle(.secondary)
                    }.padding(.vertical, 10)
                }.listRowBackground(Palette.card)
                Section("Your interests") {
                    ForEach(Interest.allCases) { interest in
                        Button { store.toggleInterest(interest) } label: {
                            HStack {
                                Label(interest.title, systemImage: interest.symbol).foregroundStyle(.primary)
                                Spacer()
                                if store.interests.contains(interest) { Image(systemName: "checkmark.circle.fill") }
                            }
                        }
                    }
                }.listRowBackground(Palette.card)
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
                    Toggle("Hide watched videos on refresh", isOn: $store.hideWatched)
                        .onChange(of: store.hideWatched) { _, _ in store.persist() }
                } footer: { Text("A video counts as watched when you start playback. Your current video stays on screen until you leave it.") }
                .listRowBackground(Palette.card)
                Section {
                    LabeledContent("YouTube", value: store.connectionLabel)
                    SecureField("YouTube Data API key", text: $apiKey)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                        .accessibilityIdentifier("youtube-api-key")
                    Button {
                        connecting = true
                        Task {
                            await store.connect(apiKey)
                            apiKey = ""
                            connecting = false
                            if store.message == nil && store.connected { dismiss() }
                        }
                    } label: {
                        HStack { Text(store.connected ? "Update key & refresh" : "Connect & find videos"); Spacer(); if connecting { ProgressView() } }
                    }.disabled(connecting || apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    if store.connected {
                        Button("Disconnect YouTube", role: .destructive) { store.disconnect() }
                    }
                    Link("Create a key in Google Cloud", destination: URL(string: "https://console.cloud.google.com/apis/library/youtube.googleapis.com")!)
                    if let message = store.message { Text(message).font(.footnote).foregroundStyle(.secondary) }
                } header: { Text("Automatic discovery") }
                footer: {
                    Text("Enable YouTube Data API v3 in your Google Cloud project, then create an API key. The key stays in this iPhone’s Keychain and is sent only to Google. Searches use your project’s daily quota. No YouTube sign-in is required.")
                }.listRowBackground(Palette.card)
                Section("More sources") {
                    LabeledContent("Instagram Reels", value: "Planned")
                    LabeledContent("TikTok", value: "Planned")
                }.listRowBackground(Palette.card)
                Section {
                    Link("YouTube Terms of Service", destination: URL(string: "https://www.youtube.com/t/terms")!)
                    Link("Google Privacy Policy", destination: URL(string: "https://policies.google.com/privacy")!)
                    Text("Fikragram 0.2 · Personal alpha\nPreferences and saves stay on your device. YouTube receives requests when you discover or play videos. No videos are downloaded.")
                        .font(.footnote).foregroundStyle(.secondary)
                }.listRowBackground(Palette.card)
            }
            .scrollContentBackground(.hidden).background(Palette.background)
            .navigationTitle("Make it yours")
            .onAppear { interestsAtOpen = store.interests }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        store.persist()
                        dismiss()
                        // Refreshing spends search quota, so only do it when the topics changed.
                        if store.connected, interestsAtOpen != store.interests { Task { await store.refresh() } }
                        interestsAtOpen = store.interests
                    }
                }
            }
        }
    }
}
