# Tahap 29: app yang berjalan dan yang sering dipakai saat panel kosong

**Permintaan Pace (17 Des 2026):** "saat pace-launcher muncul, seharusnya menampilkan aplikasi yang sedang di open atau aplikasi yang sering di buka."

Semua keputusan di bawah adalah pilihan Claude, disetujui Pace lewat rencana.

## Sebelum
Query kosong menampilkan item yang pernah dipakai (campur, maks. 30). Di instalasi baru panel kosong ("Start typing to search"); app yang sedang berjalan tidak pernah muncul.

## Sesudah (hanya root, query kosong)
1. **Running**: app `activationPolicy == .regular`, tanpa PACE. Urut seperti ⌘Tab: terakhir aktif lebih dulu. App yang di depan saat panel dibuka ditaruh paling bawah, supaya ⏎ di baris pertama berpindah ke app lain. App yang belum terlihat aktif sejak PACE berjalan: frecency, lalu nama. ⏎ = `AppLauncher.open` (membawa ke depan; app tanpa jendela membuka jendela baru) dan mencatat pemakaian `app:<bundleID>`.
2. **Frequently Used**: urutan frecency yang sudah ada (semua jenis item), tanpa app yang ada di Running, maks. 8.
3. Begitu mengetik, perilaku lama berlaku persis.
4. Tanpa setelan baru.

## Komponen
- Core: `RunningAppInfo`, `RunningAppOrder.sorted` (`Apps/RunningAppOrder.swift`), `HomeSections.frequent` (`Search/HomeSections.swift`), diuji di `HomeSectionsTests.swift`.
- App: `AppActivationTracker` (riwayat aktivasi di memori), `LauncherResult.section`, `LauncherSearch.homeResults`, judul bagian di `ResultList`.

## Privasi
Riwayat aktivasi hanya di memori dan hilang saat PACE ditutup. Tidak ada data baru yang disimpan selain catatan pemakaian yang sudah ada (`usage` di `launcher.sqlite`).
