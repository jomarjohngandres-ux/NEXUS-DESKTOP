# Changelog

All notable changes to NEXUS DESKTOP — Tahoe Edition are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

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
