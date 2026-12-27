import SwiftUI

struct RootView: View {
    @EnvironmentObject private var store: FeedStore
    @Environment(\.scenePhase) private var phase
    @StateObject private var pool = PlayerPool()
    @State private var tab = UserDefaults.standard.integer(forKey: "startTab")
    var body: some View {
        TabView(selection: $tab) {
            FeedView(isVisible: tab == 0, openSettings: { tab = 3 })
                .tabItem { Label("Feed", systemImage: "play.rectangle") }.tag(0)
            ExploreView { interest in store.topic = interest; tab = 0 }
                .tabItem { Label("Explore", systemImage: "sparkle.magnifyingglass") }.tag(1)
            SavedView(isVisible: tab == 2)
                .tabItem { Label("Saved", systemImage: "bookmark") }.tag(2)
            SettingsView(showFeed: { store.topic = nil; store.group = nil; tab = 0 })
                .tabItem { Label("Settings", systemImage: "gearshape") }.tag(3)
        }
        .toolbarBackground(Palette.background, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        // Waiting players sit behind the opaque screens at full size, ready to be shown.
        .background(PlayerParking(pool: pool).accessibilityHidden(true))
        .environmentObject(pool)
        .onAppear { let store = self.store; pool.onBlocked = { [weak store] id in store?.skipUnplayable(id) } }
        .onChange(of: store.captions, initial: true) { _, on in pool.captions = on }
        .onChange(of: phase) { _, phase in if phase == .background { store.saveNow() } }
        .task { await store.start() }
    }
}

/// The app icon's artwork, used inside the app.
struct Logo: View {
    let size: CGFloat
    var body: some View {
        Image("Logo").resizable().frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: size * 0.23, style: .continuous)).accessibilityHidden(true)
    }
}

/// Changes whenever a different video should start by itself.
private struct AutoplayKey: Equatable { let id: String?; let on: Bool }

