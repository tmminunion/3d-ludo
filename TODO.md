# TODO — 3D Ludo: Penyelarasan Lobi Utama & Sub-Menu

> **Referensi Desain:** `~/crate-buddies/scripts/LobbyMenu.gd` (The Cup Tip Main Lobby)
> **Dokumen Arsitektur:** [`PLAN.md`](./PLAN.md)
> **Status Saat Ini:** Analisis kesenjangan selesai — siap masuk tahap implementasi UI Lobi Utama & penyesuaian Sub-Menu.

---

## Phase 1: Audit & Fondasi Komponen UI (Done)
- [x] Audit `scripts/LudoMainLobby.gd`, `scripts/Main.gd`, dan `modes/ludo/LudoLobby.gd`
- [x] Bandingkan struktur Lobi Utama 3D Ludo dengan `LobbyMenu.gd` (The Cup Tip)
- [x] Verifikasi aset background & thumbnail 7 map bawaan di `assets/ludo/` & `modes/ludo/boards/`
- [x] Susun `PLAN.md` dan `TODO.md` di root proyek `~/3d-ludo`

## Phase 2: Top Bar & Bottom Dock Lobi Utama (`LudoMainLobby.gd`)
- [x] Ganti top bar sederhana menjadi **Profile Chip** gaya The Cup Tip (Avatar lingkaran + frame `AvatarCatalog`, nama pemain, pill warna aktif, `Lv.` + `Rank Title`, dan mini XP bar) yang bisa diklik menuju `ProfilePage`
- [x] Tambahkan dock tombol navigasi bergaya cyber (`MISI` / `BATTLE PASS`, `RANK`, dan `SHOP`/Pengaturan jika relevan)
- [x] Tambahkan **Currency Pills** (Koin/VP & Rank Points) dan tombol utilitas di kanan atas
- [x] Buat **Bottom Cyber Dock Bar** lengkap dengan **dot indikator map** yang bisa diklik untuk langsung melompat ke map tertentu

## Phase 3: Sistem Geser (Carousel) Pemilihan Map Ludo (`LudoMainLobby.gd`)
- [x] Tambahkan tombol navigasi panah kiri & kanan (`◀` / `▶`) di sisi carousel map
- [x] Terapkan **fokus kartu tengah**: kartu aktif berskala penuh (`1.0`) dengan border & glow menyala, kartu samping berskala lebih kecil (`0.93`) dan lebih redup
- [x] Tambahkan *smooth tween* `scroll_horizontal` saat memilih kartu lewat tombol panah, dot indikator, maupun klik kartu samping agar kartu terpilih otomatis berada di tengah
- [x] Tambahkan deteksi akhir geser (*drag/swipe snap*) pada `ScrollContainer` sehingga setelah digeser jari/mouse, kartu terdekat otomatis terkunci di tengah dan memperbarui `_selected_id` serta background `bg_<board_id>.jpg`
- [x] Gunakan tombol CTA `HexBulletButton` (`PLAY ▶`) pada tiap kartu map; tap kartu aktif atau tombol `PLAY ▶` memancarkan `map_selected(board_id)` untuk masuk ke Sub-Menu
- [x] Pastikan `DlcManager` (`dlc_updated`) tetap me-rebuild daftar kartu & dot indikator secara otomatis jika ada map DLC baru

## Phase 4: Penyesuaian Sub-Menu Pilihan Warna, Type Game & Dadu (`LudoLobby.gd` & `Main.gd`)
- [ ] Sinkronkan `board_id` yang dipilih dari `LudoMainLobby` ke `LudoLobby.sync_state(_lobby_state)`
- [ ] Rapikan kolom kanan `LudoLobby.gd`: tampilkan kartu info **Map Terpilih** (thumbnail + judul + badge) sebagai konfirmasi arena dari Lobi Utama (hindari pemilih map duplikat atau jadikan read-only dengan tombol kembali ke Lobi Utama)
- [ ] Pastikan pengelompokan opsi di Sub-Menu jelas dan nyaman di layar HP:
  - **Pilihan Warna Pion** (Biru, Merah, Kuning, Hijau + preview karakter/pion)
  - **Pilihan Type Game** (`2P · 1v1` / `4P · vs 3 AI`, `KLASIK (4 PION)` / `CEPAT (2 PION)`, `AI LEVEL`, dan `◈ MABAR`)
  - **Pilihan Dadu** & **Bendera Markas** (termasuk item DLC)
- [ ] Verifikasi tombol **Kembali** dari `LudoLobby` kembali ke `LudoMainLobby` dengan posisi carousel tetap di map yang terakhir dipilih

## Phase 5: Uji & Verifikasi
- [ ] Uji alur lengkap di Godot / Android APK: Lobi Utama (geser map, panah, dot, ganti background) → tap `PLAY ▶` → Sub-Menu (pilih warna, type game, dadu) → `START` masuk arena 3D `LudoMode` → keluar kembali ke Lobi Utama
- [ ] Cek responsivitas layout pada rasio layar HP (`1280×720` / `aspect="expand"`)
