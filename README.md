# Lantern

Lantern is a native iPhone RSS reader. This repository is the first iOS version: a small, on-device app. You subscribe to a feed by URL, Lantern fetches and parses RSS or Atom, and read state stays on the phone. There is no account and no server.

The visual language is 现代博物 (Modern Museum) on the [Lantern prototype](https://github.com/alexxhchen-nu/lantern)'s reading layout: a white page, navy `#22356F` for text and controls, and terracotta `#C97B63` only for the unread dot and the star. Secondary text is a derived muted navy. All reading text, labels, and navigation titles use [Cal Sans](https://github.com/calcom/font) SemiBold, its only weight (SIL Open Font License 1.1). Hierarchy comes from size, tracking, and ink color, not a heavier face. The license text ships next to the font file. Reading text is left aligned. On iOS 26 the frosted panes are system Liquid Glass (navigation bar, tab bar, sheet, `.glassEffect` plates, and `.glassProminent` actions). iOS 17 through 25 keep a material blur and a standard tab bar. The product research in that repo is what kept this version small. Sync, RSSHub, OPML, folders, and a theme picker belong to later versions.

## What v1 does

- Add a feed from an `http` or `https` address
- Fetch the feed on device and parse RSS 2.0 and Atom
- Browse feeds, then articles, then read one article
- Mark an article read when you open it, mark it unread again, mark a whole feed read, and hide read articles. Unread rows carry a small accent dot at the leading edge
- Star an article or archive it. Archived articles leave the feed and search lists. Starred articles from every feed stay on the Starred tab, including ones you have archived
- Search article titles and excerpts across feeds
- Switch between Feeds, Starred, and Search. On iOS 26 the tab bar is the system Liquid Glass capsule, and Search uses the search tab role
- Pull to refresh a feed. Articles you have already read, starred, or archived stay that way
- Save the library with SwiftData

## Project layout

The Xcode project is generated, not committed. [`project.yml`](project.yml) is the reviewable source of the targets, the iOS 17 deployment target, and the signing settings. [XcodeGen](https://github.com/yonaskolb/XcodeGen) turns it into `Lantern.xcodeproj` locally and in CI. A generated `project.pbxproj` is a poor diff; the spec file is the one to read.

```bash
brew install xcodegen
xcodegen generate
open Lantern.xcodeproj
```

There are no third-party libraries in the app. XML parsing uses `XMLParser`. Article ids are SHA-256 from CryptoKit.

## Continuous integration

[`.github/workflows/ios.yml`](.github/workflows/ios.yml) runs on every push and pull request.

The runner is `macos-26` (arm64, the image behind `macos-latest` in [actions/runner-images](https://github.com/actions/runner-images/blob/main/images/macos/macos-26-arm64-Readme.md)). The job selects **Xcode 26.6**, which that image lists as the default, and tests on the **iPhone 17 / iOS 26.5** simulator installed there. If a later image drops that runtime, the script falls back to the newest available iPhone simulator and prints the destination it used.

The build and the tests pass `CODE_SIGNING_ALLOWED=NO`. The workflow does not use a certificate, a provisioning profile, or any GitHub secret.

The UI test `testCapturesMainScreens` attaches simulator screenshots of the feed list, the article list, the reader, the add-feed sheet, the Starred tab, and the Search tab. The job exports those images and uploads them as the `liquid-glass-screenshots` artifact.

## TestFlight later

Simulator builds are enough for this phase. A TestFlight or App Store build will need all of the following, none of which are in this repo:

- An Apple Developer Program membership
- An App ID and an App Store Connect app for `app.lantern.reader`
- An App Store Connect API key stored as GitHub Actions secrets (key id, issuer id, and the `.p8` contents). Do not commit the key
- A signing step (automatic signing or a distribution certificate) that replaces `CODE_SIGNING_ALLOWED=NO`

## Decisions

- **Modern Museum palette, system appearance.** Light mode uses a white page, navy text and controls, and terracotta only for the unread dot and the star. The separator is navy at 10% opacity, derived rather than taken from a separate swatch. Chips, fields, feed tiles, and the add-feed sheet use a navy-tinted off-white so they stay visible on white. Dark mode is unchanged: a derived deep navy-black page, cream text, a muted secondary that clears 4.5:1, and a slightly lifted terracotta for the same two marks. Those dark values are derived in `LanternPalette`; they are not from the source. On iOS 26, navigation bars, the floating tab bar, and the add-feed sheet use system Liquid Glass, and primary buttons use `glassProminent`. Earlier systems keep `ultraThinMaterial` and a standard tab bar. `Reduce Transparency` swaps those surfaces for the opaque page color. UI tests lock light mode so the screenshot artifact shows the source palette.
- **English interface.** Strings are English so the simulator UI test is stable on the GitHub runner. Chinese copy from the prototype is not in this version.
- **Plain-text reader.** Article HTML is turned into text. Scripts and styles are dropped. Images, embedded players, and a web view are not in v1.
- **Direct fetch.** The phone requests the feed URL itself. There is no proxy, no conditional GET, and no RSSHub rewriting. `http` feeds are allowed (`NSAllowsArbitraryLoads`) because many feeds are still not HTTPS.
- **Identity.** An article id is SHA-256 of the feed id plus its guid, or the link when there is no guid. Refresh updates the text and keeps `isRead`, `isStarred`, and `isArchived`.
- **Left out of v1**, on purpose: accounts, sync, OPML import and export, folders, JSON Feed, RDF, full-text extraction, custom CSS, and the prototype's keyboard shortcuts.
