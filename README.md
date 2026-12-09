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
| 1.0 Foundation | Xcode project, main window, app scanning, launching, search, base theme | Code complete |
| 1.1 Interface | NEXUS Dock, dashboard widgets, hover effects, polish | Code complete |
| 1.2 Features | Settings window, favorites, recents, wallpapers, system info, global shortcut, launch at login | Code complete |
| 1.3 Optimization | Low Performance Mode, animation/blur/shadow controls | Code complete |
| 1.4 Release | Release configuration, CI build, tag-based GitHub Release | Code complete, **not yet tested on real hardware** |

All versions are unreleased until NEXUS has been run on a real MacBook Air A1370 with High Sierra.

## Requirements

| | |
|---|---|
| Runs on | macOS 10.13 High Sierra or later, Intel x86_64 |
| Language | Swift 4.2 (`SWIFT_VERSION = 4.2`) |
| UI | AppKit only — no SwiftUI, no storyboards, no third-party frameworks |
| Network | None. NEXUS never connects to the internet. |
| Build | Xcode 10.1 (last Xcode for High Sierra) or newer |

## Features

Library and search
- Scans `/Applications`, `~/Applications` (and `/System/Applications` on newer macOS) in the background, up to 3 folders deep, plus Finder.
- Application grid with **All Apps / Dock Favorites / Recent** views. Right-click a tile to open it, add it to or remove it from the dock, or show it in Finder.
- Inline filter field (Return launches the top match) and a quick-search overlay (**⌘F**) with ranked results, keyboard navigation, search history and recent apps.
- Global shortcut **⌥Space** brings up NEXUS search from any app. It uses a Carbon hot key, so it needs no Accessibility permission.

NEXUS Dock (an independent launcher dock, not a replacement for the macOS Dock)
- Your favorite apps, hover magnification, and dots under running apps (from `NSWorkspace` notifications, no polling).
- Can sit at the bottom, left or right. Icon size and magnification are adjustable. Right-click for Open / Remove / Show in Finder.

Dashboard
- Greeting, date and a clock that updates once per minute.
- Widgets for **Battery**, **Storage**, **Memory** and **This Mac**. They refresh every 55 s, or every 5 min in Low Performance Mode.
- System information popover (model, CPU, memory, macOS version, storage, battery).

Appearance
- Dark and light themes (**⌘⇧L**) and accent colors.
- Wallpapers: Automatic, Tahoe Night, Tahoe Dawn, Lake Blue, Charcoal, or your own image (downsampled when it loads).
- Frosted glass panels via `NSVisualEffectView`, with a solid fallback. NEXUS respects macOS *Reduce transparency* and *Reduce motion*.

Performance
- **Low Performance Mode** (**⌥⌘P**) turns off blur, shadows and animations and slows widget refresh. On first run on a 2010 MacBook Air, NEXUS offers to turn it on.
- Separate switches for animations, blur and shadows, plus panel opacity and corner radius.
- Icons are downsampled once on a background thread and cached. Rescans are throttled.

Settings (**⌘,**), saved in `UserDefaults`
- General: launch at login, start minimized, global shortcut, reset all settings.
- Appearance, Performance and Dock tabs.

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
Pushing a tag such as `v1.4.0` also publishes a GitHub **pre-release** with the
DMG attached. A separate Linux job (`lint.yml`) parses every source file in Swift 4.2 mode.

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
| ⌥Space | Show NEXUS search from any app (global) |
| ⌘, | Settings |
| ⌥⌘D | Show / hide the NEXUS Dock |
| ⌥⌘P | Low Performance Mode on / off |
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
├── WallpaperManager.swift      Built-in and custom wallpapers
├── DockView.swift              NEXUS Dock with magnification, running dots
├── WidgetsView.swift           Battery / Storage / Memory / This Mac cards
├── SystemInfo.swift            sysctl, IOKit battery, storage, memory
├── SystemInfoPanel.swift       System information popover
├── SettingsController.swift    Settings window (4 tabs)
├── HotKey.swift                Global ⌥Space hot key (Carbon)
├── LoginItem.swift             Launch at login (Login Items)
├── Glyphs.swift                Code-drawn template icons
├── Preferences.swift           UserDefaults wrapper
├── Log.swift                   Debug-only logging
├── Resources/Assets.xcassets   App icon
└── Info.plist
```

`scripts/generate_xcodeproj.py` regenerates `NEXUS.xcodeproj` from the files in `NEXUS/`.

## Privacy

No analytics, no network access, no passwords, no background services.
"Launch at login" asks macOS for permission to control System Events once,
only when you turn it on. NEXUS
only reads application folders and stores its settings in
`~/Library/Preferences/com.jomarandres.nexus-desktop.plist`. It never modifies
or deletes applications or system files.

## Testing status

What has and has not been verified:

- ✅ All Swift sources pass a parser check in Swift 4.2 language mode (locally and on GitHub Actions, Linux).
- ⏳ Full compile and DMG creation on macOS via GitHub Actions. See the workflow runs for the current result.
- ❌ Not compiled with Xcode 10.1 itself. CI uses a newer Xcode in Swift 4.2 mode.
- ❌ Not yet run on a real MacBook Air A1370 with High Sierra. The dock, widgets, battery, hot key, login item, blur and Low Performance Mode all need a test on that hardware. Please report results via Issues.
