# Rancangan: Corner Store Boss

Tanggal: 2026-12-23
Status: **digantikan** oleh `2026-12-23-clicker-design.md`. Disimpan sebagai riwayat.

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

- Permainan yang dimenangkan oleh kecepatan jari. Ketukan membantu, tetapi stok, harga, dan inventaris yang tepat harus lebih menentukan.
- Meniru gambar, nama, atau karakter game lain.
- Kerugian acak yang tidak bisa diantisipasi atau dijelaskan.

## Pendekatan yang dipertimbangkan

| Pendekatan | Kelebihan | Kekurangan |
|---|---|---|
| A. Hasil langsung keluar | Paling cepat dibuat | Toko kurang hidup, penyebab sulit terlihat |
| **B. Hari disimulasikan, bisa dijeda dan dipercepat** | Sebab-akibat terlihat, keputusan tetap inti | Tampilan dan penyeimbangan lebih banyak |
| C. Waktu berjalan terus | Paling realistis | Paling sulit diseimbangkan, tidak ada jeda alami |

Dipilih oleh pemilik proyek: **B**.

Setelah versi itu jadi, pemilik proyek meminta model permainan yang lebih mirip game Tahu Bulat. Pilihannya:

| Pendekatan | Kelebihan | Kekurangan |
|---|---|---|
| **1. Campuran** | Toko terasa hidup, strategi tetap ada | Layar siang dan keseimbangan dibuat ulang |
| 2. Clicker penuh | Paling santai | Stok, harga, dan target hilang |
| 3. Gaya visual saja | Perubahan paling kecil | Pemain hanya menonton |

Dipilih oleh pemilik proyek: **1**, dengan penambahan inventaris sebagai kegiatan harian.

## Teknologi

- Godot 4 dengan GDScript, 2D, untuk HP Android dengan layar tegak. Hasil akhirnya file `.apk`.
- Versi iPhone dapat menyusul dari project yang sama, tetapi membutuhkan Mac.
- Semua teks berbahasa Indonesia, mata uang Rupiah. [usulan]
- Gambar sementara berupa bentuk dan ikon sederhana. [usulan]

## Alur satu hari [usulan]

### 1. Pagi: belanja dan persiapan, waktu berhenti

- Pemain melihat kejadian hari ini.
- Pemain belanja stok. Barang langsung masuk gudang. Permainan menyarankan jumlah belanja untuk hari ini, dan pemain boleh mengikutinya atau tidak. Tombol "Isi seperti kemarin" mengisi keranjang dengan jumlah yang dibeli kemarin, dibatasi uang yang ada.
- Pemain mengatur harga jual dan jatah rak (atau membiarkan jatah dibagi otomatis), dan memilih tugas karyawan: kasir atau rak. Tugas karyawan hanya bisa diganti pada pagi hari.
- Pemain dapat membeli inventaris baru, yang langsung bisa dipakai hari itu. Jika keranjang berasal dari saran dan belum diubah, isinya disesuaikan dengan saran terbaru. Jika tidak, stok pertama barang baru ditambahkan selama uangnya cukup. Keduanya diberitahukan.
- Pada hari pertama bagian Belanja berada di atas Inventaris, dan petunjuknya menuntun dari saran belanja ke barang baru pertama, lalu ke tombol buka toko.
- Membuka toko saat ada barang yang sama sekali tidak punya stok ditanyakan dulu.
- Rak diisi dari gudang sampai batas jatah tanpa biaya waktu.
- Tombol "Buka Toko" memulai siang.

### 2. Siang: adegan toko

- Jam toko 08.00-20.00, yaitu 720 menit permainan.
- Kecepatan 1x: 100 detik nyata per hari. Tersedia jeda, 1x, dan 2x. Kecepatan terakhir selain jeda dipakai lagi pada hari berikutnya.
- Pembeli berjalan masuk, mengambil barang di rak, antre, membayar, lalu keluar.
- Pemain mengetuk pembeli, rak, dan tombol Mode Ramai. Harga dapat diubah kapan saja lewat panel harga, yang menjeda toko selama terbuka.
- Harga baru berlaku untuk pembeli yang belum mengambil barang tersebut.
- Pada pukul 20.00 tidak ada pembeli baru. Antrean yang tersisa tetap dilayani sampai habis.

