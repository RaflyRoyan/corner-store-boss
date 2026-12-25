# Rancangan: Corner Store Boss, versi clicker

Tanggal: 2026-12-23
Status: disetujui

Menggantikan rancangan strategi dan rancangan campuran. Bagian bertanda **[usulan]** adalah pilihan perancang.

## Tujuan

Game santai untuk HP: ketuk layar, pembeli berdatangan, toko makin ramai dan makin besar. Pemilik proyek meminta cara main yang mirip game Tahu Bulat, tanpa membeli stok. Gambar, nama, dan karakter tetap buatan sendiri.

### Yang ingin dicapai

- Pemain langsung paham dalam lima detik: ketuk, orang datang, uang masuk.
- Makin sering diketuk, makin banyak orang di toko, dan itu terlihat.
- Selalu ada pembelian berikutnya yang hampir terjangkau.
- Memilih peningkatan adalah keputusan nyata, bukan sekadar membeli yang termurah.

### Di luar cakupan

- Stok, harga jual, kedaluwarsa, hari, laporan malam, reputasi, sewa, gaji, dan pinjaman.
- Iklan, pembelian dengan uang asli, akun, papan peringkat, dan suara.

### Yang harus dihindari

- Layar yang harus dibaca dulu sebelum bermain.
- Hukuman. Uang tidak pernah berkurang selain untuk membeli, dan pemain tidak bisa kalah.
- Peningkatan yang tidak terasa bedanya.

## Pendekatan

| Pendekatan | Kelebihan | Kekurangan |
|---|---|---|
| Campuran strategi dan ketukan | Keputusan harian dalam | Terlalu banyak langkah sebelum bermain |
| **Clicker penuh** | Langsung main, cocok untuk HP | Strategi lebih ringan, butuh banyak peningkatan |

Dipilih oleh pemilik proyek: **clicker penuh**, setelah versi campuran selesai dibuat.

## Cara main

- **Ketuk** di mana saja di adegan toko: pembeli datang. Satu ketukan mendatangkan satu pembeli pada awal permainan.
- **Pembeli** mengambil barang, antre, membayar, lalu pergi sendiri. Mereka tidak pernah marah.
- **Kapasitas toko** membatasi jumlah pembeli di dalam. Saat penuh, ketukan tidak menambah pembeli dan layar menunjukkan "Toko penuh". Artinya kasir perlu dipercepat.
- **Uang** dipakai membeli peningkatan yang langsung berlaku.
- **Karyawan** mendatangkan pembeli secara otomatis, sehingga toko tetap berjalan tanpa ketukan.
- **Mode Ramai** terisi dari pembeli yang selesai dilayani. Setelah penuh, ketuk tombolnya: untuk sementara setiap penjualan bernilai dua kali lipat dan pembeli datang lebih banyak.
- **Saat aplikasi ditutup**, karyawan tetap menghasilkan sebagian dari penghasilan otomatis, sampai batas 4 jam. Saat kembali, pemain melihat jumlah yang terkumpul. [usulan]

## Peningkatan [usulan]

Biaya naik bertahap setiap tingkat. Semua angka ada di `sim/balance.gd`.

- **Barang** (8): beras, mi, telur, air mineral, roti, sabun, susu, minyak. Tiga pertama terbuka sejak awal. Yang lain dibuka dengan uang. Menaikkan tingkat barang menaikkan harga jualnya. Pada tingkat 10, 25, 50, lalu setiap 25 tingkat, nilainya melonjak dua kali lipat.
- **Kasir cepat:** melayani lebih cepat.
- **Meja kasir tambahan:** sampai tiga kasir.
- **Promosi:** satu ketukan mendatangkan lebih banyak pembeli.
- **Karyawan:** pembeli datang otomatis lebih sering.
- **Perluasan toko:** kapasitas pembeli bertambah.
- **Keranjang belanja:** setiap pembeli mengambil lebih banyak barang.
- **Pesta Mode Ramai:** Mode Ramai lebih lama.
- **Penjaga malam:** penghasilan saat aplikasi ditutup lebih besar.

### Angka akhir barang

Biaya dari tingkat L ke L+1 = biaya dasar x L x 1,11^(L-1), dibulatkan ke tiga angka pertama. Tingkat tertinggi menurut kelas: 25, 60, 110, 200.

