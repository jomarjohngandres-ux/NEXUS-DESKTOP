# NEXUS DESKTOP — Tahoe Edition

A lightweight, native macOS application launcher with a macOS Tahoe-inspired
"glass" look, built for the **2010 MacBook Air (A1370)** running
**macOS High Sierra 10.13**.

Created by **Jomar Andres** · MIT License

> NEXUS is an independent launcher app. It does not replace Finder, the macOS
> Dock, or any system component, and it does not use Apple's Tahoe frameworks —
> the glass style is recreated with High Sierra-era AppKit (`NSVisualEffectView`).

## Status

| Version | Scope | State |
|---|---|---|
| 1.0 Foundation | Xcode project, main window, app scanning, launching, search, base theme | **Code complete — awaiting first macOS build and hardware test** |
| 1.1 Interface | Dock, dashboard widgets, hover effects, polish | Planned |
| 1.2 Features | Settings window, favorites, recents row, wallpapers, system info | Planned |
| 1.3 Optimization | Low Performance Mode, animation/blur/shadow controls | Planned |
| 1.4 Release | Final QA, release configuration, GitHub release | Planned |

## Requirements

| | |
|---|---|
| Runs on | macOS 10.13 High Sierra or later, Intel x86_64 |
| Language | Swift 4.2 (`SWIFT_VERSION = 4.2`) |
| UI | AppKit only — no SwiftUI, no storyboards, no third-party frameworks |
| Network | None. NEXUS never connects to the internet. |
| Build | Xcode 10.1 (last Xcode for High Sierra) or newer |

## Features in 1.0

- Scans `/Applications`, `~/Applications` (and `/System/Applications` on newer macOS) in the background, up to 3 folders deep, plus Finder.
- Alphabetical application grid with icons; click a tile to launch via `NSWorkspace`.
- Inline filter field on the dashboard — Return launches the top match.
- Quick search overlay (**⌘F**): real-time ranked results, ↑/↓ to move, Return to launch, Esc to close, search history and recently opened apps when empty.
- Refresh library (**⌘R**), automatic rescan when NEXUS becomes active (at most every 2 minutes).
- Dark (default) and light appearance (**⌘⇧L**), saved in `UserDefaults`.
- Frosted glass panels; automatically falls back to solid panels when *Reduce transparency* is on.
- Icon cache: icons are downsampled once on a background thread to their display size and kept in an `NSCache`.
- Clock wakes once per minute (aligned to the minute), not every second.
- Missing or moved apps show an alert and trigger a rescan instead of crashing.

## Build & install

### Option A — Xcode (on the MacBook Air or any Mac)

1. Install Xcode (10.1 on High Sierra: download from [Apple Developer › More Downloads](https://developer.apple.com/download/all/)).
2. Clone the repo: `git clone https://github.com/jomarjohngandres-ux/NEXUS-DESKTOP.git`
3. Open `NEXUS.xcodeproj`, choose the **NEXUS** scheme, press **⌘R**.

### Option B — DMG installer

```bash
cd NEXUS-DESKTOP
./build_dmg.sh
# → dist/NEXUS-TAHOE-EDITION.dmg
```

The script checks for Xcode/hdiutil, does a clean Release build for x86_64 /
macOS 10.13, verifies the binary architecture, minimum OS and embedded Swift
runtime, creates a compressed DMG with an Applications shortcut, and verifies it.

### Option C — GitHub Actions

Every push to `main` builds the DMG on a GitHub-hosted Mac
(`.github/workflows/build.yml`). Download it from the run's **Artifacts** section.

### First launch

The app is ad-hoc signed (no paid Apple Developer ID), so Gatekeeper will warn
the first time. Right-click **NEXUS.app → Open → Open**. This is needed only once.

## Keyboard shortcuts

| Shortcut | Action |
|---|---|
| ⌘F | Open / close quick search |
| ↑ ↓ | Move through results |
| Return | Launch selected app |
| Esc | Close search |
| ⌘R | Refresh application library |
| ⌘⇧L | Toggle dark / light |
| ⌘1 | Show the NEXUS window |
| ⌘Q | Quit |

## Project layout

```
NEXUS/
├── main.swift                  App entry (no storyboard)
├── AppDelegate.swift           Menu bar, lifecycle
├── MainWindowController.swift  Transparent-titlebar main window
├── DesktopViewController.swift Dashboard: greeting, filter, app grid
├── TopBarView.swift            Logo, date, clock, quick actions
├── AppTileItem.swift           Grid tile
├── AppScanner.swift            Application discovery + ranked search
├── IconCache.swift             Downsampled, cached icons
├── AppLauncher.swift           NSWorkspace launching + error alerts
├── SearchController.swift      ⌘F search overlay
├── ThemeManager.swift          Colors, dark/light
├── GlassPanel.swift            Frosted panel with solid fallback
├── WallpaperManager.swift      Built-in gradient wallpapers
├── Glyphs.swift                Code-drawn template icons
├── Preferences.swift           UserDefaults wrapper
├── Log.swift                   Debug-only logging
├── Resources/Assets.xcassets   App icon
└── Info.plist
```

`DockView.swift`, `SettingsController.swift` and `SystemInfo.swift` arrive in
versions 1.1–1.2.

## Privacy

No analytics, no network access, no passwords, no background services. NEXUS
only reads application folders and stores its settings in
`~/Library/Preferences/com.jomarandres.nexus-desktop.plist`. It never modifies
or deletes applications or system files.

## Testing status

Honest summary of what has and has not been verified:

- ✅ All Swift sources pass a Swift parser check in Swift 4.2 language mode (Linux, Swift 5.10 toolchain).
- ⏳ Full compile, DMG creation: via GitHub Actions on macOS (see workflow runs).
- ❌ Not yet run on a real MacBook Air A1370 / High Sierra. Please report results via Issues.
