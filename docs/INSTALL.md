# Installing PACE Launcher

PACE Launcher is free. It is not notarized by Apple, because that needs a paid Apple Developer membership. macOS therefore blocks the first launch, and you approve the app once in System Settings. The steps below walk through it.

## Requirements
- macOS 27 on a Mac with Apple silicon.

## 1. Download and check
1. From the [latest release](https://github.com/ahmadrio/pace-launcher/releases/latest) on GitHub, download both files:
   - `PACE-Launcher-<version>.dmg`
   - `PACE-Launcher-<version>.dmg.sha256`
2. Optional but recommended: check that the download is intact. In Terminal, from the folder holding both files:
   ```sh
   cd ~/Downloads
   shasum -a 256 -c PACE-Launcher-<version>.dmg.sha256
   ```
   The output should end with `PACE-Launcher-<version>.dmg: OK`.

## 2. Install
1. Open the DMG.
2. Drag **PACE Launcher** onto the **Applications** shortcut.
3. Eject the DMG.

## 3. Open it the first time
1. Open PACE Launcher from Applications. macOS says it could not verify the app. Click **Done**.
2. Open **System Settings › Privacy & Security** and scroll down to **Security**.
3. Next to the message about PACE Launcher, click **Open Anyway**, then confirm with your password or Touch ID.
4. PACE Launcher starts, and its **Welcome** window opens. It has up to three pages:
   - how to open the launcher (**⌥Space**) and where PACE lives (the menu bar; there is no Dock icon)
   - the two permissions PACE needs for pasting and clipboard history; the status updates while the window is open
   - the update setting (see "Updates" below), and a short tour. ↩ goes to the next step, Esc skips the tour.

**Start Tour**, **Keyboard Shortcuts…** and **Check Permissions…** are always in the menu bar, and in the launcher under the same names.

You approve each new version this way once.

**Prefer Terminal?** This removes the download flag from PACE Launcher only, and it then opens normally:
```sh
xattr -dr com.apple.quarantine "/Applications/PACE Launcher.app"
```

## 4. Permissions
The Welcome window asks for the first and the third. The others are asked for when you first use their feature. **Check Permissions…** lists all four with their status, what to do, and a button to System Settings. You can change them any time in **System Settings › Privacy & Security**.

| Permission | Used for |
|---|---|
| System & App Protection Override<br>(**Device Control and Data Access** in macOS 27.0–27.2) | Pasting into the app you were using, moving and resizing windows, Lock Screen and Log Out. From macOS 27.3 on, click **+**, choose PACE Launcher, then **Override System Protections**. With **Choose Apps** instead, it works only in the apps you pick. |
| Input Monitoring | Expanding snippet keywords as you type. Needed once a snippet has a keyword. |
| Paste from Other Apps | Clipboard history. If macOS is set to ask each time, PACE pauses the history instead of asking on every copy. |
| Automation | Restart, Shut Down, Empty Trash and Toggle Dark Mode. It controls System Events, Finder and the login window. macOS asks the first time you use one of these. |

Every release is signed with the same certificate, so these permissions stay in place when you update.

## Updates
Once a day, PACE Launcher asks GitHub for the latest release of this repository. The request carries no information about you or your data. A newer version is downloaded and installs itself, without a click:
- **PACE waits until you’re not using your Mac:** nobody has touched the keyboard, mouse or trackpad for 5 minutes, PACE’s windows are closed, and no script is running. It then replaces itself and reopens in the background. Keep Awake stays as it was. When you’re back, a short message says which version you have.
- If that does not work, the copy you have keeps running. **Settings › General** shows the reason (`PACE-4003`), and PACE tries that version again a day later.
- **Don’t want to wait?** PACE tells you about a new version once with a macOS notification; click it to install right away. macOS asks for your permission the first time, or when you choose **Allow Notifications…** in **Settings › General**. Without that permission PACE shows a short message instead.
- The menu bar also gets **Install PACE Launcher <version>**.
- Either way, PACE checks that the download is signed with the same certificate as the copy you are using. You don't need **Open Anyway** again. If something is wrong, the copy you have stays in place; after a click on **Install**, PACE tells you why.
- After a click on **Install**, PACE only waits with reopening while a snippet or quicklink is being edited or a script is running.
- PACE can't replace itself when it runs from the DMG or from a folder you can't write to. The button then says **Download** and opens the release page.
- Versions 1.1.0 and older only open the release page. Update those by hand once: quit PACE, drag the new copy to Applications, and choose **Open Anyway**.
- **Check for Updates…** in the menu bar asks right away and tells you the result. "Check for Updates" in the launcher does the same; once a newer version is known, it is called "Install PACE Launcher <version>".
- To decide yourself, turn off **Update automatically** in **Settings › General** or in the Welcome window. PACE then neither checks, downloads nor installs by itself. Check for Updates still works when you ask.

## Network access
PACE Launcher connects to the internet only for:
- **Exchange rates** (`open.er-api.com`), when a currency conversion is on screen and the saved rates are more than 12 hours old.
- **Lyrics** (`lrclib.net`), only if you turn on **Settings › Music › Show lyrics**: the title, artist and length of what is playing.
- **Updates** (`api.github.com` for the check; `github.com` for the download), as described above.

Opening a quicklink or a release page hands the address to your browser.

## Updating
1. Quit PACE Launcher from its menu bar icon.
2. Install the new DMG as above, replacing the old app.
3. Approve it once with **Open Anyway**.

Your data and settings are kept.

## Uninstalling
1. Quit PACE Launcher from its menu bar icon.
2. Delete **PACE Launcher** from Applications.
3. Optionally, remove its data:
   ```sh
   rm -rf ~/Library/Application\ Support/PACE\ Launcher
   defaults delete io.github.ahmadrio.PACELauncher
   ```
   If you turned on iCloud sync, also delete the **PACE Launcher** folder in iCloud Drive.
4. Remove PACE Launcher from these lists under **System Settings › Privacy & Security**:
   - System & App Protection Override (Device Control and Data Access in macOS 27.0–27.2)
   - Input Monitoring
   - Automation

   If you enabled Launch at Login, also remove it from **General › Login Items**.
