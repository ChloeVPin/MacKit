<img src="Docs/wordmark-light.png" alt="MacKit" width="160">

# MacKit

Tune your Mac from one window. 412 macOS settings with plain-language names, a review step, and exact undo, plus an app store that installs straight from the maker.

![MacKit's Dock settings page, with two pending changes waiting for review](Docs/dock-dark.png)

## Download

Get the latest disk image from [Releases](https://github.com/ChloeVPin/MacKit/releases/latest), open it, and drag MacKit into Applications. Needs macOS 27 on a Mac with Apple silicon.

MacKit isn't signed with an Apple Developer ID yet, so the first open needs **Open Anyway** in System Settings → Privacy & Security.

## Build

Requires macOS 27 and Xcode 27.

```sh
xcodebuild -project MacKit.xcodeproj -scheme MacKit -configuration Debug -derivedDataPath build build
open build/Build/Products/Debug/MacKit.app
```

Try it without touching your settings:

```sh
open build/Build/Products/Debug/MacKit.app --args -sample 1
```

## Test

```sh
swift test --package-path Packages/MacKitCore
```

## Safety

Every setting is a fixed entry in the source. MacKit never downloads or runs scripts, your password stays with macOS's own prompt, and every change records its previous value first, so undo is exact.

## Docs

[CONTRIBUTING.md](CONTRIBUTING.md) · [PLAN.md](PLAN.md) · [AGENTS.md](AGENTS.md)

## License

[MIT](LICENSE). The wordmark is set in [Allo](https://allo.joshpuckett.me) by Josh Puckett, under the SIL Open Font License.