struct FeedView: View {
    @EnvironmentObject private var store: FeedStore
    @EnvironmentObject private var pool: PlayerPool
    let isVisible: Bool
    var openSettings: () -> Void
    @State private var currentID: String?
    @State private var playingID: String?
    @Environment(\.scenePhase) private var phase
    @State private var leftAt: Date?
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Logo(size: 30)
                if store.connected {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            TopicChip(title: "For you", selected: store.topic == nil && store.group == nil) { store.topic = nil; store.group = nil }
                            // A topic picked in Explore. Tap it to go back to everything.
                            if let topic = store.topic { TopicChip(title: topic.title + "  ✕", selected: true) { store.topic = nil } }
                            ForEach(TopicGroup.allCases.filter { !store.interests.isDisjoint(with: $0.topics) }) { group in
                                TopicChip(title: group.title, selected: store.topic == nil && store.group == group) { store.topic = nil; store.group = group }
                            }
                        }
                    }
                    if store.loading { ProgressView() }
                } else {
                    Text("Fikragram").font(.system(size: 22, weight: .bold, design: .rounded))
                    Spacer()
                }
            }.padding(.horizontal, 14).padding(.vertical, 6)
            if store.connected { connectedFeed } else { notConnected }
        }
        .background(Palette.background)
        .task(id: AutoplayKey(id: currentID ?? store.visible.first?.id, on: isVisible && store.autoplay && store.connected)) {
            guard isVisible, store.autoplay, store.connected, let id = currentID ?? store.visible.first?.id, id != "feed-end" else { return }
            // Wait for the swipe to settle, so passing a video doesn't start it.
            try? await Task.sleep(nanoseconds: 100_000_000)
            guard !Task.isCancelled else { return }
            currentID = id
            playingID = id
        }
        .onChange(of: nearby, initial: true) { old, ids in
            // The current video was removed (blocked, "Not for me" or hidden creator): move on to the next one.
            if ids.isEmpty, isVisible, store.connected, let gone = currentID, gone != "feed-end" {
                let left = Set(store.visible.map(\.id))
                if !left.contains(gone) { currentID = old.dropFirst().first { left.contains($0) } }
                return
            }
            pool.prepare(ids)
            // Fetch the next thumbnails too, so cards never slide in empty.
            guard let current = ids.first else { return }
            for video in store.visible.drop(while: { $0.id != current }).dropFirst().prefix(3) {
                if let url = video.thumbnail { URLSession.shared.dataTask(with: url).resume() }
            }
        }
        #if DEBUG
        .task {
            // Swipes twice for the automated check.
            guard UserDefaults.standard.bool(forKey: "autoConnect") else { return }
            for _ in 0..<2 {
                try? await Task.sleep(nanoseconds: 35_000_000_000)
                if nearby.count > 1 { print("CHECK swipe"); withAnimation { currentID = nearby[1] } }
            }
        }
        #endif
        .onChange(of: isVisible) { _, visible in if !visible { playingID = nil } }
        .onChange(of: phase) { old, now in
            if old == .active { pool.noteLeaving() }
            if now == .background { leftAt = Date() }
            guard now == .active else { return }
            // A quick look elsewhere keeps your place. After two minutes away, the feed starts fresh.
            if let leftAt, Date().timeIntervalSince(leftAt) > 120, store.connected { Task { await refreshFeed() } }
            else if isVisible { pool.resumeAfterLeaving() }
            leftAt = nil
        }
        .onChange(of: store.topic) { _, _ in currentID = nil; playingID = nil }
        .onChange(of: store.group) { _, _ in currentID = nil; playingID = nil }
    }

    private func refreshFeed() async {
        playingID = nil
        await store.refresh()
        currentID = store.visible.first?.id
        if isVisible, store.autoplay { playingID = currentID }
    }

    /// The current video, the next and the previous, in the order players should be readied.
    private var nearby: [String] {
        let ids = store.visible.map(\.id)
        guard store.connected, isVisible, let index = currentID == nil ? ids.indices.first : ids.firstIndex(where: { $0 == currentID }) else { return [] }
        return [index, index + 1, index - 1].filter { ids.indices.contains($0) }.map { ids[$0] }
    }

    private var notConnected: some View {
        VStack(spacing: 18) {
            Spacer()
            Logo(size: 110)
            Text("You’re not connected").font(.title2.bold())
            Text("Connect YouTube and your feed fills with short videos worth your time. No account or key needed.")
                .foregroundStyle(.secondary).multilineTextAlignment(.center)
            Button { Task { await store.connectYouTube() } } label: {
                Label("Connect YouTube", systemImage: "play.rectangle.fill").font(.headline).padding(.horizontal, 14).padding(.vertical, 6)
            }.buttonStyle(.borderedProminent).foregroundStyle(.black)
            Button("See all connections", action: openSettings).font(.subheadline)
            Spacer()
        }.padding(30).frame(maxWidth: .infinity)
    }

    @ViewBuilder private var connectedFeed: some View {
        if store.visible.isEmpty {
            VStack(spacing: 16) {
                Spacer()
                if store.loading {
                    ProgressView().controlSize(.large)
                    Text("Filling your feed…").font(.title3.bold())
                } else {
                    Text(store.message ?? "No videos here yet.").foregroundStyle(.secondary).multilineTextAlignment(.center)
                    Button("Try again") { Task { await store.refresh() } }.buttonStyle(.borderedProminent).foregroundStyle(.black)
                    Button("Settings", action: openSettings).font(.subheadline)
                }
                Spacer()
            }.padding(30).frame(maxWidth: .infinity)
        } else {
            ScrollView(.vertical) {
                LazyVStack(spacing: 0) {
                    ForEach(store.visible) { video in
                        VideoCard(video: video, playing: isVisible && playingID == video.id && currentID == video.id,
                                  play: { currentID = video.id; playingID = video.id })
                            .containerRelativeFrame(.vertical)
                            .id(video.id)
                            .onAppear { store.didShow(video) }
                    }
                    VStack(spacing: 12) {
                        if store.loading { ProgressView("Finding more…") }
                        else {
                            Text(store.message ?? "You’re caught up for now.").foregroundStyle(.secondary).multilineTextAlignment(.center)
                            Button("Check for new videos") {
                                Task { if store.hasMore { await store.loadMore() } else { await refreshFeed() } }
                            }.buttonStyle(.bordered)
                        }
                    }.padding(25).frame(maxWidth: .infinity).containerRelativeFrame(.vertical).id("feed-end")
                }.scrollTargetLayout()
            }
            .scrollIndicators(.hidden)
            .scrollTargetBehavior(.paging)
            // In its own task, so redrawing the feed can't cancel the refresh halfway.
            .refreshable { await Task { await refreshFeed() }.value }
            .tint(Palette.accent)
            // Keeps the scroll area off the tab bar. Touching it lets the next video show through the glass.
            .padding(.bottom, 1)
            .scrollPosition(id: $currentID)
            .onChange(of: currentID) { _, id in
                if playingID != id { playingID = nil }
                let last = store.visible.suffix(3).map(\.id)
                if id == "feed-end" || (id.map { last.contains($0) } ?? false) {
                    Task { await store.loadMore() }
                }
            }
        }
    }
}

