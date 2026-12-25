# Corner Store Boss Implementation Plan

> **Digantikan** oleh versi clicker: `docs/superpowers/specs/2026-12-23-clicker-design.md` dan `docs/superpowers/plans/2026-12-23-clicker.md`. Rencana ini hanya disimpan sebagai catatan.

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Membuat versi pertama game strategi toko 2D yang bisa dimainkan 30 hari di HP Android dengan layar tegak.

**Architecture:** Simulasi murni (`sim/`) maju per satu menit permainan dan tidak mengenal node tampilan. Tampilan (`ui/`) hanya membaca `ShopState` dan mengirim perintah lewat `Game`. Semua angka keseimbangan ada di `sim/balance.gd`.

**Tech Stack:** Godot 4.8 (edisi standar), GDScript, penguji headless buatan sendiri tanpa addon.

**Spec:** `docs/superpowers/specs/2026-12-23-corner-store-boss-design.md`

## Global Constraints

- Android, 2D, orientasi tegak, ukuran dasar 720x1280, stretch mode `canvas_items`, aspect `expand`, renderer `gl_compatibility`.
- Semua kontrol memakai sentuhan. Sasaran sentuh minimal 96 piksel pada ukuran dasar (48 dp pada layar selebar 360 dp).
- Semua teks yang dilihat pemain berbahasa Indonesia. Uang tampil sebagai `Rp 450.000`.
- Uang selalu `int` Rupiah. Hasil perkalian pecahan dibulatkan dengan `roundi`.
- Berkas di `sim/` memakai `RefCounted` dan tidak boleh merujuk `Node`, `Input`, atau `Time`.
- Angka acak hanya dari `RandomNumberGenerator` milik `ShopState`.
- Angka aturan hanya boleh ditulis di `sim/balance.gd`; nilainya disalin persis dari spec.
- Status penting ditandai teks atau ikon, bukan warna saja.

## Review Focus

1. Pemain memasukkan jumlah beli nol, negatif, atau melebihi uang: ditolak tanpa mengubah uang dan stok (Task 2).
2. Pemain mengurangi jatah rak di bawah isi sekarang: kelebihan kembali ke gudang, tidak hilang (Task 2).
3. Tidak ada pekerja di kasir sampai toko tutup: hari tetap berakhir karena antrean habis kesabaran (Task 4).
4. Hari tanpa pembeli yang menghasilkan pembagian nol: reputasi tidak berubah (Task 5).
5. File simpanan rusak atau terpotong: muncul pesan, file lama tetap ada (Task 6).

## File Structure

| File | Tanggung jawab |
|---|---|
| `project.godot`, `.gitignore` | Pengaturan project |
| `sim/balance.gd` | Data barang, kejadian, peningkatan, dan angka aturan |
| `sim/inventory.gd` | Kelompok stok, gudang, rak, kedaluwarsa |
| `sim/shop_state.gd` | Seluruh keadaan permainan yang disimpan |
| `sim/demand.gd` | Rumus pembeli dan harga |
| `sim/day_simulation.gd` | Siang: kedatangan, antrean, pekerja |
| `sim/night.gd` | Malam: biaya, reputasi, menang, kalah |
| `sim/game.gd` | Fase permainan dan semua perintah pemain |
| `sim/save_store.gd` | Simpan dan muat |
| `ui/main.tscn`, `ui/main.gd` | Pergantian layar dan waktu nyata |
| `ui/morning_view.gd`, `ui/day_view.gd`, `ui/night_view.gd` | Tiga layar permainan |
| `ui/stepper.gd` | Tombol `-` dan `+` dengan pengulangan saat ditahan |
| `ui/format.gd` | Format Rupiah dan jam |
| `tests/run_tests.gd`, `tests/test_*.gd` | Penguji |

Perintah uji di semua task:

```bash
godot --headless --path . --import
godot --headless --path . -s tests/run_tests.gd
```

Lulus berarti baris terakhir `0 failed` dan exit code 0. Jika `godot` belum ada di PATH, pakai path lengkap exe console dari folder paket WinGet.

---

### Task 1: Project, penguji, dan data

**Files:** Create `project.godot`, `.gitignore`, `sim/balance.gd`, `tests/run_tests.gd`, `tests/test_balance.gd`

**Interfaces:**
- Produces: `class_name Balance` dengan `const ITEMS: Dictionary` (id `StringName` ke `{name, cost, market, life, weight}`, `life = 0` berarti tidak kedaluwarsa), `const EVENTS`, `const UPGRADES`, dan konstanta aturan.
- Id barang: `beras, mi, telur, susu, roti, minyak, sabun, air`. Id kejadian: `hujan, gajian, pemasok`. Id peningkatan: `rak, kasir_cepat`.
- Produces: penguji memuat setiap `tests/test_*.gd`, menjalankan method berawalan `test_`, dan memberi objek uji method `check(condition: bool, message: String)`. Kelas dasar: `tests/test_case.gd`.

