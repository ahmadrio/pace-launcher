# Desain Tahap 26: Reindex Aplikasi dan Notifikasi Pembaruan

## Maksud
Pace: "bisakah kamu tambahkan fitur: reindexing aplikasi, notifikasi jika ada pembaruan aplikasi pace-launcher" (14 Des 2026). Pace menyetujui rencana Claude tanpa koreksi, jadi semua keputusan di dokumen ini adalah **keputusan Claude** dan bisa dikoreksi.

## Temuan
- Indeks app sudah dipindai ulang saat launcher dibuka kalau umurnya lebih dari 60 detik, tetapi tidak bisa dipaksa. `IconCache` menyimpan ikon selama PACE berjalan, jadi ikon app yang diperbarui tetap yang lama.
- Cek update harian sudah ada (tahap 23), tetapi versi baru hanya diumumkan lewat HUD 6 detik, sekali per versi. Penanda yang menetap ada di menu bar, dan ikon itu disembunyikan di Mac Pace.
- App self-signed tanpa notarisasi diterima Notification Center (app percobaan, macOS 27.2). Syaratnya app terdaftar di LaunchServices sebagai app terpasang: dari `/private/tmp` permintaan izin gagal dengan `UNErrorDomain 1`, dari `~/Applications` dialog izin muncul.
- Selama dialog izin belum dijawab, `authorizationStatus` sudah `.denied`.

## Sasaran, bukan sasaran, anti-sasaran
- **Sasaran**
  - Perintah "Reindex Applications" yang memindai saat itu juga, menyegarkan ikon, dan menyebut hasilnya.
  - Versi baru diumumkan lewat notifikasi macOS yang tetap ada di Notification Center.
- **Bukan sasaran**
  - Memantau folder Applications terus-menerus (FSEvents).
  - Mengunduh atau memasang update.
- **Anti-sasaran**
  - Dialog izin muncul saat tidak ada yang perlu diberitahukan.
  - Versi baru tidak diumumkan sama sekali karena izin notifikasi tidak ada.
  - URL dari jawaban GitHub atau isi notifikasi dibuka.

## Pendekatan yang dipertimbangkan
- **Reindex:** perintah manual (dipilih), pemantau folder otomatis (proses tambahan untuk kasus yang sudah ditangani pemindaian saat launcher dibuka), atau tombol di Settings (lebih jauh dijangkau).
- **Notifikasi:** Notification Center (dipilih), HUD yang lebih lama (tetap hilang sendiri), atau dialog (mengganggu pekerjaan).

## Desain
- **Reindex.** Panel tetap terbuka dan footer menampilkan "Indexed 143 applications · 2 added, 1 removed". Kalau panel sudah ditutup, HUD menampilkan teks yang sama. Kalau pemindaian lain sedang berjalan, satu pemindaian baru menyusul.
- **Pengumuman.** Diizinkan → notifikasi. Ditolak → HUD. Belum ditanya → HUD langsung dan izin diminta; kalau diizinkan, notifikasi menyusul. Notifikasi yang gagal dikirim diganti HUD.
- **Notifikasi.** "PACE Launcher 1.1.0 is available" / "You have 1.0.1. Click to open the download page.", tombol "Download". Satu identifier, jadi versi yang lebih baru menggantikan yang lama. Notifikasi dihapus begitu PACE sudah versi terbaru.
- **Klik** memanggil `openDownloadPage()`, yang membangun URL dari konstanta repo dan tag yang tersimpan.
- **Settings › General › Updates** menampilkan status izin dengan tombol "Allow Notifications…" (belum ditanya) atau "Open Settings…" (ditolak).
