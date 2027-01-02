# Privacy

PACE Launcher works on your Mac. It has no account, no analytics and no tracking, and it never sends what you type, copy or store to anyone.

## What it stores, and where
Everything lives on your Mac unless you turn on iCloud sync.

| Data | Where |
|---|---|
| Launcher usage (which apps and commands you open, to rank results) | `~/Library/Application Support/PACE Launcher/launcher.sqlite` |
| Clipboard history (text, rich text, files, images) | `clipboard.sqlite` and `Clipboard Images/` in the same folder |
| AI chats | `chat.sqlite` in the same folder |
| Cached exchange rates | `exchange-rates.json` in the same folder |
| Lyrics found before, and how far you moved their lines, up to about 5 MB. Songs are stored under a code, not by name | `lyrics.json` in the same folder |
| Claude plan limits (two percentages and their reset times), when you add the optional status line to Claude Code | `claude-usage.json` in the same folder, written by `claude-status.sh` |
| Snippets, notes, script commands, settings | `Snippets/`, `Notes/`, `Scripts/` and `settings.json` in the same folder, or in iCloud Drive › PACE Launcher when sync is on |
| Which steps of the tour you have seen | `Tips/` in the same folder |
| Things that belong to this Mac (sync on or off, extra script folders, window positions, first launch, whether the tour was offered, which permissions worked, last update check) | macOS preferences for `io.github.ahmadrio.PACELauncher` |

### Clipboard history
- Copies that password managers mark as concealed or temporary are skipped, so passwords copied from them are not saved.
- Everything else you copy is saved until you delete it, or until it is older than the period you set in **Settings › Clipboard**. That can include sensitive text. Pinned clips are never deleted automatically.
- If macOS asks before each paste from other apps, PACE pauses the history instead of asking on every copy.
- Deleting a clip or a chat overwrites it in the database file. Image clips are files, and they are deleted. With iCloud sync on, a deleted clip stays in the clipboard backups until newer backups replace them (the 5 newest are kept).

### iCloud sync (off by default)
When you turn on **Settings › Sync › Store data in iCloud Drive**:
- snippets, notes, script commands and `settings.json` move to iCloud Drive › PACE Launcher;
- a backup of the clipboard history is written there every 6 hours and when PACE quits, and the 5 newest backups are kept. You can leave the clipboard out of backups.

The clipboard, usage and chat databases themselves never go to iCloud. Files in iCloud Drive are encrypted by Apple, and end-to-end encrypted only when Advanced Data Protection is on. While sync is off, PACE does not read or write iCloud Drive, except when you press **Delete iCloud Backups**.

## Internet connections
PACE connects to the internet for three things only:

1. **Exchange rates:** `GET https://open.er-api.com/v6/latest/USD`, only when a currency conversion is on screen and the saved rates are missing or older than 12 hours, or when you choose Retry. The request names no currency or amount.
2. **Updates:** `GET https://api.github.com/repos/ahmadrio/pace-launcher/releases/latest`, about once a day (a day after GitHub last answered; a check that fails is tried again an hour later), and never while **Update automatically** is off. **Check for Updates** asks right away when you choose it.

   When there is a newer version, PACE downloads that release's DMG from this repository on `github.com` (GitHub serves the file from its own download servers) and installs it when you’re not using your Mac. While **Update automatically** is off, nothing is downloaded or installed until you choose **Install**. To tell whether the Mac is in use, PACE asks macOS how long ago the keyboard, mouse or trackpad was last touched, not what you typed or clicked. That stays on your Mac and is not saved.

3. **Lyrics** (off by default): only while **Settings › Music › Show lyrics** is on, PACE looks up each new song once at `https://lrclib.net`, a free lyrics service. It sends the title, the artist (for a video, the channel) and the length, in at most three requests. PACE can't tell a song from other videos, so **the titles of videos that are not songs are sent too**. Ads, live streams, videos over 15 minutes, and anything you skip within two seconds are not sent.

These requests carry no cookies, no information about you and no system language. They say `PACELauncher` as the client; lyrics requests add the app's version and the address of its GitHub page, because LRCLIB asks for that. As with any web request, the server sees your IP address.

With **Settings › Claude Usage** on, Claude Code also connects to Anthropic when PACE asks it for your limits (see "Claude usage").

The notification about a new version is created on your Mac from that answer. PACE uses no push notification service.

Opening a quicklink, a release page or a donation page hands the address to your browser.

## Claude usage (off by default)
When you turn on **Settings › Claude Usage**, PACE runs the Claude Code on your Mac with its `/usage` command: when PACE opens, every 5 minutes, when you open the panel at the notch, and when you choose Refresh. Claude Code asks Anthropic for your limits with its own sign-in, as it does when you type `/usage` yourself. This sends no message to Claude and uses nothing of your plan.

PACE takes only the percentages and reset times of your session and week from the answer, and keeps them in memory until it quits. The rest of the answer, such as your spending and the tools you use, is neither saved nor logged. It runs in an empty folder, `Claude Usage/`, in PACE's data folder, and saves no session. PACE itself does not contact Anthropic and does not read your Claude account, its sign-in or your conversations.

PACE also writes a small script, `claude-status.sh`, and shows a setting that makes Claude Code use it as its status line. That is optional, and you add the setting yourself. Claude Code then hands the script its session details; the script saves only the plan limits, and PACE reads them from that file.

## Music (off by default)
When you turn on **Settings › Music**, PACE asks macOS which song or video is playing: its title, artist, picture and position, and the app it plays in. PACE shows this at the notch and forgets it when the song changes. It is not saved or logged, and it is only sent to look up lyrics, when you turn those on (see "Internet connections"). The buttons send play, pause, next and previous to that app.

macOS only answers its own programs, so PACE runs the bundled MediaRemote Adapter through `/usr/bin/perl`. It runs only while the feature is on, and ends with PACE.

## On-device features
- **AI chat** uses Apple's on-device language model.
- **Translation** uses Apple's on-device translation. macOS may download language files for it; PACE does not.

## Permissions
PACE asks for these in **System Settings › Privacy & Security**. Each one is used only for the features listed.

| Permission | Used for |
|---|---|
| System & App Protection Override (Device Control and Data Access in macOS 27.0–27.2) | Pasting into the app you were using, moving and resizing windows, Lock Screen and Log Out. |
| Input Monitoring | Expanding snippet keywords as you type. PACE listens only while a snippet has a keyword. It keeps only the last few typed characters in memory to spot your keywords; it never saves, logs or sends them. |
| Paste from Other Apps | Clipboard history. |
| Automation | Restart, Shut Down, Empty Trash and Toggle Dark Mode (System Events, Finder and the login window). |

## Script commands
Script commands are programs you add yourself. PACE runs them with your user's rights when you choose them; what they do is up to them.

## Logs
Diagnostic messages go to the macOS system log on your Mac. They are not sent anywhere.

## Deleting your data
See **Uninstalling** in [docs/INSTALL.md](docs/INSTALL.md). In short: quit PACE, delete `~/Library/Application Support/PACE Launcher`, run `defaults delete io.github.ahmadrio.PACELauncher`, and if you used sync, delete the PACE Launcher folder in iCloud Drive.

## Questions
Open an issue in the [GitHub repository](https://github.com/ahmadrio/pace-launcher/issues).
