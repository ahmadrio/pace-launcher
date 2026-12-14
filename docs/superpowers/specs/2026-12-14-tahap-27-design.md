# Desain Tahap 27: Update Terpasang Otomatis Setelah Klik Download

## Maksud
Pace, setelah rilis v1.1.0: "harusnya otomatis terinstall jika sudah klik download" (14 Des 2026). Ini mengganti keputusan tahap 23 ("PACE hanya membuka halaman rilis; tidak pernah mengunduh atau memasang"). Detail di bawah adalah **keputusan Claude** dan bisa dikoreksi.

## Temuan (app percobaan, macOS 27.2)
- App self-signed di `/Applications` bisa mengganti bundelnya sendiri dan membuka versi barunya, tanpa dialog App Management dan tanpa Open Anyway. Hasilnya sama untuk salinan yang membawa `com.apple.quarantine` dari browser.
- Designated requirement PACE memuat bundle ID dan sertifikat. Versi baru yang ditandatangani lain (`-67050`) atau diubah (`-67030`) ditolak `SecStaticCodeCheckValidity`.

## Sasaran, bukan sasaran, anti-sasaran
- **Sasaran:** satu klik (notifikasi, menu bar, launcher, Settings, dialog) mengunduh, memeriksa, memasang, dan membuka ulang PACE.
- **Bukan sasaran:** memasang tanpa klik; update delta; kembali ke versi lama.
- **Anti-sasaran**
  - App yang tidak ditandatangani sertifikat PACE terpasang. Gatekeeper tidak memeriksa unduhan ini, jadi pemeriksaan PACE adalah satu-satunya penjaga.
  - Update gagal meninggalkan Mac tanpa PACE.
  - Teks yang belum disimpan hilang karena PACE dibuka ulang.

## Pendekatan yang dipertimbangkan
- **Updater sendiri memakai DMG rilis** (dipilih): tanpa dependensi, proses rilis tidak berubah.
- **Sparkle:** matang, tetapi menambah framework, kunci EdDSA, dan appcast untuk kebutuhan yang kecil.
- **Membuka DMG di Finder:** pengguna masih harus menyeret app dan menekan Open Anyway.

## Desain
1. **Unduh** `PACE-Launcher-<versi>.dmg`. URL dibangun dari konstanta repo dan tag, tidak pernah dari jawaban GitHub.
2. **Salin** app dari DMG (dipasang read-only, tersembunyi) ke folder sementara di volume yang sama.
3. **Periksa salinan itu:** folder sungguhan (bukan symlink), tanda tangan memenuhi designated requirement PACE yang sedang berjalan, dan versinya sama dengan rilis yang ditawarkan serta lebih baru dari yang berjalan.
4. **Tunggu** kalau editor snippet terbuka atau ada skrip berjalan, dengan pesan singkat.
5. **Ganti** bundel secara atomik (`replaceItemAt`), keluar seperti biasa (catatan dan backup tersimpan), lalu buka ulang dari path yang sama. Setelah terbuka, HUD menyebut versi baru.
- **Gagal:** PACE lama tetap utuh dan berjalan. Dialog menyebut alasannya dan menawarkan halaman rilis.
- **Tidak bisa mengganti diri** (dibuka dari DMG, App Translocation, atau folder yang tidak bisa ditulis): klik membuka halaman rilis seperti dulu.
