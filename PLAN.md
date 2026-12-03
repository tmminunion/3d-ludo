# PLAN — 3D Ludo (Standalone Godot 4 Android Game)

Dokumen ini menjadi panduan arsitektur & pengembangan **3D Ludo** sebagai **game standalone** mandiri berbasis Godot 4.5 (`id.nufat.ludo3d`) di direktori `~/3d-ludo`, dengan paritas penuh sistem gameplay offline maupun online (*Mabar*) serta antarmuka yang selaras dengan *The Cup Tip*.

---

## 1. Identitas & Lingkungan Proyek
- **Nama Game:** 3D Ludo (Standalone)
- **Engine:** Godot 4.5 (`GL Compatibility` renderer, `1280×720`, `canvas_items` stretch)
- **Direktori Proyek:** `~/3d-ludo`
- **Entry Point:** `scenes/Main.tscn` → `scripts/Main.gd`
- **Autoloads (`project.godot`):** `RankingClient`, `GoogleAuth`, `MabarNet`, `SponsorAds`, `DlcManager`, `AdMobClient`

---

## 2. Arsitektur Alur Game Standalone & Peta File Utama

### Alur Navigasi Target
```
LudoMainLobby (Lobi Utama Standalone — Carousel Geser Pilih Map Ludo)
   ├── Top Bar: Profile Chip (Avatar + Nama + Lv/Rank), Navigasi (MISI · RANK · BATTLE PASS · SHOP)
   ├── Tengah : Carousel Geser Map Ludo (◀ | Kartu Map Fokus + Dimming | ▶) + Dot Indikator
   └── Tap "PILIH PION & MAIN »" ──► signal map_selected(board_id)
        │
        ▼
LudoLobby (Sub-Menu Pengaturan Pertandingan untuk Map Terpilih)
   ├── Header : Tombol Kembali ke Lobi Utama + Tombol ◈ MABAR (room online)
   ├── Kiri   : Pilihan Warna Pion (Biru, Merah, Kuning, Hijau + preview hero)
   └── Kanan  : Info Map Terpilih + Tombol "◀ GANTI MAP" + Type Game (2P/4P, Klasik 4 / Cepat 2, AI Level)
                Pilihan Dadu 3D (bawaan + DLC atlas/tekstur) & Bendera Markas + Tombol START
        │
        ▼  signal start_mode_requested("ludo", options)
LudoMode (Arena 3D Ludo — Offline Solo/AI & Online Mabar)
   ├── Kamera orbit 360° (geser kiri/kanan) + mode atas
   ├── Dadu 3D interaktif (ketuk langsung / tombol kaca bulat ROLL) jatuh & memantul dengan UV atlas 3x2
   ├── Callout angka 1–4 di atas unit + indikator makan (⚔) + AI prioritas makan lawan
   └── Sinkronisasi Mabar via LudoNet & MabarNet + pelaporan statistik/ranking/misi
```

### Status Paritas Sistem Offline & Online (`~/3d-ludo` vs `~/crate-buddies`)
| Modul / Sistem | Peran | Status Paritas |
| :--- | :--- | :--- |
| `modes/ludo/LudoMode.gd` | Gameplay 3D offline (2P/4P, Klasik 4 / Cepat 2, AI Easy/Normal/Hard, dadu jatuh/pantul, callout 1–4, kamera 360°) & sinkronisasi Mabar | Identik dengan `crate-buddies` |
| `modes/ludo/LudoBoardBuilder.gd` | Papan 3D JSON, backdrop pemandangan tanpa HDRI, pion `buddy.glb` + kosmetik, dadu *rounded cube* + texture atlas 3x2 | Identik dengan `crate-buddies` |
| `modes/ludo/LudoCatalog.gd` | Katalog map bawaan + DLC map, skin dadu bawaan + DLC texture/atlas, bendera markas | Identik dengan `crate-buddies` |
| `modes/ludo/LudoMabar.gd` & `scripts/LudoNet.gd` & `scripts/MabarNet.gd` | Manajemen room online, pembagian tim/warna, paket giliran/lemparan dadu/gerakan pion | Identik dengan `crate-buddies` |
| `scripts/DlcManager.gd` & `scripts/RankingClient.gd` | Unduh/validasi paket DLC (`map`, `ludo`, `dice`, `pck`, `config`), unlock/pembelian, statistik & misi | Tersedia di standalone (perlu dipastikan sinkronisasi endpoint/token standalone saat rilis) |
| `scripts/ProfilePage.gd`, `RankingPanel.gd`, `MissionsPage.gd`, `SeasonProgressPage.gd`, `WorkshopPage.gd` | Halaman Profil, Papan Peringkat, Misi/Battle Pass, Season, dan Shop | Tersedia & terhubung dari `Main.gd` |

---

## 3. Strategi Backend DLC & User Rank
- **Keputusan Arsitektur:** Menggunakan **satu backend gabungan** (`thecuptip.nufat.id` di `server/ranking-vercel` + database Turso/libSQL) untuk manajemen DLC (`/api/dlc`) dan data user/rank/VP/misi/shop (`/api/leaderboard`, `/api/match`, `/api/missions`, `/api/shop`, `/api/profile`, `/api/bootstrap`), sambil memakai filter/identitas `ludo3d` (`?game=ludo3d` & `X-Game-Id: ludo3d`) serta pemisahan aset biner/media ke CDN/Drive proxy.
- **Alasan:** Menyatukan saldo VP, inventaris kosmetik/DLC, dan progres misi dalam satu sumber data menghindari duplikasi akun/VP/unlock antar modul, sekaligus menghemat biaya dan operasional. Jika trafik `3D Ludo` berkembang besar secara mandiri, pemisahan domain/service dapat dilakukan bertahap tanpa mengubah format kontrak JSON/DLC.
