# TODO — 3D Ludo (Standalone Game)

> **Status:** Game standalone `~/3d-ludo` (`id.nufat.ludo3d`) — paritas gameplay offline & online sudah disinkronkan; lobi utama, sub-menu, dan halaman pendukung telah dihubungkan.

---

## Phase 1: Fondasi Standalone & Audit Gameplay (Done)
- [x] Proyek mandiri `~/3d-ludo` (`id.nufat.ludo3d`) dengan `PLAN.md` dan `TODO.md`
- [x] Audit paritas gameplay offline & online (`LudoMode.gd`, `LudoBoardBuilder.gd`, `LudoCatalog.gd`, `LudoMabar.gd`, `LudoNet.gd`, `MabarNet.gd`, `DlcManager.gd`)
- [x] Konfirmasi `LudoMode.gd`, `LudoBoardBuilder.gd`, `LudoCatalog.gd`, `LudoMabar.gd`, `LudoNet.gd`, `MabarNet.gd`, dan `DlcManager.gd` identik dengan `crate-buddies`

## Phase 2: Lobi Utama Carousel Map & Sub-Menu (`LudoMainLobby.gd`, `LudoLobby.gd`, `Main.gd`) (Done)
- [x] Carousel geser map Ludo di `LudoMainLobby.gd` dengan fokus kartu tengah, *snap* geser, panah `◀`/`▶`, dot indikator, dan *backdrop* dinamis
- [x] Sub-menu `LudoLobby.gd` untuk pilihan warna pion, type game (`2P/4P`, `Klasik 4 / Cepat 2`, `AI Level`), dadu 3D, bendera, dan `◈ MABAR`
- [x] Tombol `◀ GANTI MAP` di sub-menu terhubung ke `LudoMainLobby` melalui sinyal `change_map_requested` di `Main.gd`

## Phase 3: Halaman Profil, Rank, Battle Pass, Season & Shop (Done)
- [x] Halaman `ProfilePage.gd`, `RankingPanel.gd`, `MissionsPage.gd`, `SeasonProgressPage.gd`, dan `WorkshopPage.gd` terpasang di `~/3d-ludo/scripts/`
- [x] Navigasi halaman di `scripts/Main.gd` terhubung ke `LudoMainLobby` dan `MissionsPage`

## Phase 4: Pengujian Standalone & Persiapan Rilis (Active)
- [ ] Uji build & jalankan APK standalone `3d-ludo` di perangkat Android (alur Lobi Utama → Sub-Menu → Gameplay Offline AI → Mabar Online → Profil/Rank/Battle Pass/Shop)
- [ ] Pastikan konfigurasi server/ranking/DLC/AdMob produksi khusus `id.nufat.ludo3d` terverifikasi sebelum rilis Play Store
