import SwiftUI

struct RootView: View {
    @EnvironmentObject private var store: FeedStore
    @State private var tab = UserDefaults.standard.integer(forKey: "startTab")
    @State private var preferences = false
    var body: some View {
        TabView(selection: $tab) {
            FeedView(isVisible: tab == 0 && !preferences)
                .tabItem { Label("Feed", systemImage: "play.rectangle") }.tag(0)
            ExploreView { interest in store.topic = interest; tab = 0 }
                .tabItem { Label("Explore", systemImage: "sparkle.magnifyingglass") }.tag(1)
            SavedView(isVisible: tab == 2 && !preferences)
                .tabItem { Label("Saved", systemImage: "bookmark") }.tag(2)
            PreferencesView().tabItem { Label("You", systemImage: "person.crop.circle") }.tag(3)
        }
        .toolbarBackground(Palette.background, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .sheet(isPresented: $preferences) { PreferencesView() }
        .onAppear { if !store.connected { preferences = true } }
        .task { if store.connected && store.videos.isEmpty { await store.loadMore() } }
    }
}

struct FeedView: View {
    @EnvironmentObject private var store: FeedStore
    let isVisible: Bool
    @State private var currentID: String?
    @State private var playingID: String?
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Label("Fikragram", systemImage: "sun.max.fill").font(.system(size: 26, weight: .bold, design: .rounded))
                Spacer()
                if store.loading || store.judging { ProgressView().accessibilityLabel("Checking videos") }
                Button { Task { playingID = nil; await store.refresh(); currentID = store.visible.first?.id } } label: { Image(systemName: "arrow.clockwise") }
                    .accessibilityLabel("Refresh feed").padding(.leading, 12)
            }.padding(.horizontal, 22).padding(.top, 12).padding(.bottom, 10)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 9) {
                    TopicChip(title: "For you", selected: store.topic == nil) { store.topic = nil }
                    ForEach(Interest.allCases.filter { store.interests.contains($0) }) { interest in
                        TopicChip(title: interest.title, selected: store.topic == interest) { store.topic = interest }
                    }
                }.padding(.horizontal, 22).padding(.bottom, 12)
            }
            if store.visible.isEmpty {
                Spacer()
                VStack(spacing: 16) {
                    Image(systemName: "sun.max").font(.system(size: 54, weight: .ultraLight)).foregroundStyle(Palette.yellow)
                    Text(store.connected ? "A little curiosity goes a long way." : "Get your spark back.")
                        .font(.title2.bold()).multilineTextAlignment(.center)
                    Text(store.message ?? (store.connected ? "We’re finding short videos for your interests." : "Choose your interests and connect YouTube in You to start your automatic feed."))
                        .foregroundStyle(.secondary).multilineTextAlignment(.center)
                    if store.loading { ProgressView() }
                    else if store.connected {
                        Button("Find videos") { Task { await store.loadMore() } }.buttonStyle(.borderedProminent).foregroundStyle(.black)
                    }
                }.padding(30)
                Spacer()
            } else {
                ScrollView(.vertical) {
                    LazyVStack(spacing: 0) {
                        ForEach(store.visible) { video in
                            VideoCard(video: video, playing: isVisible && playingID == video.id && currentID == video.id,
                                      play: { playingID = video.id; currentID = video.id })
                                .containerRelativeFrame(.vertical)
                                .id(video.id)
                                .onAppear { store.didShow(video) }
                        }
                        VStack(spacing: 12) {
                            if store.loading { ProgressView("Finding more…") }
                            else {
                                Text(store.message ?? (store.hasMore ? "Ready for another discovery?" : "You’re caught up for now."))
                                    .foregroundStyle(.secondary).multilineTextAlignment(.center)
                                Button(store.hasMore ? "Find more" : "Refresh discoveries") {
                                    Task { if store.hasMore { await store.loadMore() } else { await store.refresh() } }
                                }.buttonStyle(.bordered)
                            }
                        }.padding(25).frame(maxWidth: .infinity).containerRelativeFrame(.vertical).id("feed-end")
                    }.scrollTargetLayout()
                }
                .scrollIndicators(.hidden)
                .scrollTargetBehavior(.paging)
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
        .background(Palette.background)
        .onChange(of: isVisible) { _, visible in if !visible { playingID = nil } }
        .onChange(of: store.topic) { _, _ in currentID = nil; playingID = nil }
    }
}