### 3. Malam: laporan dan inventaris

- Ringkasan singkat dulu: laba, pembeli dilayani, dan alasan pembeli kecewa. Rincian dapat dibuka.
- Pemain dapat membeli inventaris baru dan merekrut atau memberhentikan karyawan, lalu lanjut ke hari berikutnya.

## Aturan permainan [usulan]

Semua angka adalah nilai awal untuk diseimbangkan dan disimpan sebagai data, bukan ditulis di dalam logika.

### Barang

| Barang | Harga beli | Harga pasar | Umur (hari) | Bobot permintaan | Biaya membuka |
|---|---:|---:|---:|---:|---:|
| Beras 1 kg | 13.000 | 15.000 | - | 3 | - |
| Mi instan | 2.800 | 3.500 | - | 5 | - |
| Telur (butir) | 2.000 | 2.500 | 10 | 4 | - |
| Susu | 5.500 | 7.500 | 7 | 3 | 80.000, perlu kulkas |
| Roti | 4.000 | 6.000 | 3 | 4 | 100.000 |
| Minyak 1 L | 17.000 | 20.000 | - | 2 | 180.000 |
| Sabun | 3.500 | 5.000 | - | 2 | 110.000 |
| Air mineral | 2.500 | 4.000 | - | 4 | 50.000 |

- Stok dicatat per kelompok pembelian. Barang tertua dijual lebih dulu.
- Umur 3 hari berarti barang dapat dijual pada hari pembelian dan dua hari berikutnya, lalu dibuang pada malam hari ketiga.
- Toko mulai dengan beras, mi, dan telur. Barang lain dibuka lewat inventaris.
- Barang yang belum dibuka tidak bisa dibeli, diberi harga, atau diberi jatah rak, dan tidak dicari pembeli.
- Rak awal memuat 135 unit total.
- **Jatah otomatis** menyala sejak awal. Setiap barang yang dibuka mendapat minimal 10 unit, dan sisa rak dibagi sebanding dengan perkiraan permintaan hari itu. Kapasitas selalu dipakai penuh. Jatah dihitung lagi setiap kali barang dibuka, rak ditambah, dan hari berganti. Kelebihan isi rak kembali ke gudang.
- Mengubah jatah sendiri mematikan jatah otomatis. Pemain dapat menyalakannya lagi pada pagi hari. Pilihan ini ikut disimpan.
- Perkiraan permintaan satu barang: `jumlah pembeli hari ini x peluang barang itu dicari x rata-rata unit x peluang membeli pada harga sekarang`.
- **Saran belanja:** perkiraan permintaan x 1,2 (x 1,1 untuk barang berumur paling lama 3 hari), paling banyak sejumlah jatah rak ditambah 2 kali isi ulang 15 unit (dua kali lipat jika karyawan bertugas di rak), dikurangi stok yang ada. Uang untuk sewa dan gaji malam itu disisakan, tetapi separuh uang pagi selalu boleh dipakai supaya toko yang hampir habis uang tetap bisa berjualan. Jika uang tidak cukup, semua barang dikurangi dengan bagian yang sama. Saran tidak pernah melebihi uang yang ada. Pada hari ke-30 saran tepat sebesar perkiraan permintaan tanpa kelebihan, dan jika uangnya sudah cukup untuk biaya malam, tunggakan, dan pinjaman, saran hanya memakai kelebihannya.
- Gudang tidak dibatasi. Modal dan umur barang sudah menjadi pembatas.

### Pembeli

