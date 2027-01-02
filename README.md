<p align="center">
  <img src="docs/images/icon.png" width="128" height="128" alt="The PACE Launcher icon: a letter P made of a white capsule and a warm ring that splits off it, on violet">
</p>

<h1 align="center">PACE Launcher</h1>

<p align="center">
  <b>A free launcher for macOS.</b><br>
  Apps, calculator, clipboard history, snippets, window snapping and more, on one shortcut, without an account or a subscription.
</p>

<p align="center">
  <a href="https://github.com/ahmadrio/pace-launcher/releases/latest"><b>Download the latest release</b></a>
  ·
  <a href="docs/INSTALL.md">Installation guide</a>
  ·
  <a href="PRIVACY.md">Privacy</a>
</p>

<p align="center">
  <img src="docs/images/launcher.png" width="840" alt="The PACE launcher over a colorful desktop: a glass search field with four round buttons beside it, and a panel below listing running and frequently used apps">
</p>

## Before you install
- **macOS 27 on Apple silicon** only.
- **Not notarized by Apple.** PACE is a free project without a paid Apple Developer membership, so macOS blocks the first launch. You approve it once in **System Settings › Privacy & Security › Open Anyway**. The [installation guide](docs/INSTALL.md) walks through it, including how to check the download's SHA-256.

## Features
Press **⌥Space** anywhere. The app you were using stays in front, so pasting and window commands act on it.

### Find and open
- **Search and open apps** with fuzzy matching (`vsc` finds Visual Studio Code). Results learn from what you use. `reindex` finds newly installed apps right away. Before you type, the panel lists the apps that are running (the one you used last first) and the items you use most.
- **Four buttons beside the search field** open Clipboard History, Snippets, Notes and AI Chat, or press ⌘1 to ⌘4. They split off the field when the launcher opens and flow back into it as you type.
- **Calculator**: arithmetic, units (`10 km to mi`, `100 f in c`), currencies (`100 usd to idr`), number shorthands (`1jt + 500rb`, `10k usd`), and dates and time zones (`time in tokyo`, `days until 17 aug`, `5pm in london`). ⏎ copies the result.
- **Quicklinks**: saved URLs with `{query}`, such as `gh pace launcher` to search GitHub, each opening in the browser you choose.

### Write and paste
- **Clipboard history** (⇧⌥C or `clip`): text, rich text, files and images. Search, pin, paste as plain text, and choose how long history is kept. Copies marked as concealed by password managers are skipped.
- **Snippets** with `{date}`, `{time}` and `{clipboard}` placeholders. Paste them from the launcher, or type a keyword like `;addr` in any app to expand it.
- **Notes**: a floating Markdown window that saves as you type.
- **AI chat and translation** that run on your Mac (Apple's on-device model and translation).

### Control your Mac
- **Window snapping**: halves, quarters, maximize, center and restore, with ⌃⌥ shortcuts.
- **Script commands**: run your own scripts with arguments, a confirmation step, and output in the launcher or a small message. A header such as `# @pace.title Deploy` makes a script appear; the `@raycast.*` header format is read as well.
- **Emoji picker** with every emoji, skin tones, and the search built into macOS, in English and Indonesian (`tired`, `capek`), **system commands** (lock, sleep, log out, restart, shut down, empty trash, toggle dark mode), **themes**, and **custom shortcuts** for almost every command.
- **Optional iCloud sync** for snippets, notes, scripts and settings, with clipboard backups.

### In the notch
- **Claude usage in the notch** (off by default): how much of your Claude plan's 5-hour session and week is used, when it resets, and a short message at 75, 90 and 100%. PACE asks Claude Code for the numbers every 5 minutes and when you open the panel, and there is a refresh button. You need Claude Code, signed in with a Claude subscription.
- **Keep Awake in the notch** (off by default): stops your Mac from sleeping for 5 minutes to 5 hours, or until you turn it off, with the display on or allowed to sleep. A cup beside the notch, which you can hide, shows while it is on; `caffeine` in the launcher turns it on and off.
- **Music in the notch** (off by default): the song that is playing in any app, such as YouTube in your browser, with its picture, position, and buttons for previous, play and next. **Lyrics** are a switch of their own: PACE finds them by itself and follows the song line by line when the timing fits.

## First launch
A short welcome shows how to open PACE and where it lives (the menu bar; there is no Dock icon), and helps you allow the two permissions it needs for pasting and clipboard history. Then it offers a tour of the launcher, the notch and the menu bar. You can skip the tour with Esc.

The menu bar and the launcher have **Start Tour**, **Keyboard Shortcuts** and **Check Permissions** whenever you want them again.

<p align="center">
  <img src="docs/images/welcome.png" width="420" alt="The welcome window: the shortcut that opens PACE, its place in the menu bar, and that your data stays on your Mac">
</p>

## Privacy
PACE has no account, no analytics and no tracking. Your data stays on your Mac unless you turn on iCloud sync. It connects to the internet for three things only: exchange rates when a currency conversion is on screen, updates (a daily check and the download of a new version, both of which you can turn off), and lyrics, if you turn them on. Details are in [PRIVACY.md](PRIVACY.md).

## Updates
PACE keeps itself up to date. It checks GitHub once a day, downloads a new version, checks that it is signed with the same certificate, and installs it when you’re not using your Mac. PACE then reopens in the background. A macOS notification tells you about the new version; click it, or **Install**, if you don’t want to wait. To decide yourself, turn off **Update automatically** in **Settings › General**. Your data and permissions are kept.

## Support
PACE Launcher is free. If it helps you, you can support its development through [Saweria](https://saweria.co/pacedev) (Indonesia) or [Ko-fi](https://ko-fi.com/pacedev) (international). Donations are optional and do not unlock extra features.

## License
PACE Launcher is free to use and share, for personal and commercial work. See [LICENSE](LICENSE).

Emoji names and sequences come from [Unicode](https://www.unicode.org) data files. The Music tab uses [MediaRemote Adapter](https://github.com/ungive/mediaremote-adapter) by Jonas van den Berg and contributors (BSD 3-Clause).
