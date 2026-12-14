# Ledger — plan: docs/superpowers/plans/2026-12-14-tahap-26.md

Task 1: probe app signed with "PACE Launcher Signing" — from /private/tmp: UNErrorDomain 1, usernoted logs kLSApplicationNotFoundErr (LaunchServices does not resolve the bundle id there); from ~/Applications: the permission prompt appears. The signature is not the obstacle. Probe removed and unregistered.
Task 1: finding — `authorizationStatus` is already `.denied` while the prompt is unanswered.
Task 2: RED (no `indexSummary`) → GREEN. Ruling: a moved app counts as the same app (`usageID`) — cost if wrong: none, the new path is indexed either way.
Task 3: RED (no `announcement`) → GREEN. Suite 409/409.
Task 4: UI on test folders, text set through Accessibility and ↩ posted only to the test process (`CGEvent.postToPid`), so nothing could reach the app Pace was using.
- Reindex: fake app in ~/Applications → "Indexed 106 applications · 1 added" 38 s after the previous scan; icon file swapped → old icon until the reindex, new one after it; app deleted → "Indexed 105 applications · 1 removed" and gone from results.
- Update v9.9.9 from a local server: permission not asked → HUD + macOS prompt; Pace chose Allow → notification posted; permission given → notification only, no HUD; relaunch → not announced again; server back to v1.0.1 → usernoted removes the delivered notification; Settings row in both states; the System Settings link opens PACE's own pane.
- Clicks: banner and Download each call the browser once (`LSOpenFromURLSpec`). The URL itself is private in the log; `releasePage` has its own test.
Task 4: finding, fixed — a click also makes macOS reopen PACE (~70 ms after `didReceive`), which flashed the launcher panel. Reopens within 1 s of a click are ignored; a normal reopen still shows the panel.
Task 4: finding — with two installed copies, a click also starts the other copy (LaunchServices picks by bundle id). Test-only; the /Applications copy was unregistered during the click checks and registered again afterwards.
Not checked in the UI: the denied state (Core test only) and a click that has to start PACE.
Cleanup: test app, server, override and `.testData` keys removed, clipboard hash unchanged, /Applications/PACE Launcher.app (v1.0.1) reopened.
Final review: feature-dev code reviewer — no defects ≥ 80 confidence. Two low-confidence notes fixed: notifications allowed but switched off everywhere (no banner, not in Notification Center) now count as denied, so the HUD is used; and a finished scan keeps the selected row (checked: ↩ on row 5 "Reindex Applications" leaves it selected). Not changed: the reopen-before-click order (observed order is click first) and a stale post within milliseconds of `clear()`. Suite 409/409.