- [ ] **Step 1:** Pasang Godot: `winget install --id GodotEngine.GodotEngine -e`. Periksa `godot --version` diawali `4.8`.
- [ ] **Step 2:** Jalankan `git init` di folder project. `.gitignore` berisi `.godot/` dan `build/`.
- [ ] **Step 3:** Tulis penguji. Exit code 1 jika ada kegagalan atau tidak ada test yang ditemukan.
- [ ] **Step 4:** Tulis test:

```gdscript
func test_items():
	check(Balance.ITEMS.size() == 8, "8 barang")
	check(Balance.ITEMS[&"beras"].cost == 13000, "harga beli beras")
	check(Balance.ITEMS[&"roti"].life == 3, "umur roti")
	for id in Balance.ITEMS:
		check(Balance.ITEMS[id].market > Balance.ITEMS[id].cost, "%s bisa untung" % id)
```

- [ ] **Step 5:** Jalankan dan lihat gagal. Isi `Balance` dari tabel spec, lalu jalankan sampai lulus.
- [ ] **Step 6:** Commit `feat: project dasar dan data keseimbangan`.

### Task 2: Stok dan keadaan toko

**Files:** Create `sim/inventory.gd`, `sim/shop_state.gd`, `tests/test_inventory.gd`

**Interfaces:**
- `class_name Inventory`: `add(id, qty: int, unit_cost: int, day: int)`, `warehouse(id) -> int`, `shelf(id) -> int`, `total(id) -> int`, `is_empty() -> bool`, `set_allocation(id, qty: int, capacity: int) -> bool`, `allocation(id) -> int`, `restock(id, max_qty: int) -> int`, `take(id, qty: int) -> Array` (kelompok `{qty, unit_cost, day}`), `put_back(id, lots: Array)`, `expire(day: int) -> Dictionary` (id ke `{qty, cost}`), `to_dict()`, `static from_dict(d)`.
- `class_name ShopState`: `day, cash, arrears, reputation, prices, inventory, has_employee, hire_tomorrow, tasks, upgrades, event, next_event, loan_paid, rng, last_report`; `static new_game(seed: int) -> ShopState`; `shelf_capacity() -> int`; `service_minutes() -> int`; `receive_cash(amount: int)` yang melunasi `arrears` lebih dulu.
- `tasks` adalah `Dictionary` dengan kunci `&"pemilik"` dan `&"karyawan"`, nilai `&"kasir"` atau `&"rak"`. `event` adalah `{id, item}`; id kosong berarti tidak ada kejadian.
- Nilai awal: hari 1, uang 1.000.000, reputasi 3,0, harga pasar, jatah 10 per barang, pemilik di kasir.

- [ ] **Step 1:** Tulis test berikut dan lihat gagal:
  - `test_oldest_first`: tambah 2 roti hari 1 dan 2 roti hari 2, `restock(&"roti", 4)`, `take(&"roti", 3)` mengembalikan 2 dari hari 1 dan 1 dari hari 2.
  - `test_expiry`: roti hari 1 tetap ada setelah `expire(2)` dan hilang setelah `expire(3)`, baik di rak maupun gudang; beras tidak pernah hilang.
  - `test_allocation`: total jatah di atas kapasitas dan jatah negatif mengembalikan `false` tanpa perubahan. Menurunkan jatah di bawah isi rak memindahkan kelebihan ke gudang dan `total` tetap.
  - `test_put_back`: `take` lalu `put_back` memulihkan jumlah dan urutan umur.
  - `test_arrears`: tunggakan 30.000 lalu `receive_cash(50000)` menghasilkan tunggakan 0 dan uang bertambah 20.000.
- [ ] **Step 2:** Implementasikan. `put_back` boleh melebihi jatah rak; `restock` tidak boleh.
- [ ] **Step 3:** Jalankan sampai lulus. Commit `feat: stok, rak, dan keadaan toko`.

### Task 3: Permintaan pembeli

**Files:** Create `sim/demand.gd`, `tests/test_demand.gd`

**Interfaces:**
- `class_name Demand`, semua static: `buy_chance(price: int, market: int) -> float`, `customer_count(reputation: float, event_id: StringName) -> int`, `arrival_minutes(count: int, rng) -> Array[int]` (terurut, 0-719), `shopping_list(rng) -> Dictionary` (id ke jumlah).