- Jumlah pembeli harian: `20 x faktor reputasi x faktor kelengkapan x faktor kejadian`, dibulatkan.
- Faktor reputasi: `0,7 + 0,1 x reputasi`. Reputasi 3 menghasilkan faktor 1,0.
- Faktor kelengkapan: `1 + 0,05 x jumlah barang yang dibuka di luar tiga barang awal`. Semua barang terbuka menghasilkan faktor 1,25.
- Waktu datang acak. Peluang datang dua kali lipat pada 11.00-13.00 dan 16.00-18.00.
- Setiap pembeli mencari 1-3 jenis barang berbeda dari barang yang sudah dibuka, sesuai bobot permintaan, masing-masing 1-5 unit.
- Peluang membeli tiap jenis: `1 - 4,2 x (harga jual / harga pasar - 1)`, dibatasi antara 0 dan 1. Pada harga pasar atau di bawahnya pembeli tidak pernah menolak karena harga. Harga 10% di atas pasar membuat 42% pembeli menolak.
- Pemeriksaan harga dilakukan dulu, lalu stok rak. Jika stok kurang, pembeli mengambil yang tersedia dan kekurangannya dicatat sebagai stok habis.
- Pembeli dengan barang masuk antrean. Pembeli tanpa barang langsung pergi.
- Pelayanan: 22 menit permainan per pembeli, atau 15 menit dengan mesin kasir cepat.
- Kesabaran antre: 70 menit permainan. Jika terlewati sebelum dilayani, pembeli pergi dan barang kembali ke rak.

### Pemilik dan ketukan

Pemilik adalah pemain. Pemilik selalu menjaga kasir dan melayani otomatis dengan kecepatan biasa. Ketukan menambah kecepatan, dengan batas yang tidak bergantung pada cepatnya jari:

- **Ketuk pembeli di antrean:** pelayanannya menjadi setengah waktu, dibulatkan ke atas. Jika sedang dilayani, sisa waktunya yang menjadi setengah. Setiap pembeli hanya bisa dibantu sekali.
- **Ketuk rak:** langsung memindahkan hingga 15 unit barang itu dari gudang ke rak, sampai batas jatah. Setelah itu semua rak menunggu 15 menit permainan sebelum bisa diketuk lagi. Ketukan yang tidak memindahkan apa pun tidak memulai masa tunggu.
- **Mode Ramai:** setiap pembeli yang puas mengisi meteran. Setelah 17 pembeli puas meteran penuh; ketuk tombolnya untuk mengaktifkannya selama 30 menit permainan. Selama aktif, setiap penjualan memberi bonus sebesar untungnya, sehingga untungnya dua kali lipat. Untung dihitung per pembeli saat ia membayar; penjualan yang rugi tidak memberi bonus dan tidak dipotong. Meteran kosong saat diaktifkan, tidak terisi selama aktif, dan kosong lagi setiap pagi. Mode Ramai tidak menambah pembeli.

### Karyawan

- Satu karyawan dapat direkrut. Rekrut dan berhenti dilakukan pada malam hari dan berlaku besok.
- Karyawan bekerja otomatis di tugas yang dipilih pada pagi hari.
- Di kasir: melayani antrean yang sama dengan pemilik, dengan waktu layanan yang sama.
- Di rak: memindahkan hingga 15 unit per 10 menit ke barang yang raknya paling kosong terhadap jatahnya.
- Gaji Rp15.000 per hari.

### Reputasi

- Nilai 1,0-5,0, mulai dari 3,0.
- Setiap pembeli yang selesai dilayani dan mendapat seluruh barang yang dicarinya bernilai +1.
- Pembeli yang pergi karena antrean bernilai -2. Pembeli dengan kegagalan stok atau harga bernilai -1. Hanya nilai terburuk yang dihitung untuk satu pembeli.
- Perubahan malam hari: `0,06 x total nilai / jumlah pembeli`, dibatasi antara -0,06 dan +0,06.

### Kejadian

Setiap hari mulai hari ke-3 ada peluang 30% untuk satu kejadian. Kejadian diumumkan pada malam sebelumnya, sehingga pemain bisa bersiap.

- Hujan: jumlah pembeli x0,7.
- Hari gajian: jumlah pembeli x1,4.
- Harga pemasok naik: satu barang acak yang sudah dibuka, harga beli x1,25 selama satu hari.

### Uang, menang, dan kalah

- Modal awal Rp1.000.000 berasal dari pinjaman.
- Sewa Rp123.000 per hari. Untung dari tiga barang awal belum menutup sewa, sehingga toko harus berkembang.
- Sewa dan gaji ditagih pada malam hari. Kekurangan menjadi tunggakan dan otomatis dibayar lebih dulu dari uang yang masuk.
- Pinjaman Rp1.200.000 ditagih pada malam hari ke-30, setelah biaya harian.
- **Menang:** pinjaman dan semua tunggakan lunas pada hari ke-30. Pemain boleh melanjutkan tanpa target.
- **Kalah:** uang habis dan tidak ada stok pada akhir malam, atau pinjaman tidak lunas pada hari ke-30.

