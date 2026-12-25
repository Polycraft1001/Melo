<div align="center">

<img src="icon.png" width="128" alt="Melo icon: a sliced melon with a play symbol">

# Melo

**The iPhone music player that completely changes its look to match your mood.**

Search and play straight from YouTube and YouTube Music, with 18 full themes, live radio, offline mode, widgets and playlist import.

[![Version](https://img.shields.io/github/v/release/toussaintrgn/Melo?label=version&color=3E8F63)](https://github.com/toussaintrgn/Melo/releases/latest)
![iOS 17+](https://img.shields.io/badge/iOS-17%2B-black?logo=apple)
![SwiftUI](https://img.shields.io/badge/SwiftUI-Swift%205-F05138?logo=swift&logoColor=white)
[![MIT License](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

[Install](#install) · [Themes](#themes) · [Features](#features) · [Development](#development) · [Technical documentation (French)](docs/DEVELOPPEMENT.md)

</div>

> [!IMPORTANT]
> Personal project, not affiliated with YouTube, YouTube Music or Google. All content belongs to its respective owners. Melo does not use an official API and is not distributed on the App Store.

## Themes

Each theme changes the colors, shapes, typeface, background, full player, seek bar and widget colors. The 8 original themes also have their own app icon.

### Original themes

| | Theme | Mood | Full player | Seek bar |
|:-:|---|---|---|---|
| <img src="Melo/Resources/Assets.xcassets/IconPreviewVinyl.imageset/IconPreviewVinyl.png" width="56" alt=""> | **Vinyl** | warm wood and amber | spinning record and its tonearm | groove and slider |
| <img src="Melo/Resources/Assets.xcassets/IconPreviewPoster.imageset/IconPreviewPoster.png" width="56" alt=""> | **Poster** | ink and paper | tilted cover, hard shadow | ink bar |
| <img src="Melo/Resources/Assets.xcassets/IconPreviewArcade.imageset/IconPreviewArcade.png" width="56" alt=""> | **Arcade** | neon and pixels | screen with scan lines | LED segments |
| <img src="Melo/Resources/Assets.xcassets/IconPreviewAurora.imageset/IconPreviewAurora.png" width="56" alt=""> | **Aurora** | glass and light | cover with a colored halo | wave |
| <img src="Melo/Resources/Assets.xcassets/IconPreviewHardtekk.imageset/IconPreviewHardtekk.png" width="56" alt=""> | **Hardtekk** | black and white marble, giant letters, touches of red | black and white cover in front of the giant title | wave made of print dots |
| <img src="Melo/Resources/Assets.xcassets/IconPreviewWhitegirl.imageset/IconPreviewWhitegirl.png" width="56" alt=""> | **White Girl Music** | 2000s pop star, hot pink and rhinestones | spinning iridescent CD, rhinestone frame and bow | lip gloss tube |
| <img src="Melo/Resources/Assets.xcassets/IconPreviewDisco.imageset/IconPreviewDisco.png" width="56" alt=""> | **Disco** | plum night and gold | spinning mirror ball | dance floor lights |
| <img src="Melo/Resources/Assets.xcassets/IconPreviewLofi.imageset/IconPreviewLofi.png" width="56" alt=""> | **Lo-fi** | rainy evening, sage green | cassette and its reels | magnetic tape |

### Signature themes

Ten illustrated scenes, with a giant title that follows the kicks when the visualizer is on.

| Theme | Mood | Full player |
|---|---|---|
| **Acid** | neon yellow and pink | spinning smiley and liquid waves |
| **Drift** | phonk and purple night | tail light trails |
| **Warehouse** | concrete and construction yellow | green lasers and hazard tape |
| **Vaporwave** | retro pink and cyan | sliced sun and scrolling grid |
| **Metal** | black, chrome and fire | chrome title, spikes and embers |
| **Glitch** | broken signal, yellow and cyan | split title and cover |
| **Manga** | black ink, white and red | speed lines and speech bubble |
| **Sixties jazz** | midnight blue, cream and orange | blue cover and large color bars |
| **Cathedral** | stained glass and gold | spinning rose window, cover in a gothic arch |
| **Woodblock** | paper, blue and red | red sun and Japanese waves |

Long-press a signature theme's card to make an editable copy.

You choose a theme on first launch, and can change it later in **Settings > Theme**. You can also create your own themes and share them as a file, link or QR code (see [the theme guide](docs/THEMES.md), in French), or install some from the [gallery](themes/README.md).

## Features

### Home and discovery

- First launch in 3 steps: choose a theme, import a playlist, play a song
- "Resume" card with the last song played, and shortcuts to your liked songs, playlists and recent songs
- "For you", "Your mixes" and "Artists to discover", based on your plays, likes and playlists
- "Because you listen to…", your artists, your essentials and your recent plays
- Shuffled artist mix with a long press
- Pull down to refresh

### Search

- Suggestions as you type, and recent searches
- Filters: all, songs, videos, artists, albums, playlists
- 12 genres and moods to browse
- Artist pages: popular songs, albums, singles, videos, similar artists and bio
- Album and playlist pages you can play, add to the queue or save to one of your playlists

### Live radio

- Stations from around the world with [Radio Browser](https://www.radio-browser.info), by country, genre or name
- Favorite stations, and genres suggested to match the theme
- Player designed for live streams, with a sleep timer

### Playback

- Background playback, with controls on the lock screen, in Control Center and on headphones
- Shuffle, repeat queue or song, AirPlay
- Queue: "Play next", add to the end, drag and drop to reorder, remove, and jump straight to a song
- Radio based on a song
- Full-screen synced lyrics (LRCLIB): tap a line to jump to it; plain text when no synced version exists
- Sleep timer: preset durations, custom duration or end of song
- Playback speed from 0.5× to 2×
- Fade between songs, adjustable from 0 to 12 s, with or without overlap
- Volume normalization, including offline
- Next song preloading, and automatic skip when a song is unavailable
- Gestures: swipe the cover to change songs, swipe down to close the player
- Share a song's YouTube Music link

### Sound and visualizer

- 5-band equalizer, for streaming and for your imported files
- Booster: more kick and more power, with a button in the full player
- Visualizer drawn to match the theme, and a landscape rave mode
- No effect on live radio or on songs longer than 2 hours. A downloaded song needs a connection to use these effects, unless its audio file is already cached

### Library and playlists

- Liked songs, with a filter
- History grouped by day, which you can clear song by song or all at once
- Playlists: create, rename, delete, reorder, and add songs from any list
- Search within a playlist, sort by title, artist, duration or recently added
- Duplicate removal
- Export as text, CSV or YouTube links
- Playback of your own audio files (MP3, M4A, FLAC)
- Blind test based on your playlists: one clip, 4 answers

### My server

- Connect to your **Navidrome** (or Subsonic-compatible) or **Jellyfin** server in **Library > My server**
- Playlists, recent albums and search across your collection
- Songs you can like and mix with YouTube Music songs in your playlists
- Login token kept in the iPhone keychain, never your password
- Outside your local network, the server must use `https`. Its songs cannot be downloaded for offline use

### Offline

- Download a whole playlist or just the missing songs, including in the background
- Local copy played first, with an icon on downloaded songs
- Delete a playlist's downloads in one go

### Playlist import

| Source | What is supported |
|---|---|
| YouTube, YouTube Music | public or unlisted playlists |
| Spotify | public playlists and albums |
| Deezer | public playlists, including short links |
| Apple Music | publicly shared playlists and albums |
| SoundCloud | public playlists |
| Text or CSV | one song per line (`Artist - Title`), or a CSV export such as Exportify's |

- Preview before saving: uncheck songs or replace a match by hand
- Create a playlist or add to an existing one, without duplicates
- Sync with the original playlist, which only adds new songs
- Remembered matches for faster re-imports
- Notification when finished if the app is in the background

### Listening recap

- Over 7 days, 30 days, the year or all time
- Top 5 songs and artists, estimated listening time, number of plays, songs and artists
- Plays by hour, favorite hour and longest streak of days
- Year in review as animated pages, shareable as a picture
- Calculated on the iPhone from your history
- Plays sent to ListenBrainz, if you connect your account

### Widgets and system

- "Now playing" widget in small, medium and large sizes, and on the lock screen
- "Recently played" widget: tap a song to play it again
- Live Activity and Dynamic Island with cover, progress and controls
- Native Liquid Glass from iOS 26.1
- Interface in French and English, depending on the iPhone's language

### Customization

On top of the 18 themes and your own, in **Settings**:

- 9 app icons, which can follow the theme
- Light, dark or automatic mode
- Accent color: from the theme, from the current cover, or one of 10 fixed colors

In **Settings > Advanced**:

- Player background: theme, blurred cover, gradient or plain
- Floating or docked mini player (before iOS 26.1), cover shape and list density
- Moving backgrounds (rain, reflections, halos, lasers, embers…) and haptic feedback, both of which can be turned off

## Install

You need an iPhone running iOS 17 or later and [SideStore](https://sidestore.io) or AltStore.

1. In SideStore, open **Sources**, then tap **+**.
2. Paste this address:

   ```text
   https://raw.githubusercontent.com/toussaintrgn/Melo/main/source.json
   ```

3. Install **Melo** from the source. The app is signed with your own Apple ID.

You can also download `Melo.ipa` from the [latest release](https://github.com/toussaintrgn/Melo/releases/latest).

## Development

You need a Mac with Xcode and [XcodeGen](https://github.com/yonaskolb/XcodeGen). The Xcode project is generated from `project.yml` and is not tracked by Git.

```sh
git clone https://github.com/toussaintrgn/Melo.git
cd Melo
brew install xcodegen
xcodegen generate
open Melo.xcodeproj
```

To run the app on your iPhone, replace `DEVELOPMENT_TEAM` in `project.yml` with your own team.

| Folder | Contents |
|---|---|
| `Melo/` | the app: models, services, views |
| `MeloWidgets/` | widgets and Live Activity |
| `Shared/` | code shared by the app and the widgets |
| `MeloTests/` | tests (Swift Testing) |
| `themes/` | theme gallery read by the app |
| `scripts/` | IPA and icon generation |

The architecture, tests, release process and known pitfalls are described in the [technical documentation](docs/DEVELOPPEMENT.md). Radio, the blind test, the gallery, ListenBrainz, the equalizer and the visualizer have [their own page](docs/EXTRAS.md), and so does [the theme artwork](docs/VISUELS.md). These pages are in French.

## Contributing

Ideas and bug reports are welcome in the [issues](https://github.com/toussaintrgn/Melo/issues). For a bug, include your iPhone model, your iOS version and your Melo version. To submit a theme, follow [this guide](themes/README.md).

Commits are small, written in French and prefixed: `feat:`, `fix:`, `perf:`, `docs:`.

## License

Melo's code is released under the [MIT License](LICENSE).
