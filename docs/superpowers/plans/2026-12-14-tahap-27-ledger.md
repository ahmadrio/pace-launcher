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
