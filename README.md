# Fikragram

**Get your spark back.**

A native iPhone app for automatically discovering short videos about science, drawing, photography, making, technology, nature, languages, and design.

## Personal alpha: 0.3.1

- Dark interface with green accents, a vertically paged feed, Explore, Saved, and preferences.
- Automatic YouTube topic searches and continuation pages. No user-submitted links required.
- Validate each candidate's duration (1–180 seconds), embedding availability, live status, and category; omit the music category.
- Deduplicate candidates and exclude videos you mark as not for you. Likes and dislikes adjust creators, topics and title words, which changes what comes next.
- Score each video for usefulness (educational or creative) and drop low scorers. Word rules run on every phone; on iOS 26 with Apple Intelligence, the on-device model also reads the title and description. Neither watches the video.
- Save videos locally. Optionally omit previously played videos when refreshing.
- Use YouTube's official player. No video downloads, altered players, overlays on the player, or background playback.
- API key stored in the device Keychain; preferences and cached metadata stay on the device. Cached provider metadata expires after 28 days.
- GitHub Actions compiles/tests the Swift core and discovery service, then creates an ad-hoc-signed IPA for AltStore to re-sign.

## Connect

Open **Settings → Connections** (or the feed itself) and tap **Connect** next to YouTube. The feed fills from the public Shorts feeds of the hand-picked channels in `Core/Sources.swift`. No account, key or quota is involved.

Optional: **Search all of YouTube** in Settings accepts a personal YouTube Data API v3 key, which adds topic search after the channel feeds run out. Never commit a key.

Instagram and TikTok have Connect buttons that explain why they can't be connected yet.

## Current limits

- **YouTube only** is implemented. Instagram and TikTok are labeled Planned; there are no fake results or simulated source integrations.
- The YouTube API does not provide a reliable public Shorts-only flag. This alpha finds short videos, including Shorts, and validates their actual duration. It can also include short horizontal videos.
- Usefulness scoring reads text only; it is not video understanding or fact-checking. Good educational quality cannot be guaranteed by titles, categories, duration, and search alone.
- The video on screen starts by itself after a swipe settles (switch off in Settings). Up to three official players are reused: current, next and previous. Only the visible one plays; the others are cued without playing.
- Watched means playback started, not that the whole video was completed. Watched content is removed on refresh to avoid removing the video while it is being watched.
- Saves contain local provider metadata and expire after 28 days along with the catalog. Refreshable long-term saved references are future work.
- API quotas, video removals, regional restrictions, and disabled embedding can interrupt playback/discovery. The app offers an Open on YouTube link.
- Explore uses symbol tiles in this first build. The earlier visual concept was a design direction, not a screenshot of a completed app.

## Build

Requirements: macOS with Xcode supporting iOS 17+, no third-party Swift dependencies.

```sh
swiftc -swift-version 5 Core/Video.swift Core/Usefulness.swift Core/Sources.swift Fikragram/YouTubeService.swift Tests/Runner.swift -o /tmp/fikragram-checks
/tmp/fikragram-checks
bash scripts/build-ipa.sh
```

Or push to `main`, then open [Actions](https://github.com/AzmiHaider92/Fikragram/actions). Download the **Fikragram-iPhone** artifact from the successful build. It contains `Fikragram.ipa`.

The icon is the first frame of the supplied artwork, redrawn at 1024 px.

## Install from Windows

Use the same AltServer / AltStore Classic setup as Vocalima:

1. Download and unzip **Fikragram-iPhone**. Put `Fikragram.ipa` in iPhone Files.
2. Keep AltServer running on Windows and connect your trusted iPhone.
3. In AltStore, open **My Apps → +**, select the IPA, and let AltStore sign it.
4. Refresh before the free-account signing period expires, as with Vocalima. Free accounts also limit active sideloaded apps; check whether AltStore plus Vocalima leaves space for Fikragram on your account.

The build's ad-hoc signature alone does not authorize device installation. AltStore performs the actual Apple-account signing.

## Structure

| Location | Purpose |
| --- | --- |
| `Core/Video.swift` | Models, duration parsing, eligibility, duplicate handling, cache expiry |
| `Core/Usefulness.swift` | Word-rule score, learned taste, ranking |
| `Core/Sources.swift` | Hand-picked channels and their public Shorts feeds |
| `Fikragram/OnDeviceJudge.swift` | Apple on-device model verdicts |
| `Fikragram/YouTubeService.swift` | Official search and video metadata requests |
| `Fikragram/FeedStore.swift` | Discovery pagination, preferences, saves and cache |
| `Fikragram/YouTubePlayer.swift` | Official player in WKWebView, installed bundle-ID referrer |
| `Fikragram/RootView.swift` | Feed, Explore and Saved |
| `Fikragram/SettingsView.swift` | Interests, key connection and source status |
| `Tests/Runner.swift` | Deterministic core and mocked HTTP integration checks |

## Development sequence

1. Compile and install this personal alpha; connect the API key and validate playback/discovery on the actual iPhone.
2. Improve educational relevance and source diversity using permitted metadata and explicit feedback.
3. Validate Instagram account discovery, permissions, and embedded playback before adding it.
4. Validate a sustainable automatic TikTok discovery route separately; its Display API is not general public topic search.

## Platform references

- [YouTube search API](https://developers.google.com/youtube/v3/docs/search/list)
- [YouTube player API](https://developers.google.com/youtube/iframe_api_reference)
- [Player and referrer requirements](https://developers.google.com/youtube/terms/required-minimum-functionality)
- [YouTube developer policies](https://developers.google.com/youtube/terms/developer-policies)
- [YouTube Terms of Service](https://www.youtube.com/t/terms)
- [Google Privacy Policy](https://policies.google.com/privacy)

No analytics SDK or developer-operated server is included. Google receives API requests, chosen search topics and normal network information during discovery, and its player may use storage/cookies under Google's policies. Local saved items and feedback are not uploaded by Fikragram. Clearing app data/removing the key in settings handles this alpha's local state; iOS Keychain entries should be removed through Disconnect before deleting the app.
