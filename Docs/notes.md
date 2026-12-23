# Notes

How MacKit works, what was checked, and what is known not to work.

## Settings

Every setting is a fixed entry in `Packages/MacKitCore/Sources/MacKitCore/Catalog`: a name, the values it can take, and how each is stored. There are 411 in 18 categories. Keys that no longer exist in macOS 27 were left out. A few settings hide on Macs without the hardware, such as a battery.

MacKit writes preferences through CFPreferences. **Show Commands** in the review lists the `defaults`, `chflags`, `PlistBuddy` or `sudo` command that does the same thing. MacKit never downloads or runs scripts.

**What is saved at once.** 297 settings are written as you change them. The other 114 wait for your review, because they:

- need an administrator password,
- carry a caution,
- restart Finder, which stops any copying under way, or
- are typed text.

Quick Setups and resetting a whole page always wait too.

**Undo.** MacKit saves the value it found before each change in `~/Library/Application Support/MacKit`, and undo puts that value back. If one part of a setting can't be written, its other parts are put back.

**When a change shows.** Each setting says whether it takes effect right away, after an app reopens, or after you log out. "Right away" is only used where it was seen to work on a real Mac.

## Administrator password and Full Disk Access

57 settings need an administrator password. macOS asks for it in its own window, once per review, and MacKit never sees it.

macOS keeps the settings of some apps private, Safari among them. MacKit can't read or change those until you turn it on under Full Disk Access in Privacy & Security. After installing a new version you may need to turn it on again, because MacKit has no developer certificate and macOS treats each build as a new app.

## Apps

The list is [Homebrew Cask's](https://formulae.brew.sh/cask/) public catalog, without installer packages, fonts and command-line tools. Homebrew isn't needed and isn't run. Popularity is Homebrew's own install count for the last 30 days.

To install an app, MacKit downloads it from the address in the catalog, compares its SHA-256 when the catalog has one, and asks macOS to confirm the developer. Only then does the app go into Applications. An older copy goes to the Trash. An app that's open is never replaced.

**License agreements.** Some disk images show a license agreement before they open. MacKit opens them without showing it, the way Homebrew does. The agreement can still apply to you, so read it on the maker's website.

**What it contacts.** Nothing until you open Discover or Installed. Then MacKit gets the catalog from formulae.brew.sh, and looks for each app's icon in turn at GitHub, the App Store, the maker's website, Google and DuckDuckGo. Those requests name the app or its website. MacKit adds nothing about you or your Mac.

## What was checked, and what wasn't

- The tests run against a stand-in for macOS and small fake apps, so they change nothing on your Mac.
- Reading every setting was checked on a real Mac.
- Writing was checked on a real Mac for light and dark mode, accent color, Liquid Glass tint, wallpaper tinting, scroll bars, hiding the menu bar, keyboard navigation, pointer size, display sleep and one system-wide preference file. Other settings were only written to the stand-in.
- The installer has had light use with real apps.
- Not confirmed on a real Mac: Touch ID for `sudo`, the sharing services, and writing the settings behind Full Disk Access.

## Known limits

- MacKit isn't signed with an Apple Developer ID, so macOS asks for **Open Anyway** once.
- It doesn't update itself. New versions are on the [Releases](https://github.com/ChloeVPin/MacKit/releases) page.
- Key repeat, pointer speed, and icon and widget style need you to log out or reopen apps. The private calls that would apply them live aren't understood well enough to use.

## Tried and removed

- Pictures of each setting, first drawn and then real screenshots.
- Settings for Music, TV and Contacts. Reading them makes macOS ask for your media library or contacts.

## Releases

Pushing a `v*` tag runs the tests, builds the disk image, records where it was built, and publishes it. `Tools/make-dmg.sh` refuses an app without the Hardened Runtime.