| Barang | Harga awal | Naik per tingkat | Diambil | Biaya membuka | Biaya dasar |
|---|---|---|---|---|---|
| Beras 1 kg | Rp15.000 | Rp2.000 | 0,25 | terbuka | Rp150.000 |
| Mi instan | Rp3.500 | Rp500 | 0,9 | terbuka | Rp80.000 |
| Telur | Rp2.500 | Rp400 | 0,6 | terbuka | Rp60.000 |
| Air mineral | Rp4.000 | Rp500 | 0,7 | Rp500.000 | Rp100.000 |
| Roti | Rp6.000 | Rp800 | 0,5 | Rp2.500.000 | Rp120.000 |
| Sabun | Rp8.000 | Rp1.000 | 0,4 | Rp6.000.000 | Rp140.000 |
| Susu | Rp9.000 | Rp1.200 | 0,4 | Rp15.000.000 | Rp160.000 |
| Minyak 1 L | Rp20.000 | Rp2.500 | 0,25 | Rp35.000.000 | Rp200.000 |

"Diambil" adalah rata-rata jumlah per pembeli tanpa tambahan keranjang. Pembeli yang tidak memilih apa pun mengambil satu barang acak.

### Angka akhir peningkatan

Nilai naik tetap setiap tingkat. Biaya tingkat berikutnya = biaya dasar x kelipatan^tingkat.

| Peningkatan | Awal | Per tingkat | Satuan | Biaya dasar | Kelipatan | Tingkat tertinggi per kelas |
|---|---|---|---|---|---|---|
| Kasir cepat | 2 | +0,3 | pembeli per detik di setiap kasir | Rp80.000 | 2 | 8, 16, 24, 32 |
| Meja kasir tambahan | 1 | +1 | kasir | Rp700.000 | 1000 | 1, 1, 2, 2 |
| Promosi | 1 | +0,1 | pembeli per ketukan | Rp200.000 | 2,1 | 5, 10, 18, 26 |
| Karyawan | 0 | +0,5 | pembeli otomatis per detik | Rp150.000 | 1,95 | 6, 12, 20, 30 |
| Perluasan toko | 8 | +2 | pembeli di dalam toko | Rp150.000 | 2 | 6, 11, 19, 26 |
| Keranjang belanja | 1 | +0,1 | kali jumlah belanja | Rp500.000 | 2 | 5, 10, 20, 30 |
| Pesta Mode Ramai | 10 | +1,5 | detik Mode Ramai | Rp400.000 | 2,5 | 4, 8, 12, 20 |
| Penjaga malam | 0,2 | +0,05 | bagian penghasilan saat aplikasi ditutup | Rp250.000 | 4 | 3, 6, 9, 12 |

### Alur pembeli

- Pembeli memilih barang selama 1,5 detik, lalu dilayani menurut urutan oleh kasir yang kosong. Pada awal permainan layanan berlangsung 0,5 detik.
- Karena memilih barang butuh tempat, kapasitas ikut membatasi jumlah pembeli per detik. Toko penuh dengan kasir sibuk berarti kasir perlu dipercepat; toko penuh dengan kasir menganggur berarti toko perlu diperluas; toko lengang berarti perlu promosi atau karyawan.
- Mode Ramai mendatangkan 1,5 kali pembeli dan menggandakan nilai penjualan. Meteran tidak terisi selama Mode Ramai.
- Pecahan pembeli dari promosi dan karyawan disimpan, bukan dibulatkan.

### Tujuan berikutnya

Selalu ada satu tujuan yang tampil: gambar, nama, batang kemajuan, dan uang yang masih kurang. Aturannya ada di `sim/goal.gd` dan diuji.

- Calonnya adalah semua barang dan peningkatan. Yang dipilih memberi tambahan penghasilan terbesar per rupiah, termasuk barang yang dituju sampai lonjakan harga berikutnya dan pembelian yang baru berguna bersama pembelian lain.
- Jika tidak ada pembelian yang balik modal sebelum tabungan untuk kelas berikutnya cukup, tujuannya menjadi syarat kelas yang termurah, lalu biaya kelasnya.
- Dihitung ulang sekali per detik dan segera setelah tercapai. Tujuan lama dipertahankan kecuali yang baru sedikitnya 1,3 kali lebih baik.
- Tujuan tidak ikut disimpan, karena bisa dipilih ulang dari keadaan toko.

