<img src="Docs/icon.png" alt="MacKit" width="64">

# MacKit

A Mac app for changing 411 macOS settings, with plain names and undo, and for installing apps.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="Docs/window-dark.webp">
  <img src="Docs/window-light.webp" alt="MacKit's window on the Dock page: a list of settings, each with a switch, menu or slider" width="760">
</picture>

## Download

Get the latest disk image from [Releases](https://github.com/ChloeVPin/MacKit/releases/latest), open it, and drag MacKit into Applications. Needs macOS 27 on a Mac with Apple silicon.

MacKit isn't signed with an Apple Developer ID, so the first open needs **Open Anyway** in System Settings → Privacy & Security.

## Use

Pick a page and change a setting. Most are saved as you change them. The ones marked with a clock wait until you click **Review**, which shows the old and new value of each and lets you leave any out. **History** undoes what you've changed.

**Discover** installs apps from their makers' own downloads, using Homebrew Cask's public list. Homebrew isn't needed.

## Limits

- Some disk images open with a license agreement. MacKit skips it without showing it to you, and it can still apply, so look for it on the maker's website.
- Most settings have only been changed on a stand-in for macOS, not on a real Mac. [What was checked](Docs/notes.md#what-was-checked-and-what-wasnt)
- Safari and a few other apps need Full Disk Access before MacKit can change their settings.
- MacKit doesn't update itself.

## Build

Requires macOS 27 and Xcode 27.

```sh
xcodebuild -project MacKit.xcodeproj -scheme MacKit -configuration Debug -derivedDataPath build build
open build/Build/Products/Debug/MacKit.app --args -sample 1
```

`-sample 1` opens it on a pretend Mac, so nothing you click changes yours.

## Docs

[Notes](Docs/notes.md) · [Contributing](CONTRIBUTING.md) · [Security](SECURITY.md)

## License

[MIT](LICENSE). The share image is set in [Allo](https://allo.joshpuckett.me) by Josh Puckett, under the SIL Open Font License.
