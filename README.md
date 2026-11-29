# IPA Source Store (IPASourceBrowser)

**English** | [简体中文](README.zh-CN.md)

An iOS source browser with a SideStore-style interface: subscribe to public sideloading IPA sources (in the AltStore / SideStore JSON source format), browse apps grouped by source, and download IPAs from the detail page into the Files app on your iPhone.

> This app only **browses and downloads** — it does not sign or install. Downloaded IPAs can be signed and installed with tools such as SideStore, LiveContainer, Impactor, or Sideloadly.

## Features

- **Source subscriptions**: tap `+` in the top-right corner to add any AltStore / SideStore format source URL. The source is fetched and validated before it is added; sources can be deleted and reordered. The subscription list is stored on-device.
- **Built-in sources** (verified to load):
  - Official AltStore source: `https://apps.altstore.io/`
  - SideStore community source: `https://community-apps.sidestore.io/sidecommunity.json`
- **Grouped by source**: the home screen groups apps by source; tap a group header to **expand / collapse** it. Pull to refresh, or use the refresh-all button in "Manage Sources"; search by name / developer / subtitle from the top.
- **Local icon cache (grouped by source)**: app icons and screenshots are cached under `Caches/IconCache/<hash of the source URL>/` with two layers (memory + disk), so they still display offline after the first fetch. **Deleting a source deletes that group's icon cache along with it**, without affecting other sources.
- **Local source cache**: each source's JSON is cached locally; opening the app reads the cache without touching the network. Only a refresh action (the refresh button, or pull-to-refresh) fetches again. If a refresh fails, the cached content keeps showing. **Deleting a subscription deletes its source cache and icon cache as well.** For a source that has no cache yet on first install, tap "Fetch this source" inside its group.
- **App cards → detail page**: tap a card to open the detail page with a large icon, version, size, release date, minimum OS version, description, release notes, screenshot previews, and version history. When a download URL is hosted on GitHub, a link to the repository is shown too (the source format has no repository field, so it is derived from the download URL). Tap a screenshot to view it fullscreen: swipe left/right to switch, swipe up/down or tap the × in the top-right corner to close.
- **Download into the Files app**:
  - Tap "Download IPA" on the detail page to download with a progress bar; downloads can be cancelled, and any historical version can be downloaded.
  - On first use, it is recommended to pick a downloads folder under "Manage Sources > Download location" (choose the "Downloads" folder in the Files app and authorize it); later downloads then go straight into that folder.
  - If no folder is specified, files are saved to the app's `Documents/Downloads`: for a standalone install, that is `Files > On My iPhone > IPA Source Store > Downloads`; when running inside LiveContainer, open LiveContainer in the Files app and look under this app's data folder at `Documents/Downloads`. After a download finishes, the detail page offers "Save to Files…": choose "Save to Files" in the share sheet, and once the save succeeds the in-app original is deleted automatically — the equivalent of a cut (files already saved directly into a chosen folder are never deleted; sharing those is a copy).

## Source format compatibility

Both the new and legacy layouts are supported:

- New format: apps carry `versions[]` (`version` / `date` / `downloadURL` / `size` / `localizedDescription` / `minOSVersion`)
- Legacy format: the app itself carries flat `version` / `downloadURL` / `size` fields
- `size` may be a number or a string; screenshots support `screenshotURLs[]` or `screenshots[{imageURL}]`; tint colors support both the `018084` and `#21486b` forms.

## Tech stack

- SwiftUI (iOS 26+), no third-party dependencies
- `URLSession` for fetching source JSON and downloading IPAs (with progress)
- Security-scoped bookmarks to remember the authorized downloads folder in the Files app

Bundle ID: `com.jkyotnfjfbjnknh.ipasourcebrowser`