"Toko penuh" adalah pesan terpisah yang hanya muncul selama toko benar-benar penuh dan menyebut peningkatan yang melonggarkannya. "Saatnya naik kelas" hanya muncul jika kelasnya bisa dibeli; jika belum, pesannya menyebut syarat atau uang yang kurang.

## Kelas toko

Warung, Toko Kelontong, Minimarket, Supermarket. Naik kelas dibeli dengan uang setelah syarat tingkat peningkatan terpenuhi. Setiap kelas mengubah tampilan toko, menggandakan pendapatan, dan membuka tingkat peningkatan yang lebih tinggi. Setelah Supermarket, peningkatan tetap bisa dinaikkan.

| Kelas | Biaya | Syarat tingkat | Kali pendapatan | Pembeli untuk Mode Ramai |
|---|---|---|---|---|
| Warung | - | - | 1 | 150 |
| Toko Kelontong | Rp25.000.000 | Kasir cepat 6, Karyawan 5, Mi instan 22, Air mineral 20 | 2 | 500 |
| Minimarket | Rp30.000.000.000 | Kasir cepat 13, Karyawan 12, Beras 1 kg 56, Roti 56 | 4 | 1.200 |
| Supermarket | Rp500.000.000.000 | Meja kasir tambahan 2, Perluasan toko 16, Susu 92, Minyak 1 L 92 | 8 | 2.000 |

Syarat hanya berisi peningkatan yang memang menguntungkan. Penjaga malam tidak pernah menjadi syarat.

## Sasaran tempo

Diuji dengan pemain otomatis yang mengetuk 4 kali per detik:

- Pembelian pertama dalam 15 detik.
- Selama 10 menit pertama, ada pembelian baru paling lama setiap 40 detik.
- Toko Kelontong setelah 8-12 menit, Minimarket setelah 35-50 menit, Supermarket setelah 2-3 jam bermain aktif.
- Pada pertengahan permainan, penghasilan tanpa ketukan 30-50% dari penghasilan dengan ketukan.
- Memilih peningkatan dengan cermat mencapai kelas berikutnya setidaknya 15% lebih cepat daripada selalu membeli yang termurah.
- Pemain yang hanya menuruti tujuan di layar mencapai Toko Kelontong paling lama 12 menit dan Minimarket paling lama 50 menit.
- Setiap jenis peningkatan pernah menjadi pilihan terbaik pada suatu waktu.

Hasil pengukuran (seed 1, `tests/balance_report.gd`):

| Pemain | Pembelian pertama | Jeda terlama 10 menit pertama | Kelontong | Minimarket | Supermarket |
|---|---|---|---|---|---|
| Hanya menuruti tujuan | 7,6 dtk | 36 dtk | 7,1 mnt | 34 mnt | 111 mnt |
| Cermat, menabung untuk kelas | 7,6 dtk | 36 dtk | 8,5 mnt | 37 mnt | 138 mnt |
| Balik modal tercepat | 7,6 dtk | 36 dtk | 8,8 mnt | 54 mnt | lebih dari 210 mnt |
| Selalu termurah | 6,6 dtk | 15 dtk | 15,6 mnt | 68 mnt | lebih dari 210 mnt |
| Cermat, 8 ketukan per detik | 7,5 dtk | 36 dtk | 7,8 mnt | 35 mnt | 120 mnt |
| Berhenti mengetuk setelah karyawan pertama | 7,6 dtk | 49 dtk | 16 mnt | 70 mnt | lebih dari 210 mnt |

- Sasaran waktu kelas dipenuhi oleh pemain cermat. Pemain yang selalu membeli termurah memang jauh lebih lambat.
- Penghasilan tanpa ketukan pada pertengahan permainan sekitar 34-37% dari penghasilan dengan ketukan.
- Penjaga malam hanya menjadi pilihan terbaik bagi pemain yang menutup aplikasi, karena tidak memengaruhi permainan aktif.

Ketukan dihitung paling banyak 12 kali per detik, supaya alat ketuk otomatis tidak merusak permainan.

## Tampilan