struct VideoCard: View {
    @EnvironmentObject private var store: FeedStore
    @EnvironmentObject private var pool: PlayerPool
    let video: Video
    let playing: Bool
    var play: () -> Void
    @State private var playerError: String?
    /// Set while the viewer has the video paused. The progress bar shows only then.
    @State private var paused: PausedAt?
    @State private var details = false
    var body: some View {
        VStack(spacing: 0) {
            GeometryReader { geometry in
                // The thumbnail stays underneath, so there is no blank moment before the player draws.
                ZStack {
                    Color.black
                    Button(action: play) {
                        ZStack {
                            // Shorts thumbnails have wide side bars. Filling a tall frame crops those away.
                            Color.clear.aspectRatio(9 / 16, contentMode: .fit).overlay {
                                AsyncImage(url: video.thumbnail) { image in image.resizable().scaledToFill() }
                                    placeholder: { Image(systemName: video.interest.symbol).font(.system(size: 65)).foregroundStyle(.secondary) }
                            }.clipped()
                            if !playing && !store.autoplay {
                                Image(systemName: "play.circle.fill").font(.system(size: 58)).symbolRenderingMode(.palette)
                                    .foregroundStyle(.black, Palette.accent)
                            }
                        }.frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityLabel("Play \(video.title)")
                    if playing {
                        YouTubePlayer(pool: pool, videoID: video.id,
                                      onStarted: { paused = nil; store.didWatch(video) },
                                      onPaused: { paused = $0 },
                                      onFailure: { playerError = $0 })
                    }
                }
                .frame(width: geometry.size.width, height: geometry.size.height)
                #if DEBUG
                .onAppear { print("CHECK layout video area \(Int(geometry.size.width))x\(Int(geometry.size.height)) of screen \(Int(UIScreen.main.bounds.width))x\(Int(UIScreen.main.bounds.height))") }
                #endif
            }
            // Fixed height, so the video never changes size when the progress bar comes and goes.
            Group {
                if playing, let paused {
                    ProgressScrubber(start: paused) { pool.seek(video.id, to: $0) } resume: { pool.resume(video.id) }
                } else { info }
            }.frame(height: 48).padding(.horizontal, 14)
        }
        .onChange(of: playing) { _, playing in if !playing { paused = nil } }
        .sheet(isPresented: $details) { VideoDetails(video: video) }
    }

    private var info: some View {
        HStack(spacing: 18) {
            Button { details = true } label: {
                VStack(alignment: .leading, spacing: 1) {
                    Text(playerError ?? video.title).font(.footnote.weight(.semibold)).foregroundStyle(.primary)
                    Text("\(video.creator) · YouTube").font(.caption2).foregroundStyle(.secondary)
                }.lineLimit(1).frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityHint("Shows details")
            ShareLink(item: video.watchURL) { Image(systemName: "square.and.arrow.up") }.accessibilityLabel("Share")
            Button { store.toggleSaved(video) } label: {
                Image(systemName: store.saved.contains(where: { $0.id == video.id }) ? "bookmark.fill" : "bookmark")
            }.accessibilityLabel("Save video")
            Menu {
                Button(store.liked.contains(video.id) ? "Undo “More like this”" : "More like this", systemImage: "hand.thumbsup") { store.toggleLike(video) }
                Button(store.captions ? "Turn subtitles off" : "Turn subtitles on", systemImage: "captions.bubble") { store.captions.toggle(); store.persist() }
                Button("Not for me", systemImage: "hand.thumbsdown") { store.hide(video) }
                Button("Hide this creator", systemImage: "person.slash") { store.block(video) }
                Link(destination: video.watchURL) { Label("Open on YouTube", systemImage: "arrow.up.right") }
            } label: { Image(systemName: "ellipsis").frame(width: 24, height: 40) }.accessibilityLabel("Video options")
        }.font(.body)
    }
}

/// Sits below the video, never on top of it.
struct ProgressScrubber: View {
    let start: PausedAt
    var seek: (Double) -> Void
    var resume: () -> Void
    @State private var time: Double = 0
    var body: some View {
        HStack(spacing: 12) {
            Button(action: resume) { Image(systemName: "play.fill") }.accessibilityLabel("Play")
            Text(Self.clock(time)).font(.caption.monospacedDigit())
            Slider(value: $time, in: 0...max(1, start.duration)) { editing in
                if !editing { seek(time); resume() }
            }.accessibilityLabel("Position")
            Text(Self.clock(start.duration)).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
        }.onChange(of: start, initial: true) { _, start in time = min(start.time, max(1, start.duration)) }
    }
    private static func clock(_ seconds: Double) -> String { String(format: "%d:%02d", Int(seconds) / 60, Int(seconds) % 60) }
}

/// The full title and why the video was picked, moved off the feed to leave room for the video.
struct VideoDetails: View {
    let video: Video
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(video.title).font(.headline)
                Text(video.creator).font(.subheadline).foregroundStyle(.secondary)
                if let takeaway = video.takeaway, !takeaway.isEmpty {
                    Label(takeaway, systemImage: "sparkles").font(.subheadline).foregroundStyle(Palette.accent)
                }
                Text([video.interest.title, video.duration, "Useful \(video.score)"].filter { !$0.isEmpty }.joined(separator: " · ")).font(.caption).foregroundStyle(.secondary)
                if let summary = video.summary, !summary.isEmpty { Text(summary).font(.footnote).foregroundStyle(.secondary) }
                Link("Open on YouTube", destination: video.watchURL).font(.subheadline)
            }.frame(maxWidth: .infinity, alignment: .leading).padding(22)
        }.presentationDetents([.height(280), .large]).presentationDragIndicator(.visible)
    }
}

