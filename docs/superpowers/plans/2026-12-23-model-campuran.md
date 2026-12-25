# Model Campuran Implementation Plan

> **Digantikan** oleh versi clicker: `docs/superpowers/specs/2026-12-23-clicker-design.md` dan `docs/superpowers/plans/2026-12-23-clicker.md`. Rencana ini hanya disimpan sebagai catatan.

**Goal:** Mengubah siang hari menjadi adegan toko yang bisa diketuk, dengan inventaris yang bertambah dari hari ke hari.

**Architecture:** Aturan tetap di `sim/` tanpa node. Adegan toko adalah komponen `ui/` yang membaca simulasi dan memutar daftar kejadian; animasi tidak pernah memengaruhi hasil.

**Spec:** `docs/superpowers/specs/2026-12-23-corner-store-boss-design.md`. Batasan umum pada rencana `2026-12-23-corner-store-boss.md` tetap berlaku, kecuali kecepatan (sekarang jeda, 1x, 2x). Tidak ada commit atau push.

## Kontrak aturan dan tampilan

**Balance**
- `ITEMS[id].unlock: int` biaya membuka barang; 0 untuk `beras`, `mi`, `telur`.
- `ITEMS[id].needs: StringName` id peningkatan yang menjadi syarat, kosong jika tidak ada. Hanya `susu` memakai `&"kulkas"`.
- `UPGRADES` bertambah `&"kulkas"` (satu tingkat).
- `DAY_SECONDS: int` lama siang dalam detik nyata pada 1x.

**ShopState**
- `unlocked: Dictionary` id ke `bool`, `is_unlocked(id) -> bool`.
- `purchases: Dictionary` belanja hari ini, `last_purchases: Dictionary` belanja hari sebelumnya; id ke jumlah.

**Game**
- `unlock_item(id) -> bool` dan `buy_upgrade(id) -> bool` berlaku pada MORNING dan NIGHT.
- `set_task(&"karyawan", task) -> bool` hanya MORNING. Tugas pemilik tidak bisa diubah.
- `tap_customer(customer_id: int) -> bool`, `tap_shelf(id) -> int` (jumlah yang pindah), `start_rush() -> bool`; hanya DAY.

**DaySimulation**
- Isi `queue` bertambah `helped: bool`.
- `shelf_ready_at: int` menit rak bisa diketuk lagi.
- `rush_meter: int`, penuh pada `Balance.RUSH_FULL`; `rush_until: int`, aktif selama `minute < rush_until`.
- `report.bonus: int`; laba malam menghitungnya. `Game` menerima uangnya bersama pendapatan.
- `events: Array[Dictionary]` hanya bertambah selama satu hari, urut kejadian. Semua berisi `minute` dan `type`:
  - `&"arrive"`: `customer`, `items` (id ke jumlah yang didapat), `missed` (Array `{item, reason}`; reason `&"habis"` atau `&"mahal"`), `queued: bool`
  - `&"serve"`: `customer`, `worker`
  - `&"sale"`: `customer`, `amount`, `bonus`; `amount` tidak termasuk `bonus`
  - `&"leave"`: `customer` (pergi karena antrean)
  - `&"restock"`: `item`, `qty`, `worker` (`&"pemilik"` untuk ketukan)
  - `&"rush_start"`, `&"rush_end"`

**ShopScene** (`ui/shop_scene.gd`, `class_name ShopScene extends Control`)
- `setup(game: Game)`, `sync()` dipanggil setelah langkah simulasi, `set_speed(speed: int)`.
- Sinyal `customer_tapped(customer_id: int)`, `shelf_tapped(id: StringName)`.
- `show_tap_result(target: Variant, success: bool)` untuk balasan ketukan.

## Pembagian kerja

1. Aturan, simpanan, dan keseimbangan (`sim/`, `tests/` untuk sim).
2. Komponen adegan toko (`ui/shop_scene.gd` dan pembantunya), paralel dengan 1 memakai data tiruan.
3. Penyambungan: layar siang baru, inventaris pagi dan malam, "Isi seperti kemarin", ringkasan malam.
4. Pemeriksaan menyeluruh, README, dan APK.

## Tambahan: bantuan untuk pemain baru

- `ShopState.auto_shelf: bool`, awalnya `true`, ikut disimpan.
- Selama `auto_shelf`, jatah rak dibagi otomatis menurut permintaan setiap kali barang dibuka, rak ditambah, dan hari berganti.
- `Game.set_allocation()` yang berhasil mematikan `auto_shelf`. `Game.auto_allocate() -> bool` (MORNING) menyalakannya lagi dan langsung membagi.
- `Game.suggested_purchase() -> Dictionary` id ke jumlah yang disarankan dibeli pagi ini di atas stok yang ada, sesuai perkiraan permintaan dan umur barang, dengan menyisakan uang untuk biaya malam. Tidak mengubah apa pun; kosong di luar MORNING.
- Pada harga pasar atau di bawahnya, pembeli tidak pernah menolak karena harga.
