import SwiftUI

/// Things you didn't choose. Watching here never changes the feed; "Add to my feed" does.
struct ExploreView: View {
    @EnvironmentObject private var store: FeedStore
    let isVisible: Bool
    /// The videos being watched, starting with the one that was tapped.
    @State private var watching: [Video]?
    @State private var shownFor: Key?
    private struct Key: Equatable { let topic: Interest?; let interests: Set<Interest> }
    private struct Trigger: Equatable { let key: Key; let active: Bool }
    private var key: Key { Key(topic: store.exploreTopic, interests: store.interests) }
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6, alignment: .top), count: 3)

    var body: some View {
        ZStack {
            grid
            if let watching {
                VideoPager(videos: watching, isVisible: isVisible) { self.watching = nil }
                    .background(Palette.background)
            }
        }
        .background(Palette.background)
        .task(id: Trigger(key: key, active: isVisible && watching == nil && store.connected)) {
            guard isVisible, watching == nil, store.connected, shownFor != key || store.explore.isEmpty else { return }
            shownFor = key
            // In its own task, so leaving the tab doesn't cancel it halfway.
            await Task { await store.refreshExplore() }.value
        }
    }

    private var grid: some View {
        VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    TopicChip(title: "Surprise me", selected: store.exploreTopic == nil) { store.exploreTopic = nil }
                    ForEach(TopicGroup.allCases.flatMap(\.topics)) { topic in
                        TopicChip(title: topic.title, selected: store.exploreTopic == topic) { store.exploreTopic = topic }
                    }
                }.padding(.horizontal, 14).padding(.vertical, 6)
            }
            if !store.connected {
                Spacer()
                Text("Connect YouTube in Settings to explore.").foregroundStyle(.secondary)
                Spacer()
            } else {
                ScrollView {
                    if store.explore.isEmpty {
                        Group {
                            if store.exploreLoading { ProgressView().controlSize(.large) }
                            else { Text("Nothing found. Pull down to try again.").foregroundStyle(.secondary) }
                        }.frame(maxWidth: .infinity).padding(.top, 180)
                    }
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(store.explore) { video in
                            Button { open(video) } label: { ExploreTile(video: video) }.buttonStyle(.plain)
                                .onAppear {
                                    if video.id == store.explore.last?.id { Task { await store.loadMoreExplore() } }
                                }
                        }
                    }.padding(.horizontal, 8).padding(.top, 4)
                    if store.exploreLoading && !store.explore.isEmpty { ProgressView().padding(20) }
                }
                .refreshable { await Task { await store.refreshExplore() }.value }
                .padding(.bottom, 1)
            }
        }
    }

    /// The tapped video, then more on the same topic, then everything else.
    private func open(_ video: Video) {
        let others = store.explore.filter { $0.id != video.id }
        watching = [video] + others.filter { $0.interest == video.interest } + others.filter { $0.interest != video.interest }
    }
}

struct ExploreTile: View {
    let video: Video
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Color.clear.aspectRatio(9 / 14, contentMode: .fit).overlay {
                AsyncImage(url: video.thumbnail) { image in image.resizable().scaledToFill() }
                    placeholder: { Palette.card }
            }.clipShape(RoundedRectangle(cornerRadius: 8))
            Text(video.interest.title).font(.caption2.weight(.semibold)).foregroundStyle(Palette.accent).lineLimit(1)
            Text(video.title).font(.caption2).foregroundStyle(.white).lineLimit(2, reservesSpace: true).multilineTextAlignment(.leading)
        }.contentShape(Rectangle()).accessibilityElement(children: .combine)
    }
}

/// Full-size videos to swipe through, for a fixed list.
struct VideoPager: View {
    @EnvironmentObject private var store: FeedStore
    @EnvironmentObject private var pool: PlayerPool
    @Environment(\.scenePhase) private var phase
    let videos: [Video]
    let isVisible: Bool
    var close: () -> Void
    @State private var currentID: String?
    @State private var playingID: String?
    private struct Key: Equatable { let id: String?; let on: Bool }

    private var list: [Video] { videos.filter { !store.isRemoved($0) } }
    private var current: Video? { list.first { $0.id == currentID } ?? list.first }
    private var nearby: [String] {
        let ids = list.map(\.id)
        guard isVisible, let index = currentID == nil ? ids.indices.first : ids.firstIndex(where: { $0 == currentID }) else { return [] }
        return [index, index + 1, index - 1].filter { ids.indices.contains($0) }.map { ids[$0] }
    }

    var body: some View {
        let list = self.list
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Button { playingID = nil; close() } label: { Image(systemName: "chevron.left").font(.headline).frame(width: 36, height: 36) }
                    .accessibilityLabel("Back to Explore")
                if let current {
                    Text(current.interest.title).font(.headline).lineLimit(1)
                    Spacer()
                    if store.interests.contains(current.interest) {
                        Label("In your feed", systemImage: "checkmark").font(.footnote).foregroundStyle(.secondary)
                    } else {
                        Button { store.toggleInterest(current.interest); Task { await store.loadMore() } } label: {
                            Label("Add to my feed", systemImage: "plus").font(.footnote.weight(.semibold)).padding(.horizontal, 12).padding(.vertical, 7)
                                .background(Palette.accent, in: Capsule()).foregroundStyle(.black)
                        }.buttonStyle(.plain).accessibilityLabel("Add \(current.interest.title) to my feed")
                    }
                } else { Spacer() }
            }.padding(.horizontal, 12).padding(.vertical, 4)
            ScrollView(.vertical) {
                LazyVStack(spacing: 0) {
                    ForEach(list) { video in
                        VideoCard(video: video, playing: isVisible && playingID == video.id && currentID == video.id,
                                  play: { currentID = video.id; playingID = video.id })
                            .containerRelativeFrame(.vertical)
                            .id(video.id)
                    }
                }.scrollTargetLayout()
            }
            .scrollIndicators(.hidden)
            .scrollTargetBehavior(.paging)
            .padding(.bottom, 1)
            .scrollPosition(id: $currentID)
            .onChange(of: currentID) { _, id in if playingID != id { playingID = nil } }
        }
        .task(id: Key(id: currentID ?? list.first?.id, on: isVisible && store.autoplay)) {
            guard isVisible, store.autoplay, let id = currentID ?? list.first?.id else { return }
            try? await Task.sleep(nanoseconds: 100_000_000)
            guard !Task.isCancelled else { return }
            currentID = id
            playingID = id
        }
        .onChange(of: nearby, initial: true) { old, ids in
            // The current video was removed: move on to the next one, or go back when none is left.
            if ids.isEmpty, isVisible {
                let left = Set(list.map(\.id))
                if left.isEmpty { close() } else if let gone = currentID, !left.contains(gone) { currentID = old.dropFirst().first { left.contains($0) } ?? list.first?.id }
                return
            }
            pool.prepare(ids)
            guard let first = ids.first else { return }
            for video in list.drop(while: { $0.id != first }).dropFirst().prefix(4) { URLSession.shared.dataTask(with: video.fullImage).resume() }
        }
        .onChange(of: isVisible) { _, visible in if !visible { playingID = nil } }
        .onChange(of: phase) { _, now in if now == .active, isVisible { pool.resumeAfterLeaving() } }
    }
}
