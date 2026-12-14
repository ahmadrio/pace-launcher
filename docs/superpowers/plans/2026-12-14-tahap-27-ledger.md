# Ledger — spec: docs/superpowers/specs/2026-12-14-tahap-27-design.md

No separate plan file: the change is one unit (installer + wiring), built directly from the spec after Pace's correction to v1.1.0.

Feasibility: a self-signed probe app in /Applications verified v2 against its own designated requirement, replaced itself and reopened as v2. No App Management or Gatekeeper dialog, also with the `com.apple.quarantine` value of Pace's installed copy. Ad-hoc signed copy → -67050; changed Info.plist → -67030. Probe removed.
Core: RED (no `downloadURL`, `mayInstall`, `canReplaceApp`) → GREEN. Suite 412/412.
UI on test folders with a local server and packages made from the debug build (v1.1.0 → v9.9.9):
- ad-hoc signed DMG → "not signed by the maker of this copy"; signed v1.0.0 → "not version 9.9.9"; missing file → "GitHub answered with status 404." Each time v1.1.0 stayed on disk and running.
- good DMG from the launcher command: swapped and reopened in under 2 s; HUD "PACE Launcher was updated to 9.9.9."
- snippet editor open → HUD "…is ready. Close the snippet editor to install it.", disk unchanged; closing it finished the update.
- Install on the real notification → updated and reopened in about 1 s; the launcher panel did not open.
- No leftover DMGs, staging folders or mounts.
Cleanup: test app, server, override and `.testData` keys removed; /Applications/PACE Launcher.app reopened.
Final review (independent agent, security focus): no way found to install a bundle without PACE's certificate, no downgrade. Five findings, all fixed:
1. HIGH — with sync and clipboard backup on, PACE froze after the swap: `terminate` ran inside a main actor Task, so the backup's main actor work never got a turn. Reproduced (still frozen after 14 s), fixed by quitting from `RunLoop.main.perform`; retest: backup written, reopened in 1.5 s.
2. MEDIUM — an update needing a newer macOS would have replaced a working PACE. `UpdateCheck.canRun` (RED → GREEN); retest with LSMinimumSystemVersion 28.0: refused, v1.1.0 intact.
3. LOW — the copy is checked again after a wait, right before the swap.
4. LOW — an open dialog or sheet delays the install; if macOS still refuses to quit, the helper ends and PACE says to reopen it. Not checked in the UI.
5. LOW — diskutil gets two minutes. Not checked in the UI.
Also checked: a running script delays the install until it ends. Suite 413/413.
Trap for tests: a killed, frozen PACE leaves its helper, which then opens the app again.