struct TopicChip: View {
    let title: String
    let selected: Bool
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title).font(.footnote.weight(.semibold)).padding(.horizontal, 12).padding(.vertical, 7)
                .background(selected ? Palette.accent : Palette.card, in: Capsule())
                .foregroundStyle(selected ? .black : .white)
        }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct ExploreView: View {
    @EnvironmentObject private var store: FeedStore
    var select: (Interest) -> Void
    private let columns = [GridItem(.flexible(), spacing: 8), GridItem(.flexible())]
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    ForEach(TopicGroup.allCases) { group in
                        VStack(alignment: .leading, spacing: 9) {
                            Label { Text(group.title).font(.headline) } icon: { Image(systemName: group.symbol).foregroundStyle(Palette.accent) }
                            LazyVGrid(columns: columns, spacing: 8) {
                                ForEach(group.topics) { topic in
                                    Button {
                                        if !store.interests.contains(topic) { store.toggleInterest(topic) }
                                        select(topic)
                                        Task { await store.loadMore() }
                                    } label: {
                                        Text(topic.title).font(.subheadline).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.8)
                                            .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 14).padding(.vertical, 13)
                                            .background(Palette.card, in: RoundedRectangle(cornerRadius: 12))
                                    }.buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    Text("Videos are picked by channel, topic and text. They haven’t been fact-checked. Health videos are general information, not medical advice.")
                        .font(.footnote).foregroundStyle(.secondary)
                }.padding(18)
            }.background(Palette.background).navigationTitle("Explore")
        }
    }
}

struct SavedView: View {
    @EnvironmentObject private var store: FeedStore
    let isVisible: Bool
    @State private var selection: Video?
    var body: some View {
        NavigationStack {
            Group {
                if store.saved.isEmpty {
                    ContentUnavailableView("Keep a little inspiration", systemImage: "bookmark", description: Text("Save a video from your feed to find it here."))
                } else {
                    List(store.saved) { video in
                        Button { selection = video } label: {
                            HStack(spacing: 14) {
                                Image(systemName: video.interest.symbol).foregroundStyle(Palette.accent).frame(width: 34)
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(video.title).foregroundStyle(.primary).lineLimit(2)
                                    Text([video.creator, video.duration].filter { !$0.isEmpty }.joined(separator: " · ")).font(.caption).foregroundStyle(.secondary)
                                }
                            }.padding(.vertical, 8)
                        }.swipeActions { Button("Unsave", role: .destructive) { store.toggleSaved(video) } }
                    }.scrollContentBackground(.hidden)
                }
            }.background(Palette.background).navigationTitle("Saved")
                .sheet(item: $selection) { video in
                    VideoCard(video: video, playing: isVisible, play: {}).padding(.top, 26).background(Palette.background)
                }
        }.onChange(of: isVisible) { _, visible in if !visible { selection = nil } }
    }
}
