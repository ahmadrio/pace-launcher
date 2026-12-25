# Tahap 31: tampilan Liquid Glass

**Permintaan Pace (25 Des 2026):** "karena min macos 26 keatas, bisa bantu ubah ke modern stylenya menggunakan yg terbaru misal glossy atau liquid glass gitu dan lain-lain."

Semua keputusan di bawah adalah pilihan Claude.

## Sebelum
- Panel launcher sudah `NSGlassEffectView`, tetapi tint 50–85% membuatnya tampak buram. Kolom cari, daftar, dan footer dipisah garis.
- Settings, Notes, editor snippet, dan Welcome memakai tata letak buatan sendiri dengan kotak `.quaternary`.

## Aturan (HIG Liquid Glass)
1. Kaca hanya untuk lapisan navigasi dan kontrol: panel, sidebar, toolbar, tombol, HUD. Baris dan kartu memakai isian biasa.
2. Tidak ada kaca di atas kaca. Isi panel launcher tidak memakai `.glassEffect`.
3. Hanya aksi utama yang berwarna (`.glassProminent`).
4. Komponen sistem lebih dulu (`NavigationSplitView`, `Form`, toolbar), supaya Reduce Transparency, Increase Contrast, dan setelan kaca macOS berlaku sendiri.

## Sesudah
1. **Launcher:** sudut lebih besar, garis pemisah diganti isi yang memudar di bawah kolom cari dan footer (buatan sendiri, karena efek tepi gulir sistem tampak sebagai pita warna lain di dalam kaca), pilihan baris mengilap, pratinjau clip dalam kartu, teks tersier dinaikkan ke sekunder supaya terbaca di kaca yang lebih bening.
2. **Kepadatan kaca bawaan diturunkan** untuk semua preset: Default 40%, Midnight 50%, Paper 50%, Sunset 30%, Graphite 55%. Tema yang masih memakai angka preset lama ikut pindah; tema Custom dan angka yang diubah sendiri tidak disentuh.
3. **Settings:** `NavigationSplitView` dengan sidebar kaca dan `Form` bergaya System Settings.
4. **Notes:** tombol di toolbar kaca sistem.
5. **Editor snippet dan Welcome:** `Form`/kartu baru dengan tombol kaca.

## Tidak diubah
- Island di notch tetap hitam, karena harus menyatu dengan notch fisik.
- Perilaku keyboard, urutan hasil, data, dan identifier Accessibility.
- Ikon app: format berlapis Icon Composer membutuhkan Xcode (`actool`), sedangkan proyek ini hanya memakai Command Line Tools.