### Inventaris

Dibeli pada pagi atau malam hari dan langsung berlaku. Setiap pembelian terlihat di adegan toko.

- **Barang baru:** air mineral, roti, sabun, minyak, dan susu. Masing-masing dibuka sekali dengan biaya pada tabel barang. Setelah dibuka, stoknya tetap harus dibeli. Jika jatah otomatis mati, barang baru mendapat jatah rak 25 unit: dari ruang kosong dulu, lalu satu per satu dari jatah terbesar. Kelebihan isi rak kembali ke gudang.
- **Kulkas:** Rp100.000, syarat untuk membuka susu.
- **Rak tambahan:** +30 unit, maksimal tiga kali: Rp100.000, Rp130.000, lalu Rp160.000.
- **Mesin kasir cepat:** Rp100.000, mempercepat pelayanan semua kasir dari 22 menjadi 15 menit.

Selalu ada pembelian berikutnya yang terlihat beserta kekurangan uangnya, supaya pemain punya tujuan jangka pendek.

**Uang yang aman:** layar hanya mengatakan "Uangmu cukup" jika sisa uang setelah membeli masih menutup seluruh belanja sesuai saran berikutnya, tunggakan, serta sewa dan gaji malamnya. Belanja itu memperhitungkan stok yang ada, isi keranjang, dan stok pertama barang yang dibeli. Pada malam hari yang dihitung adalah besok, dan hujan dihitung sebagai hari biasa. Jika belum aman, layar menyebut kekurangannya dan bertanya sebelum membeli; pemain tetap boleh membeli.

Mulai hari ke-27, pinjaman dan sewa sampai hari ke-30 ikut dihitung, dan layar menyuruh menabung alih-alih menyarankan pembelian.

Setelah satu pembelian, tombol beli diabaikan selama 0,35 detik supaya ketukan ganda tidak membeli barang lain.

### Sasaran keseimbangan

Diuji dengan 20 permainan otomatis selama 30 hari. Ketukan sedang berarti membantu 60% pembeli, mengisi rak, dan memakai Mode Ramai. Tiga pemain dibandingkan:

- **Pemula:** jatah otomatis, harga pasar, belanja persis sesuai saran, dan membeli inventaris termurah selama sisa uangnya masih cukup untuk saran belanja dan sewa.
- **Wajar:** jatah otomatis, menunggu sehari sebelum berkembang, memilih sendiri inventaris yang berguna, dan merekrut karyawan jika perlu.
- **Cermat:** seperti wajar, tetapi langsung berkembang pada hari pertama dengan cadangan uang dan stok yang lebih hemat.

Sasarannya:

- Tidak melakukan apa pun selalu kalah.
- Pemain yang persis mengikuti layar (saran belanja dan semua inventaris yang dinyatakan cukup) menang sedikitnya 13 kali dengan ketukan sedang, apa pun yang dikerjakannya lebih dulu.
- Pemula menang pada 5-13 permainan tanpa ketukan, dan 13-19 permainan dengan ketukan sedang.
- Pemain cermat jelas lebih kaya daripada pemula, dengan maupun tanpa ketukan.
- Pemain wajar dengan ketukan sedang menang lebih sering dan lebih kaya daripada tanpa ketukan. Uang tengahnya sebelum pinjaman ditagih sekitar Rp1,7-2,3 juta, supaya target tetap menegangkan.
- Strategi buruk dengan ketukan sempurna menang paling banyak sekitar 8 kali. Yang dimaksud buruk: tidak pernah membuka barang, atau harga 20-30% di atas pasar.
- Membuka barang baru secara bertahap lebih baik daripada bertahan dengan tiga barang awal.
- Harga 10% di atas pasar adalah pertukaran, bukan pilihan yang selalu lebih baik.
- Hari pertama dengan saran belanja berakhir impas sampai untung kecil.
- Tidak ada inventaris yang jelas merugikan bagi pemain pada umumnya.
- Pembelian pertama terjangkau paling lambat hari ke-4, lalu ada pembelian baru setiap beberapa hari sampai sekitar hari ke-20.
- Pada 1x, pembeli datang tiap 2,5-5 detik (rata-rata sepanjang permainan) dan tidak lebih cepat dari 2,3 detik pada hari biasa di akhir permainan, dilayani 2-4 detik, dan sabar menunggu minimal 6 detik.

