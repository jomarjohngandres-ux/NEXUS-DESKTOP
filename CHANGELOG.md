# Changelog

All notable changes to NEXUS DESKTOP — Tahoe Edition are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [1.4.0] — Release — Unreleased

### Added
- Tag-triggered GitHub Release (`v*` tags) that attaches `NEXUS-TAHOE-EDITION.dmg` as a pre-release.
- Linux CI job that parses all sources in Swift 4.2 mode.
- App bundle inspection in CI (architecture, minimum OS, embedded frameworks).
- `scripts/generate_xcodeproj.py` for reproducible project files.

### Changed
- CI runs on `macos-15-intel` (Intel Mac runner). Version 1.4.0, build 5.

## [1.3.0] — Optimization — Unreleased

### Added
- Low Performance Mode (⌥⌘P): turns off blur, shadows and animations and refreshes widgets every 5 min. NEXUS offers it on first run on a 2010 MacBook Air.
- Separate switches for animations, blur and shadows, plus panel opacity and corner radius.
- Respects macOS *Reduce transparency* and *Reduce motion*.
- Throttled rescans (at most every 2 minutes) and theme notifications sent only when the look changes.

## [1.2.0] — Features — Unreleased

### Added
- Settings window (⌘,) with General, Appearance, Performance and Dock tabs, plus Reset all settings.
- Favorites (Dock Favorites view) and a Recent view in the library. Tile context menu.
- Custom wallpaper image, plus the Lake Blue and Charcoal wallpapers.
- System information popover (model, CPU, memory, macOS, storage, battery).
- Global ⌥Space shortcut (Carbon hot key) to open search from any app.
- Launch at login (Login Items via System Events) and start minimized.

## [1.1.0] — Interface — Unreleased

### Added
- NEXUS Dock: an independent launcher dock with favorites, hover magnification, running-app indicators and bottom/left/right position (⌥⌘D to show or hide).
- Dashboard widgets: Battery, Storage, Memory, This Mac.
- Tile hover effects, favorite badge, accent colors, top-bar info and settings buttons.

## [1.0.0] — Foundation — Unreleased

### Added
- Xcode project (`NEXUS.xcodeproj`) targeting macOS 10.13, Intel x86_64, Swift 4.2, AppKit only.
- Optimized Release configuration: `-O`, whole-module, dead-code stripping, symbol stripping, ad-hoc signing.
- Main window with transparent title bar and menu-bar style top bar (logo, date, minute-aligned clock).
- Background application scanner for `/Applications`, `~/Applications`, `/System/Applications` (if present) and Finder.
- Application grid with downsampled, cached icons; click-to-launch via `NSWorkspace`.
- Inline dashboard filter and ⌘F quick-search overlay with ranked results, keyboard navigation, search history and recently opened apps.
- Dark/light appearance with persistence; frosted glass panels with solid fallback when *Reduce transparency* is enabled.
- Built-in Tahoe-inspired gradient wallpapers.
- Graceful handling of missing/moved applications.
- `build_dmg.sh` to produce `NEXUS-TAHOE-EDITION.dmg`.
- GitHub Actions workflow that builds the DMG on macOS.
- README, CHANGELOG, MIT LICENSE, .gitignore.