```
+--------------------------+
| (Rp) Rp 1,25 jt      [o] |
|      +Rp 3.200 per detik |
+--------------------------+
|  rak, kasir, pembeli     |
|  (o)(o)(o)(o)(o)(o)      |
|   KETUK DI MANA SAJA     |
|                          |
+--------------------------+
| [^ Upgrade     ] [Mode ] |
| [  3 bisa dibeli] [Ramai] |
+--------------------------+
```

Perombakan 2026-12-25 atas permintaan pemilik proyek: upgrade tidak lagi selalu tampil, karena menghalangi permainan utama.

- Toko mengisi sedikitnya 74% tinggi layar. Di bawahnya hanya ada dua tombol: Upgrade dan Mode Ramai.
- Tombol Upgrade menulis berapa yang bisa dibeli atau uang yang kurang, dan menjadi kuning saat ada yang bisa dibeli.
- Panel upgrade naik dari bawah, terbuka di baris yang disarankan, dan ditutup dengan X, ketukan di luar panel, atau tombol kembali. Uang dan rak tetap terlihat, dan toko tetap berjalan. Setelah naik kelas panel menutup sendiri.
- Pada dialog berbahaya, tombol yang aman berada di atas dan paling menonjol.
- Huruf Baloo 2 (lisensi OFL, di `ui/font/`), dengan angka selebar sama.

- Satu layar utama. Saat panel tertutup, adegan toko selalu bisa diketuk, termasuk dengan beberapa jari.
- Setiap ketukan langsung mendapat balasan di titik yang disentuh.
- Setiap penjualan memunculkan uang. Saat sangat ramai, efek digabung supaya tetap terbaca dan lancar.
- Pembeli yang tidak muat digambar tetap dihitung dan ditunjukkan sebagai jumlah.
- Tombol beli menunjukkan biaya dan perubahan nilainya, misalnya "Rp 3.500 jadi Rp 4.000". Tombol yang ditahan membeli berulang.
- Tahanan berhenti jika jari bergeser keluar tombol, daftar digulir, tab berganti, dialog terbuka, atau aplikasi ditinggalkan, dan tidak berlanjut sebelum ditekan lagi. Tekanan yang menghentikan daftar yang masih meluncur tidak membeli.
- Daftar yang sedang terbuka tidak pernah bergulir sendiri. Hanya membuka panel atau tab yang menggulirnya.
- Pada layar 720x1280 sedikitnya empat baris daftar terlihat utuh.
- Petunjuk membeli hanya menunjuk tombol beli yang terlihat utuh. Petunjuk muncul lagi setelah memulai dari awal.
- Menghapus kemajuan butuh dua langkah: tombol di pengaturan, lalu tombol di tempat lain yang harus ditahan 1,5 detik.
- Kecepatan gambar dibatasi 60 per detik supaya baterai hemat.
- Angka besar disingkat: jt, M, T. Di atas seribu triliun ditulis misalnya "Rp 7.800 T".
- Sasaran sentuh minimal 48 dp, aman dari kamera depan, status tidak hanya dibedakan warna.
- Tombol kembali Android meminta konfirmasi sebelum keluar.

## Simpanan

Otomatis setiap 10 detik, setelah pembelian (paling sering tiap 3 detik, dan saat tombol dilepas jika ditahan), saat dialog terbuka jika ada pembelian yang belum tersimpan, dan saat aplikasi masuk ke latar belakang. Berkas baru, sehingga simpanan versi lama tidak dianggap rusak. Jam HP yang dimundurkan tidak memberi atau mengurangi uang. Pembeli yang sedang berada di toko ikut disimpan, sehingga permainan berlanjut persis dari titik yang sama.

Simpanan baik sebelumnya disimpan sebagai cadangan (`toko.cadangan.json`). Jika berkas utama hilang, kosong, atau rusak, permainan dilanjutkan dari cadangan dan pemain diberi tahu. Penghasilan luring dihitung sejak waktu cadangan itu. Berkas yang tidak bisa dimuat tidak pernah menjadi cadangan. "Mulai dari awal" menghapus keduanya.

## Susunan program

- **`sim/`**: aturan tanpa node, maju dengan langkah tetap 0,1 detik, uang berupa bilangan bulat, dan hasil bisa diulang dengan seed.
- **`ui/`**: membaca aturan dan mengirim perintah. Animasi tidak memengaruhi hasil.
