# Rancangan: Simulator Strategi Toko 2D

Tanggal: 2026-12-23
Status: disetujui; diubah pada tanggal yang sama dari PC ke Android dengan layar tegak

Tanda **[usulan]** berarti pilihan perancang yang belum dikonfirmasi pemilik proyek secara khusus.

## Tujuan

Game 2D tentang mengelola toko: stok, penjualan, dan pelayanan. Keseruan utamanya ada pada angka dan keputusan. Pemain harus bisa melihat mengapa sebuah keputusan berhasil atau gagal.

### Yang ingin dicapai

- Setiap hari berisi keputusan yang saling bertentangan: modal terbatas, rak terbatas, tenaga terbatas.
- Hasil buruk selalu punya penyebab yang terlihat di layar atau laporan.
- Satu hari dapat dimainkan dalam beberapa menit.

### Di luar cakupan versi pertama [usulan]

- Lebih dari satu toko, multiplayer, versi iPhone, versi PC, pinjaman tambahan, dan pesaing.
- Gambar final, musik, dan animasi rumit.

### Yang harus dihindari

- Permainan yang bergantung pada kecepatan klik. Pemain tidak melayani kasir secara manual.
- Kerugian acak yang tidak bisa diantisipasi atau dijelaskan.

## Pendekatan yang dipertimbangkan

| Pendekatan | Kelebihan | Kekurangan |
|---|---|---|
| A. Hasil langsung keluar | Paling cepat dibuat | Toko kurang hidup, penyebab sulit terlihat |
| **B. Hari disimulasikan, bisa dijeda dan dipercepat** | Sebab-akibat terlihat, keputusan tetap inti | Tampilan dan penyeimbangan lebih banyak |
| C. Waktu berjalan terus | Paling realistis | Paling sulit diseimbangkan, tidak ada jeda alami |

Dipilih oleh pemilik proyek: **B**.

## Teknologi

- Godot 4 dengan GDScript, 2D, untuk HP Android dengan layar tegak. Hasil akhirnya file `.apk`.
- Versi iPhone dapat menyusul dari project yang sama, tetapi membutuhkan Mac.
- Semua teks berbahasa Indonesia, mata uang Rupiah. [usulan]
- Gambar sementara berupa bentuk dan ikon sederhana. [usulan]

## Alur satu hari [usulan]

### 1. Pagi: persiapan, waktu berhenti

- Pemain melihat kejadian hari ini.
- Pemain membeli stok. Barang langsung masuk gudang.
- Pemain mengatur harga jual, jatah rak, dan tugas pekerja.
- Rak diisi dari gudang sampai batas jatah tanpa biaya waktu.
- Tombol "Buka Toko" memulai siang.

### 2. Siang: simulasi

- Jam toko 08.00-20.00, yaitu 720 menit permainan.
- Kecepatan 1x: 60 detik nyata per hari. Tersedia jeda, 1x, 2x, dan 4x.
- Harga dan tugas pekerja dapat diubah kapan saja, termasuk saat jeda. Harga baru berlaku untuk pembeli yang belum mengambil barang tersebut.
- Pembelian stok hanya bisa dilakukan pada pagi hari.
- Pada pukul 20.00 tidak ada pembeli baru. Antrean yang tersisa tetap dilayani sampai habis.

### 3. Malam: laporan dan peningkatan

- Laporan: pendapatan, modal barang terjual, biaya, barang kedaluwarsa, laba, dan perubahan reputasi.
- Tabel per barang: terjual, sisa, laba, dan permintaan yang gagal.
- Alasan pembeli kecewa: stok habis, harga mahal, atau antrean lama.
- Pemain dapat membeli peningkatan, lalu lanjut ke hari berikutnya.

## Aturan permainan [usulan]

Semua angka adalah nilai awal untuk diseimbangkan dan disimpan sebagai data, bukan ditulis di dalam logika.

### Barang

| Barang | Harga beli | Harga pasar | Umur (hari) | Bobot permintaan |
|---|---:|---:|---:|---:|
| Beras 1 kg | 13.000 | 15.000 | - | 3 |
| Mi instan | 2.800 | 3.500 | - | 5 |
| Telur (butir) | 2.000 | 2.500 | 10 | 4 |
| Susu | 5.500 | 7.000 | 7 | 3 |
| Roti | 4.000 | 5.500 | 3 | 4 |
| Minyak 1 L | 17.000 | 20.000 | - | 2 |
| Sabun | 3.500 | 4.500 | - | 2 |
| Air mineral | 2.500 | 4.000 | - | 4 |

- Stok dicatat per kelompok pembelian. Barang tertua dijual lebih dulu.
- Umur 3 hari berarti barang dapat dijual pada hari pembelian dan dua hari berikutnya, lalu dibuang pada malam hari ketiga.
- Rak awal memuat 80 unit total. Pemain membagi jatahnya antarbarang.
- Gudang tidak dibatasi. Modal dan umur barang sudah menjadi pembatas.

### Pembeli

- Jumlah pembeli harian: `40 x faktor reputasi x faktor kejadian`, dibulatkan.
- Faktor reputasi: `0,4 + 0,2 x reputasi`. Reputasi 3 menghasilkan faktor 1,0.
- Waktu datang acak. Peluang datang dua kali lipat pada 11.00-13.00 dan 16.00-18.00.
- Setiap pembeli mencari 1-3 jenis barang berbeda sesuai bobot permintaan, masing-masing 1-2 unit.
- Peluang membeli tiap jenis: `0,8 - 2 x (harga jual / harga pasar - 1)`, dibatasi antara 0 dan 1.
- Pemeriksaan harga dilakukan dulu, lalu stok rak. Jika stok kurang, pembeli mengambil yang tersedia dan kekurangannya dicatat sebagai stok habis.
- Pembeli dengan barang masuk antrean. Pembeli tanpa barang langsung pergi.
- Kesabaran antre: 20 menit permainan. Jika terlewati sebelum dilayani, pembeli pergi dan barang kembali ke rak.

