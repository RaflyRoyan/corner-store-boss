# Corner Store Boss

Game clicker toko 2D untuk Android dengan layar tegak. Ketuk toko untuk memanggil pembeli, lalu kembangkan warung kecil menjadi supermarket.

## Cara bermain

1. **Ketuk** di mana saja di adegan toko. Pembeli datang, mengambil barang, membayar, lalu pulang.
2. **Tekan tombol Upgrade** untuk membeli di tab Barang dan Toko. Tahan tombolnya untuk membeli terus. Jika muncul "Toko penuh", pesannya menyebut apa yang melonggarkan toko.
3. **Aktifkan Mode Ramai** saat meterannya penuh supaya pendapatan dua kali lipat untuk sementara.
4. **Naik kelas** di tab Naik Kelas setelah syaratnya terpenuhi. Tampilan toko berubah dan semua pendapatan menjadi dua kali lipat.

Belum tahu harus membeli apa? Panel upgrade terbuka di baris bertanda **Saran**, yaitu langkah berikutnya yang paling menguntungkan. Pemain yang hanya menuruti saran ini, dengan 4 ketukan per detik, mencapai Toko Kelontong dalam sekitar 7 menit dan Minimarket dalam sekitar 34 menit.

Setelah ada karyawan, toko tetap menghasilkan uang saat aplikasi ditutup, paling lama 4 jam.

Permainan disimpan otomatis setiap 10 detik, tidak lama setelah membeli, dan saat aplikasi ditinggalkan. Simpanan baik sebelumnya disimpan sebagai cadangan dan dipakai jika berkas utama hilang atau rusak.

## Memasang di HP

Salin `build/CornerStoreBoss.apk` ke HP Android 7.0 atau lebih baru (64-bit), buka berkasnya, lalu izinkan pemasangan dari sumber tidak dikenal.

## Pengembangan

Membutuhkan Godot 4.8 edisi standar. Buka folder ini dari Godot, lalu tekan F5.

| Folder | Isi |
|---|---|
| `sim/` | Aturan permainan, tanpa ketergantungan pada tampilan |
| `ui/` | Layar utama, adegan toko, dan huruf Baloo 2 (lisensi OFL) |
| `tests/` | Test otomatis dan pemain otomatis untuk mengecek tempo |
| `docs/` | Rancangan dan rencana |

Semua angka permainan ada di `sim/balance.gd`. Setelah mengubahnya, jalankan test dari Git Bash:

```bash
bash tests/run.sh
bash tests/run.sh test_shop.gd
```

Test tempo memainkan permainan berjam-jam dengan pemain otomatis, jadi semua test butuh sekitar setengah menit. Laporan tempo lengkap bisa dibaca dengan:

```bash
godot --headless --path . -s tests/balance_report.gd
```

## Membuat APK

Pasang export template Godot 4.8, Android SDK dengan build-tools 36.1.0, dan JDK 17 atau lebih baru. Isi path-nya di pengaturan editor Godot, lalu jalankan:

```bash
godot --headless --path . --export-debug "Android" build/CornerStoreBoss.apk
```

APK ini memakai kunci debug. Untuk Play Store dibutuhkan kunci rilis sendiri dan format AAB.