struct VideoCard: View {
    @EnvironmentObject private var store: FeedStore
    let video: Video
    let playing: Bool
    var play: () -> Void
    @State private var playerError: String?
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            GeometryReader { geometry in
                if playing {
                    YouTubePlayer(videoID: video.id, onStarted: { store.didWatch(video) }, onFailure: { playerError = $0 })
                        .frame(width: geometry.size.width, height: geometry.size.height)
                } else {
                    Button(action: play) {
                        ZStack {
                            Rectangle().fill(Palette.card)
                            AsyncImage(url: video.thumbnail) { image in image.resizable().scaledToFit() }
                                placeholder: { Image(systemName: video.interest.symbol).font(.system(size: 65)).foregroundStyle(.secondary) }
                            Image(systemName: "play.circle.fill").font(.system(size: 58)).symbolRenderingMode(.palette)
                                .foregroundStyle(.black, Palette.yellow)
                        }
                    }.buttonStyle(.plain).accessibilityLabel("Play \(video.title)")
                }
            }.frame(minHeight: 210).layoutPriority(1)
            if let playerError {
                Text(playerError).font(.caption).foregroundStyle(.secondary)
            }
            HStack {
                Label("YouTube", systemImage: "play.rectangle.fill").font(.caption.bold()).foregroundStyle(.secondary)
                Text("· \(video.interest.title) · \(video.duration) · Useful \(video.score)").font(.caption).foregroundStyle(.secondary)
                Spacer()
                Link(destination: video.watchURL) { Image(systemName: "arrow.up.right") }.accessibilityLabel("Open on YouTube")
            }
            Text(video.title).font(.title3.bold()).lineLimit(2)
            if let takeaway = video.takeaway, !takeaway.isEmpty {
                Label(takeaway, systemImage: "sparkles").font(.subheadline).foregroundStyle(Palette.yellow).lineLimit(2)
            }
            Text(video.creator).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
            HStack(spacing: 24) {
                Button { store.toggleLike(video) } label: {
                    Label("More like this", systemImage: store.liked.contains(video.id) ? "heart.fill" : "heart")
                }.accessibilityLabel("More like this")
                Spacer(minLength: 0)
                Button { store.toggleSaved(video) } label: {
                    Image(systemName: store.saved.contains(where: { $0.id == video.id }) ? "bookmark.fill" : "bookmark")
                }.accessibilityLabel("Save video")
                Menu {
                    Button("Not for me", systemImage: "hand.thumbsdown") { store.hide(video) }
                    Button("Hide this creator", systemImage: "person.slash") { store.block(video) }
                    ShareLink(item: video.watchURL)
                } label: { Image(systemName: "ellipsis") }.accessibilityLabel("Video options")
            }.font(.subheadline).padding(.vertical, 8)
        }.padding(.horizontal, 22).padding(.top, 4).padding(.bottom, 16)
    }
}

struct TopicChip: View {
    let title: String
    let selected: Bool
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title).font(.subheadline.weight(.medium)).padding(.horizontal, 17).padding(.vertical, 10)
                .background(selected ? Palette.yellow : Palette.card, in: Capsule())
                .foregroundStyle(selected ? .black : .white)
        }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct ExploreView: View {
    @EnvironmentObject private var store: FeedStore
    var select: (Interest) -> Void
    private let columns = [GridItem(.flexible()), GridItem(.flexible())]
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Text("Follow your curiosity.").font(.title3).foregroundStyle(.secondary)
                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(Interest.allCases) { interest in
                            Button {
                                if !store.interests.contains(interest) { store.toggleInterest(interest) }
                                select(interest)
                                Task { await store.loadMore() }
                            } label: {
                                VStack(alignment: .leading, spacing: 24) {
                                    Image(systemName: interest.symbol).font(.system(size: 38, weight: .light)).foregroundStyle(Palette.yellow)
                                    Text(interest.title).font(.headline).foregroundStyle(.white)
                                }.frame(maxWidth: .infinity, alignment: .leading).padding(22)
                                    .background(Palette.card, in: RoundedRectangle(cornerRadius: 24))
                            }.buttonStyle(.plain)
                        }
                    }
                    Text("Discoveries are selected by topic and duration. They haven’t been fact-checked.")
                        .font(.footnote).foregroundStyle(.secondary)
                }.padding(22)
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
                                Image(systemName: video.interest.symbol).foregroundStyle(Palette.yellow).frame(width: 34)
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(video.title).foregroundStyle(.primary).lineLimit(2)
                                    Text("\(video.creator) · \(video.duration)").font(.caption).foregroundStyle(.secondary)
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
