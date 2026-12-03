# TODO — 3D Ludo (Standalone Game)

> **Status:** Menyamakan Lobi Utama `3D Ludo` (`LudoMainLobby.gd`) dengan gaya **The Cup Tip** (`LobbyMenu.gd`), serta merapikan alur geser pilih map → langsung masuk ke Sub-Menu (`LudoLobby.gd`) untuk pilihan warna pion, type game, dan dadu.

---

## Phase 1: Fondasi Standalone & Audit Gameplay (Done)
- [x] Proyek mandiri `~/3d-ludo` (`id.nufat.ludo3d`) dengan `PLAN.md` dan `TODO.md`
- [x] Audit paritas gameplay offline & online (`LudoMode.gd`, `LudoBoardBuilder.gd`, `LudoCatalog.gd`, `LudoMabar.gd`, `LudoNet.gd`, `MabarNet.gd`, `DlcManager.gd`)
- [x] Identitas standalone `ludo3d` terpasang di `RankingClient.gd` dan `DlcManager.gd`

## Phase 2: Menyamakan Lobi Utama `3D Ludo` dengan `The Cup Tip` (`LudoMainLobby.gd`)
- [ ] **Header Kiri (Profile Chip + Nav):** Pasang Profile Chip neon (Avatar `AvatarCatalog` + Frame + Nama + Pill Warna Tim + `★ LV.X · Rank` + mini XP bar) dan 3 tombol `CyberNavBtn` (`MISI` dengan badge klaim, `RANK`/Battle Pass, `SHOP`)
- [ ] **Header Tengah (Logo & Pita):** Pasang logo bersayap emas + mahkota (`WingedLogoArt`) bertuliskan `3D LUDO` dan pita `HexBanner` (`PILIH MAP LUDO`)
- [ ] **Header Kanan (Aksi & Currency):** Tambahkan `GearButton` (panel Settings/Bahasa/Status), `RankButton` (piala Leaderboard `RankingPanel`), serta currency pill `VP` (tombol `+` Sponsor Ad) dan `RP` (tombol `+` Ranking)
- [ ] **Carousel Geser Map Gaya Cyber:** Upgrade kartu map di `LudoMainLobby.gd` menjadi kartu chamfered neon (`310×408` atau proporsional) dengan vignette bawah, badge kategori/DLC, `CyberArrowBtn` (`◀`/`▶`), snap smooth saat geser, dan `HexBulletButton` (`PILIH MAP ▶` / `BUKA PAPAN`)
- [ ] **Handling Unlock DLC di Lobi Utama:** Pastikan tap kartu map DLC terkunci di Lobi Utama bisa langsung memicu beli VP (`RankingClient.buy_cosmetic`) atau menampilkan hint syarat unlock (Battle Pass/Misi)
- [ ] **Bottom Cyber Dock:** Bungkus footer dot indikator + tagline/versi menjadi `PanelContainer` Bottom Cyber Dock bergaya `LobbyMenu.gd`
- [ ] **Sinkronisasi Signal Realtime:** Hubungkan signal `RankingClient` (`profile_bootstrapped`, `profile_synced`, `missions_loaded`, `mission_claimed`, `item_purchased`) agar saldo `VP`, `RP`, XP bar, dan badge `MISI` di Lobi Utama selalu update otomatis

## Phase 3: Alur Masuk Sub-Menu Warna, Type Game & Dadu (`Main.gd` → `LudoLobby.gd`)
- [x] **Direct Sub-Menu Entry:** Ubah `LudoLobby.gd` agar saat dibuka dari `Main.gd` langsung masuk ke `_view_mode = "sub_menu"` (tidak menampilkan pilih map 2 kali)
- [ ] **Sinkronisasi State Map & Opsi:** Sinkronkan key `ludo_board` ↔ `map`, `ludo_dice`, `ludo_flag`, `ludo_players`, dan `pc` antara `Main.gd` dan `LudoLobby.gd` agar map yang dipilih dari carousel Lobi Utama langsung tampil di banner Sub-Menu
- [ ] **Verifikasi Pilihan di Sub-Menu:** Pastikan di Sub-Menu tersedia lengkap:
  - Pilihan Warna Pion (Biru, Merah, Kuning, Hijau + preview hero + proteksi bentrok warna saat Mabar)
  - Type Game: Jumlah Pemain (`2P · 1v1` / `4P · vs 3 AI`), Format (`KLASIK 4 PION` / `CEPAT 2 PION`), dan `AI LEVEL` (`EASY` / `NORMAL` / `HARD`)
  - Pilihan Dadu 3D (bawaan + DLC texture/atlas) & Bendera Markas + tombol `◈ MABAR` + `START LUDO 3D »`
  - Tombol `◀ GANTI MAP` kembali mulus ke carousel Lobi Utama (`LudoMainLobby.gd`)

## Phase 2B: Sistem Login Google & Tamu (Login Sekali, Sesi Dipertahankan) (Done)
- [x] **Persistent Session di `GoogleAuth.gd`:** Tambah `auth_mode` (`guest`/`google`), `has_session()`, `is_guest()`, `continue_as_guest()`, signal `signed_out` & `session_expired`, serta validasi sesi senyap `verify_session_silent()` yang aman saat offline
- [x] **Layar Login Sekali (`scripts/LoginGate.gd`):** UI Cyberpunk Neon dengan tombol **Masuk dengan Google** & **Main sebagai Tamu** yang hanya muncul bila belum ada sesi tersimpan
- [x] **Integrasi Startup & Logout di `Main.gd`:** Otomatis lewati `LoginGate` jika `GoogleAuth.has_session()` bernilai `true`; arahkan balik ke `LoginGate` saat pemain menekan Keluar (`signed_out`)
- [x] **Plugin Android `CupTipGoogleSignIn` & CI:** Salin `android_plugin/` (Credential Manager) ke `~/3d-ludo` dan aktifkan build + `plugins/CupTipGoogleSignIn=true` di `.github/workflows/build-apk.yml` (Android AAB)

## Phase 4: Build CI, Deploy & Uji Perangkat (Pending)
- [ ] Uji build APK via GitHub Actions (`1.0.0`, keystore baru `id.nufat.ludo3d`) dan kirim ke Telegram
- [ ] Uji langsung di perangkat Android: Lobi Utama (geser kartu map, cek Profile/VP/RP/Rank/Misi/Shop) → Sub-Menu (warna, type game, dadu, bendera, Mabar) → Gameplay 3D Ludo