- [ ] **Step 1:** Tulis test dan lihat gagal:

```gdscript
func test_buy_chance():
	check(is_equal_approx(Demand.buy_chance(1000, 1000), 0.8), "harga pasar")
	check(is_equal_approx(Demand.buy_chance(900, 1000), 1.0), "diskon")
	check(is_zero_approx(Demand.buy_chance(1400, 1000)), "terlalu mahal")

func test_customer_count():
	check(Demand.customer_count(3.0, &"") == 40, "normal")
	check(Demand.customer_count(3.0, &"hujan") == 28, "hujan")
	check(Demand.customer_count(3.0, &"gajian") == 56, "gajian")
```

  Tambahkan `test_arrivals` (10.000 kedatangan: rata-rata per menit pada jam ramai 1,8-2,2 kali jam biasa) dan `test_shopping_list` (1.000 daftar: 1-3 jenis, masing-masing 1-2 unit).
- [ ] **Step 2:** Implementasikan dengan bobot 2 untuk menit 180-299 dan 480-599, dan bobot 1 untuk lainnya.
- [ ] **Step 3:** Jalankan sampai lulus. Commit `feat: rumus permintaan pembeli`.

### Task 4: Simulasi siang

**Files:** Create `sim/day_simulation.gd`, `tests/test_day_simulation.gd`

**Interfaces:**
- `class_name DaySimulation`: `_init(state: ShopState)`, `step()` memajukan satu menit, `set_task(worker: StringName, task: StringName)`, `minute: int`, `finished: bool`, `queue: Array`, `log: Array` (`{minute, text}`), `report: Dictionary`.
- Kunci `report`: `customers, served, revenue, cogs, score, sold, item_profit, missed_stock, missed_price, left_queue`. Empat kunci `sold` sampai `missed_price` adalah id barang ke `int`.
- `_customer_arrives(list: Dictionary)` boleh dipanggil test secara langsung.

Urutan dalam `step()`: pembeli datang, pekerja yang selesai menuntaskan pekerjaan, pembeli yang kesabarannya habis pergi, pekerja bebas mengambil pekerjaan, lalu `minute` bertambah. Uang diterima saat layanan selesai. Pembeli yang sedang dilayani tidak bisa pergi. `finished` bernilai true pada menit 720 atau sesudahnya ketika antrean dan layanan kosong.

Nilai pembeli: +1 jika semua barang didapat dan dilayani, -1 jika ada kegagalan stok atau harga, -2 jika pergi dari antrean. Hanya nilai terburuk yang dipakai. Daftar belanja berisi semua barang yang dicari, sehingga penolakan harga juga berarti kegagalan.

- [ ] **Step 1:** Tulis test dan lihat gagal:
  - `test_sale`: pembeli mendapat 2 beras; setelah 8 menit layanan, pendapatan 30.000, modal 26.000, dan nilai +1.
  - `test_partial_stock`: mencari 2, rak berisi 1; terjual 1, `missed_stock` 1, nilai -1.
  - `test_no_cashier`: semua pekerja di rak; simulasi selesai paling lambat menit 741, `served` 0, stok kembali utuh.
  - `test_restocker`: satu pekerja memindahkan 10 unit setelah 10 menit ke barang dengan rasio isi/jatah terendah yang masih punya stok gudang.
  - `test_task_switch`: pergantian tugas saat melayani baru berlaku setelah layanan selesai.
  - `test_deterministic`: dua keadaan dengan seed dan perintah sama menghasilkan `report` sama.
  - `test_price_change`: harga di keranjang tidak berubah ketika harga jual diubah setelah barang diambil.
- [ ] **Step 2:** Implementasikan. Pengisi rak yang tidak punya pekerjaan mengecek ulang setiap menit.
- [ ] **Step 3:** Jalankan sampai lulus. Commit `feat: simulasi toko siang hari`.

### Task 5: Malam, fase, dan perintah pemain

**Files:** Create `sim/night.gd`, `sim/game.gd`, `tests/test_night.gd`, `tests/test_game.gd`

**Interfaces:**
- `class_name Night`: `static close(state: ShopState, report: Dictionary) -> Dictionary`; menambah kunci `rent, wage, expired, profit, reputation_change, result`. `result` bernilai `&""`, `&"menang"`, atau `&"kalah"`.
- `class_name Game`: `enum Phase { MORNING, DAY, NIGHT, ENDED }`, `state`, `phase`, `sim`, `static start(seed: int) -> Game`, `buy_price(id) -> int`, `buy(id, qty) -> bool`, `set_price(id, price) -> bool`, `set_allocation(id, qty) -> bool`, `set_task(worker, task) -> bool`, `open_shop()`, `step()`, `buy_upgrade(id) -> bool`, `set_hire(value: bool)`, `next_day()`, `continue_after_win()`.