### Pekerja

- Pemilik toko adalah pekerja pertama dan tidak digaji. Satu karyawan dapat direkrut dengan gaji Rp60.000 per hari.
- Tugas pekerja: **kasir** atau **mengisi rak**.
- Kasir melayani satu pembeli dalam 8 menit permainan. Dua kasir melayani antrean yang sama.
- Pengisi rak memindahkan hingga 10 unit per 10 menit ke barang yang raknya paling kosong terhadap jatahnya.
- Pergantian tugas berlaku setelah pekerjaan yang sedang berjalan selesai.
- Rekrut dan berhenti dilakukan pada malam hari dan berlaku besok.

### Reputasi

- Nilai 1,0-5,0, mulai dari 3,0.
- Setiap pembeli yang selesai dilayani dan mendapat seluruh barang yang dicarinya bernilai +1.
- Pembeli yang pergi karena antrean bernilai -2. Pembeli dengan kegagalan stok atau harga bernilai -1. Hanya nilai terburuk yang dihitung untuk satu pembeli.
- Perubahan malam hari: `0,3 x total nilai / jumlah pembeli`, dibatasi antara -0,3 dan +0,3.

### Kejadian

Setiap hari mulai hari ke-3 ada peluang 30% untuk satu kejadian. Kejadian diumumkan pada malam sebelumnya, sehingga pemain bisa bersiap.

- Hujan: jumlah pembeli x0,7.
- Hari gajian: jumlah pembeli x1,4.
- Harga pemasok naik: satu barang acak, harga beli x1,25 selama satu hari.

### Uang, menang, dan kalah

- Modal awal Rp1.000.000 berasal dari pinjaman.
- Sewa Rp40.000 per hari.
- Sewa dan gaji ditagih pada malam hari. Kekurangan menjadi tunggakan dan otomatis dibayar lebih dulu dari uang yang masuk.
- Pinjaman Rp1.200.000 ditagih pada malam hari ke-30, setelah biaya harian.
- **Menang:** pinjaman dan semua tunggakan lunas pada hari ke-30. Pemain boleh melanjutkan tanpa target.
- **Kalah:** uang habis dan tidak ada stok pada akhir malam, atau pinjaman tidak lunas pada hari ke-30.

### Peningkatan

- Rak tambahan: +20 unit, maksimal tiga kali, seharga Rp200.000, Rp350.000, dan Rp500.000.
- Mesin kasir cepat: waktu layanan dari 8 menjadi 6 menit, seharga Rp400.000.

## Tampilan

Layar tegak, dimainkan dengan sentuhan:

```
+--------------------------+
| Hari 5  11:40   Rep 3,8  |
| Rp 450.000               |
+--------------------------+
| ANTREAN: P1  P2  P3 KESAL|
| Pemilik  [Kasir] [Rak]   |
+--------------------------+
| Beras   12/15  Gudang 20 |
| Harga  [-] 15.000 [+]    |
|--------------------------|
| Susu     0/10   HABIS    |
| Harga  [-]  7.000 [+]    |
+--------------------------+
| 11:38 Pergi: susu habis  |
| [Jeda] [1x] [2x] [4x]    |
+--------------------------+
```

- Barang ditampilkan sebagai kartu yang bisa digulir, bukan tabel lebar.
- Angka diubah dengan tombol `-` dan `+`. Tombol yang ditahan mengulang perubahan. Keyboard tidak diperlukan.
- Sasaran sentuh minimal 48 dp. Tombol utama berada di bagian bawah.
- Isi layar tidak tertutup kamera depan atau bilah navigasi.
- Simulasi otomatis dijeda ketika aplikasi masuk ke latar belakang, dan tetap dijeda saat kembali.
- Tombol kembali Android menjeda permainan dan meminta konfirmasi sebelum keluar.
- Stok, harga, antrean, dan penyebab pembeli kecewa selalu dapat dilihat pada layar siang.
- Stok menipis dan antrean lama dibedakan dengan ikon atau teks, bukan warna saja.

## Susunan program

- **Simulasi**: aturan, uang, stok, pembeli, dan pekerja. Tidak bergantung pada tampilan. Maju per satu menit permainan.
- **Data**: daftar barang, kejadian, peningkatan, dan angka keseimbangan.
- **Tampilan**: membaca keadaan simulasi dan mengirim perintah pemain, seperti beli, ubah harga, dan ubah tugas.
- **Penyimpanan**: satu slot otomatis setiap awal pagi. Jika aplikasi dimatikan sistem di tengah hari, permainan lanjut dari pagi hari itu. File rusak menampilkan pesan dan menawarkan permainan baru tanpa menghapus file lama.
- Uang disimpan sebagai bilangan bulat Rupiah.
- Angka acak memakai seed, sehingga satu hari dapat diulang dengan hasil sama saat pengujian.

## Pengujian

- Uji otomatis untuk rumus permintaan, stok tertua, kedaluwarsa, antrean, reputasi, tunggakan, serta menang dan kalah.
- Seed dan perintah yang sama harus menghasilkan laporan yang sama pada semua kecepatan.
- Simulasi 30 hari dengan strategi sederhana dipakai untuk memeriksa keseimbangan: strategi wajar bisa menang, tidak melakukan apa pun pasti kalah.

## Diserahkan kepada pembuat

- Bentuk ikon, warna, dan tata letak rinci.
- Pembagian file dan scene Godot.
- Penyesuaian angka keseimbangan, selama aturannya tidak berubah.
