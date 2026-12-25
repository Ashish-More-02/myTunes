<div align="center">

<img src="assets/myTunes_app_image_final.png" alt="myTunes app icon" width="140" />

# myTunes

### The music player your Mac always deserved.

**Beautiful. Native. Offline. Yours.**

*Point it at a folder. Hit play. That's it.*

![Version](https://img.shields.io/badge/version-3.2.0-f5b041) ![macOS](https://img.shields.io/badge/macOS-13%2B-1f2a44) ![SwiftUI](https://img.shields.io/badge/built%20with-SwiftUI-orange)

<br />

<a href="https://github.com/Ashish-More-02/myTunes/releases/latest">
  <img src="https://img.shields.io/github/v/release/Ashish-More-02/myTunes?label=Download%20for%20macOS&style=for-the-badge&logo=apple&color=f5b041" alt="Download myTunes for macOS" />
</a>

<sub>Free · macOS 13+ · Unzip, drag to Applications, then right-click → Open on first launch</sub>

**[Visit the myTunes website](https://mytunes.ashish02.workers.dev)**

</div>

---

## Why myTunes?

Streaming services watch what you listen to. Cloud players need an account, a subscription, and a stable connection. The default macOS music app has grown into a sprawling store with everything except a focus on **your music**.

**myTunes is the opposite of all that.**

It's a small, fast, beautifully native macOS player built around a simple idea: you already own music. Play it. No login. No network. No tracking. No "Apple ID required." Just a clean window, your folders, and the play button.

If you have a music collection sitting on your disk — albums you bought, mixes you made, podcasts you saved, recordings you produced — myTunes is the shortest distance between that folder and listening to it.

---

## A look inside

### Library view — Blue

<div align="center">
  <img src="assets/screenshots/v2.0.0/ss1.png" alt="myTunes library view with the solid Blue style" width="720" />
</div>

The classic navy-and-amber **Blue** style. A focused layout: the **folder tree** sidebar shows every collection with its song count, the **now playing** header keeps full album artwork front-and-center, and the persistent player bar keeps controls one click away — always.

### Library view — Graphite Glass (new default)

<div align="center">
  <img src="assets/screenshots/v2.0.0/ss2.png" alt="myTunes library view with the Graphite Glass style" width="720" />
</div>

The new default dark style. A frosted graphite finish lets your desktop softly glow through. Same layout, same speed — just the look you want. (Light mode offers **Cream** and **Frost Glass**.)

### Settings — redesigned

<div align="center">
  <img src="assets/screenshots/v2.0.0/ss3.png" alt="myTunes redesigned settings page" width="720" />
</div>

A calm, System Settings-style page with icon badges and grouped rows. Pick Dark or Light and your favorite style, see your music folder, song and folder counts, toggle auto-detect of new files, and rescan on demand. No nested menus. No hidden preferences. No surprises.

---

## What makes it the best in its niche

| | myTunes | Default Music app | Streaming apps |
|---|:---:|:---:|:---:|
| Plays **your** files | Yes | Sort of | No |
| Works **offline** | Always | Sometimes | No |
| Account / login required | No | Yes | Yes |
| Network calls / telemetry | None | Many | Constant |
| Folders become playlists automatically | Yes | No | N/A |
| Native SwiftUI for macOS | Yes | Yes | Usually no (Electron) |
| Spacebar = play/pause | Yes | No | Varies |
| App size | Tiny | Hundreds of MB | Hundreds of MB |
| Cost | Free | "Free" | Subscription |

myTunes wins by **not trying to be everything**. It is a player, and only a player. That focus is why it loads instantly, looks gorgeous, and never gets in your way.

---

## Features at a glance

- **Folders become playlists, automatically.** Every subfolder inside the root you pick is a playlist. Drop a new folder of MP3s into your Music directory and it shows up — no tagging, no importing, no syncing.
- **Welcome guide for new users.** A short full-window guide on first launch helps you pick your music folder (click or drag it in) and shows how myTunes works. Skip it any time, and replay it from Settings → Library. *(New in 2.1)*
- **Beautiful native UI.** Built with SwiftUI for macOS 13+. Buttery scrolling, real animations, system-quality typography, full Retina support.
- **Dark and light themes, five styles.** Graphite Glass, Blue Glass, and Blue in dark mode; Frost Glass and Cream in light mode. Switch any time. *(New in 2.0)*
- **Up Next queue.** Add songs to the queue, reorder them, and remove them from a dedicated Queue view. *(New in 2.0)*
- **Library management.** Create subfolders, drag songs between folders, reorder folders and songs, reveal in Finder, or delete — right from the app. *(New in 2.0)*
- **Edit Order.** Click **Edit Order** above any folder's song list, then drag songs to rearrange them. The order is saved per folder and used for playback and in the sidebar. *(New in 3.0)*
- **Shuffle and repeat.** Shuffle the queue, or repeat the whole queue or just one song, from the player bar. Both are remembered between launches. *(New in 3.0)*
- **Media keys, AirPods and Control Center.** Play, pause and skip with your keyboard's media keys, AirPods taps, or the Now Playing widget, with title and artwork shown there. *(New in 3.0)*
- **Resume where you left off.** Quit and come back to the same queue and song, paused at the same spot. Turn it off in Settings → Playback. *(New in 3.0)*
- **Menu bar player.** A mini player in the menu bar with artwork, seek bar and controls. Music keeps playing when you close the window. Hide it in Settings → Playback. *(New in 3.0)*
- **Album artwork + ID3 tags.** Embedded cover art, song title, artist, and album are pulled straight from your files and displayed beautifully.
- **Real playback controls.** Play, pause, next, previous, seekable progress bar, smooth volume slider, automatic auto-advance through the queue.
- **Spacebar play/pause.** The shortcut you instinctively press. It works — and intelligently steps aside when you're typing in a text field.
- **Wide format support.** MP3, M4A, WAV, AAC, FLAC, AIFF, AIF — your collection, however it came.
- **Auto-detect new files.** Add an album to your folder while myTunes is open and it appears instantly. No "import" button required.
- **Library persistence.** Your folder, your playlists, your last-selected view — all remembered between launches.
- **Fast search.** A single search box across titles, artists, and albums.
- **Default volume.** Choose the volume myTunes starts at. *(New in 2.0)*
- **100% offline. 100% private.** No accounts. No analytics. Nothing about you or your music leaves your Mac. The only network request is an optional check for new versions on GitHub, and it's off unless you turn it on.

---

## Ridiculously easy to use

There is barely a learning curve. On first launch a short welcome guide walks you through it, or skip it and go straight in. Here is the entire user manual:

1. **Open myTunes.**
2. **Choose your music folder**, in the welcome guide or with "Choose Folder" in the sidebar.
3. **Press play.**

That's it. Subfolders become playlists. Files become songs. Artwork appears. The spacebar pauses. Volume slides. The bottom bar shows what's playing. You already know how to use it.

---

## Get started

**Easiest:** grab the latest **[myTunes for macOS](https://github.com/Ashish-More-02/myTunes/releases/latest)** zip, unzip it, drag **myTunes.app** into **/Applications**, and **right-click → Open** the first time (the app isn't signed with a Developer ID yet).

**Or build it yourself:**

```bash
# Clone the repo, then:
cd ~/Desktop/myTunes
./build_app.sh
open myTunes.app
```

**Requires:** macOS 13.0 (Ventura) or later.

On first launch, the welcome guide asks for the folder where your music lives (or skip it and click **Choose Folder** in the sidebar later). myTunes will scan it, build your playlists from the subfolders, and you're listening within seconds.

---

## Keyboard shortcuts

| Action | Shortcut |
|---|---|
| Play / Pause | `Space` |
| Leave the search box | `Esc` |
| Next / previous track | Click ⏭ / ⏮, or the media keys (F9 / F7) |
| Play / Pause from anywhere | Media key (F8), AirPods, or Control Center |
| Add to queue, move, reveal, delete | Right-click a song or folder |
| Change theme / style | Settings → Appearance |

---

## Privacy promise

myTunes does **not**:

- connect to the internet
- require an account
- collect analytics or telemetry
- read anything outside the folder you choose
- upload, sync, or share your music

Your library cache lives at `~/Library/Application Support/myTunes/library.json` on your Mac — and nowhere else.

---

<div align="center">

### Your music. Your Mac. Your rules.

**myTunes**

</div>