Urutan `Night.close`: buang barang kedaluwarsa, tagih sewa dan gaji, hitung reputasi, tagih pinjaman pada hari 30, tentukan hasil, lalu pilih `next_event`. Laba adalah pendapatan dikurangi modal terjual, sewa, gaji, dan modal barang kedaluwarsa. Hari 30 menang hanya jika uang cukup untuk Rp1.200.000 dan tunggakan 0. Setelah menang dan melanjutkan, hanya aturan uang dan stok habis yang bisa membuat kalah.

- [ ] **Step 1:** Tulis test malam dan lihat gagal:
  - `test_costs`: sewa 40.000 dan gaji 60.000 dipotong; uang 70.000 menjadi 0 dengan tunggakan 30.000.
  - `test_reputation`: 40 pembeli dengan nilai 40 memberi +0,3; nilai -80 memberi -0,3; nol pembeli memberi 0; hasil tetap dalam 1,0-5,0.
  - `test_loan`: hari 30 dengan uang 1.240.000 tanpa karyawan menghasilkan menang dan sisa 0; uang 1.239.999 menghasilkan kalah.
  - `test_bankrupt`: uang 0 tanpa stok kalah; uang 0 dengan stok belum kalah.
  - `test_events`: tidak ada kejadian untuk hari 1-2; dari 5.000 undian lain, 27-33% menghasilkan kejadian.
- [ ] **Step 2:** Tulis test perintah dan lihat gagal:
  - `test_buy_rejects`: jumlah 0, -1, dan di atas kemampuan uang ditolak tanpa perubahan; pembelian saat siang ditolak.
  - `test_supplier_event`: beras pada kejadian pemasok berharga beli 16.250.
  - `test_price_limits`: harga di bawah 100 atau di atas 1.000.000 ditolak.
  - `test_upgrades`: rak berharga 200.000, 350.000, 500.000, pembelian keempat ditolak; `kasir_cepat` mengubah layanan menjadi 6 menit.
  - `test_hire`: perekrutan malam berlaku besok; karyawan mulai dengan tugas rak.
  - `test_open_fills_shelf`: `open_shop()` mengisi rak sampai jatah.
- [ ] **Step 3:** Implementasikan dan jalankan sampai lulus.
- [ ] **Step 4:** Tambahkan `tests/test_balance_run.gd` untuk seed 1-20 selama 30 hari:
  - Strategi pasif tidak membeli apa pun dan selalu kalah.
  - Strategi wajar: harga pasar; setiap pagi membeli agar stok barang mencapai `ceil(120 x bobot / 27)` selama uang cukup; pemilik di kasir; merekrut karyawan sejak malam pertama. Menang pada minimal 12 dan maksimal 19 dari 20 seed.
- [ ] **Step 5:** Jika di luar rentang, ubah hanya angka di `Balance`, perbarui tabel spec dan test yang memakai angka itu, lalu catat perubahannya di pesan commit.
- [ ] **Step 6:** Commit `feat: malam, target, dan perintah pemain`.

### Task 6: Penyimpanan

**Files:** Create `sim/save_store.gd`, `tests/test_save_store.gd`; Modify `sim/shop_state.gd`

**Interfaces:**
- `ShopState.to_dict() -> Dictionary`, `static ShopState.from_dict(d: Dictionary) -> ShopState` (mengembalikan `null` jika kunci wajib hilang atau tipenya salah).
- `class_name SaveStore`: `static save(state, path := "user://simpanan.json") -> bool`, `static load_state(path) -> Dictionary` berisi `{status, state}` dengan status `&"ok"`, `&"kosong"`, atau `&"rusak"`, serta `static set_aside(path) -> bool` yang mengganti nama menjadi `simpanan.rusak-<unix>.json`.

- [ ] **Step 1:** Tulis test dan lihat gagal: bolak-balik simpan menghasilkan `to_dict()` sama dan undian acak berikutnya sama; file tidak ada memberi `kosong`; JSON terpotong dan JSON tanpa `cash` memberi `rusak` dan isi file tidak berubah.
- [ ] **Step 2:** Implementasikan. Tulis ke `.tmp` lalu ganti nama. Simpan `rng.seed` dan `rng.state` sebagai teks karena angka JSON kehilangan ketelitian 64-bit. Sertakan `version: 1`.
- [ ] **Step 3:** Jalankan sampai lulus. Commit `feat: simpan dan muat permainan`.