Perbandingan lengkap dapat dijalankan dengan `tests/balance_report.gd`.

## Tampilan

Layar tegak, dimainkan dengan sentuhan. Layar siang:

```
+--------------------------+
| Hari 5  11:40 Rp 450.000 |
+--------------------------+
| [Beras 12][Mi 3][Telur 8]|
|                          |
|   (o)   (o)              |
|                          |
| KASIR (o) (o) (o)kesal   |
|   +Rp 7.000              |
+--------------------------+
| Mode Ramai [#####---]    |
| [Harga] [Jeda] [1x] [2x] |
+--------------------------+
```

- Adegan toko digambar sendiri dari bentuk sederhana dengan gaya warung Indonesia yang ceria.
- Rak menampilkan sisa isi dan sisa gudang. Rak kosong dan hampir kosong diberi tanda teks.
- Pembeli menampilkan suasana hati lewat bentuk wajah dan ikon, bukan warna saja. Pembeli yang pergi menunjukkan alasannya.
- Setiap penjualan memunculkan jumlah uang yang masuk. Ketukan selalu mendapat balasan visual, termasuk saat tidak berpengaruh.
- Pagi dan malam memakai kartu yang bisa digulir. Angka diubah dengan tombol `-` dan `+`. Tombol yang ditahan mengulang perubahan.
- Sasaran sentuh minimal 48 dp. Tombol utama berada di bagian bawah.
- Isi layar tidak tertutup kamera depan atau bilah navigasi.
- Simulasi otomatis dijeda ketika aplikasi masuk ke latar belakang, dan tetap dijeda saat kembali.
- Tombol kembali Android menjeda permainan dan meminta konfirmasi sebelum keluar.

## Susunan program

- **Simulasi**: aturan, uang, stok, pembeli, dan pekerja. Tidak bergantung pada tampilan. Maju per satu menit permainan.
- **Data**: daftar barang, kejadian, peningkatan, dan angka keseimbangan.
- **Tampilan**: membaca keadaan simulasi dan mengirim perintah pemain, seperti beli, ubah harga, ketuk pembeli, dan ketuk rak.
- **Penyimpanan**: satu slot otomatis pada awal pagi, saat malam tiba, setelah setiap perubahan pada malam hari, dan saat menang. Permainan lanjut dari pagi, malam, atau layar menang yang sama tanpa menghitung malam dua kali. Jika aplikasi dimatikan sistem di tengah hari, permainan lanjut dari pagi hari itu. Kekalahan menghapus simpanan, kecuali file rusak yang tidak bisa disisihkan. File rusak menampilkan pesan dan menawarkan permainan baru tanpa menghapus file lama.
- Uang disimpan sebagai bilangan bulat Rupiah.
- Angka acak memakai seed, sehingga satu hari dapat diulang dengan hasil sama saat pengujian.
- Simpanan memakai versi 2 dan mencatat fasenya. Simpanan versi 2 tanpa fase dianggap dibuat pada pagi hari. Simpanan versi lama dianggap rusak.

## Pengujian

- Uji otomatis untuk rumus permintaan, stok tertua, kedaluwarsa, antrean, reputasi, tunggakan, serta menang dan kalah.
- Seed dan perintah yang sama harus menghasilkan laporan yang sama pada semua kecepatan.
- Simulasi 30 hari dengan strategi sederhana dipakai untuk memeriksa keseimbangan: strategi wajar bisa menang, tidak melakukan apa pun pasti kalah.

## Diserahkan kepada pembuat

- Bentuk ikon, warna, dan tata letak rinci.
- Pembagian file dan scene Godot.
- Penyesuaian angka keseimbangan, selama aturannya tidak berubah.