### Task 7: Tampilan yang bisa dimainkan

**Files:** Create semua berkas `ui/`, `tests/test_format.gd`, `tests/test_ui_smoke.gd`; Modify `project.godot` (main scene `res://ui/main.tscn`)

**Interfaces:**
- `class_name Format`: `static rupiah(n: int) -> String`, `static clock(minute: int) -> String`.
- Setiap layar: `setup(game: Game)`, `refresh()`, dan sinyal `advance_requested`.
- `class_name Stepper`: `value, step, min_value, max_value: int`, sinyal `changed(value: int)`. Langkah harga 100, langkah beli dan jatah 1; setelah ditahan 1,5 detik langkah menjadi 10 kali.
- `main.gd`: `speed: int` bernilai 0, 1, 2, atau 4; mengumpulkan `delta * 12 * speed` dan memanggil `game.step()` untuk setiap menit penuh.

- [ ] **Step 1:** Tulis test dan lihat gagal: `rupiah(450000) == "Rp 450.000"`, `rupiah(-1500) == "-Rp 1.500"`, `clock(0) == "08:00"`, `clock(220) == "11:40"`. Uji asap memuat `main.tscn`, membuka toko, memajukan sampai malam, dan lanjut ke hari 2 tanpa error. `test_background_pauses`: `NOTIFICATION_APPLICATION_PAUSED` saat siang membuat `speed == 0`, dan `NOTIFICATION_APPLICATION_RESUMED` tidak mengubahnya.
- [ ] **Step 2:** Buat layar pagi: kejadian hari ini, kartu barang yang bisa digulir (gudang, rak, harga beli, jumlah beli, harga jual, jatah), total belanja, sisa uang, tugas pekerja, tombol "Buka Toko".
- [ ] **Step 3:** Buat layar siang sesuai sketsa spec. Rak kosong bertanda `HABIS`, isi paling banyak 25% jatah bertanda `MENIPIS`, pembeli menunggu lebih dari 12 menit bertanda `KESAL`. Tombol jeda dan kecepatan tetap di bagian bawah layar.
- [ ] **Step 4:** Buat layar malam: laporan, kartu per barang, alasan kecewa, kejadian besok, peningkatan, rekrut karyawan, tombol "Hari Berikutnya". Hasil menang menampilkan "Lanjut Bermain" dan "Permainan Baru"; hasil kalah menampilkan alasannya dan "Permainan Baru".
- [ ] **Step 5:** Sambungkan simpanan: simpan setiap awal pagi dan tawarkan "Lanjutkan" saat game dibuka. Simpanan rusak menampilkan "File simpanan rusak dan tidak bisa dibuka." dengan tombol "Permainan Baru", yang memanggil `set_aside`.
- [ ] **Step 6:** Jalankan semua test, lalu buka game dan mainkan tiga hari. Periksa jeda, semua kecepatan, ubah harga saat jeda, ganti tugas, serta tutup dan lanjutkan. Pastikan tidak ada teks terpotong pada 720x1280 dan 720x1600, dan isi mengikuti `DisplayServer.get_display_safe_area()`. Tombol kembali Android menjeda permainan dan menampilkan konfirmasi keluar.
- [ ] **Step 7:** Commit `feat: tampilan permainan`.

### Task 8: APK Android

**Files:** Create `export_presets.cfg`, `README.md`

- [ ] **Step 1:** Pasang export template yang versinya sama dengan editor. Atur path Android SDK dan Java SDK di pengaturan editor Godot. Periksa versi JDK dan komponen SDK yang diminta dokumentasi Godot 4.8 sebelum memasang apa pun.
- [ ] **Step 2:** Buat preset `Android`: package `com.cornerstoreboss.game`, arsitektur `arm64-v8a`, tanpa izin tambahan, output `build/CornerStoreBoss.apk`. Pakai debug keystore; jangan commit keystore atau kata sandinya.
- [ ] **Step 3:** Jalankan `godot --headless --path . --export-debug "Android" build/CornerStoreBoss.apk`. Verifikasi dengan `apksigner verify`.
- [ ] **Step 4:** Jika HP atau emulator tersambung, pasang dengan `adb install -r`, selesaikan satu hari, pindah ke aplikasi lain lalu kembali, dan uji tombol kembali. Jika tidak ada, laporkan bahwa uji di perangkat belum dilakukan.
- [ ] **Step 5:** Tulis `README.md`: cara bermain, memasang APK, membuka project, menjalankan test, dan mengubah angka di `sim/balance.gd`.
- [ ] **Step 6:** Commit `docs: panduan dan ekspor Android`.
