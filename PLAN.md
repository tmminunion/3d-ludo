# PLAN — 3D Ludo (Godot 4 Android)

Dokumen ini menjadi panduan arsitektur & rencana pengembangan **3D Ludo**, khususnya penyelarasan **Lobi Utama** dengan gaya **The Cup Tip** (`~/crate-buddies/scripts/LobbyMenu.gd`) menggunakan sistem geser (*carousel*) pemilihan map dan transisi ke sub-menu pengaturan pertandingan.

---

## 1. Identitas & Lingkungan Proyek
- **Nama Game:** 3D Ludo
- **Engine:** Godot 4.5 (`GL Compatibility` renderer, `1280×720`, `canvas_items` stretch)
- **Direktori Proyek:** `~/3d-ludo`
- **Entry Point:** `scenes/Main.tscn` → `scripts/Main.gd`
- **Autoloads (`project.godot`):** `RankingClient`, `GoogleAuth`, `MabarNet`, `SponsorAds`, `DlcManager`, `AdMobClient`

---

## 2. Arsitektur Alur Lobi & Peta File Utama

### Alur Navigasi Target
```
LudoMainLobby (Lobi Utama — Carousel Geser Pilih Map Ludo)
   ├── Top Bar: Profile Chip (Avatar + Nama + Warna + Lv/Rank + XP Bar)
   │            Dock Navigasi (MISI · RANK · BATTLE PASS)
   │            Kanan (Settings Gear · Rank Piala · Coin/VP · Gem/RP)
   ├── Tengah : Carousel Geser Map Ludo (◀ | Kartu Map Fokus + Dimming | ▶)
   │            Tap kartu aktif / tombol PLAY ▶ ──► Masuk Sub-Menu
   └── Bawah  : Cyber Dock Bar (Dot Indikator Map + Hint/Versi)
        │
        ▼  signal map_selected(board_id)
LudoLobby (Sub-Menu Pengaturan Match untuk Map Terpilih)
   ├── Header : Info Map Terpilih + Tombol Kembali + Tombol ◈ MABAR
   ├── Kiri   : Pilihan Warna Pion (Biru, Merah, Kuning, Hijau + preview hero)
   └── Kanan  : Pilihan Type Game (2P 1v1 / 4P vs 3 AI, Klasik 4 Pion / Cepat 2 Pion, AI Level)
                Pilihan Dadu 3D & Bendera Markas + Tombol START
        │
        ▼  signal start_mode_requested("ludo", options)
LudoMode (Arena 3D Ludo)
```

### Peta File Terkait
| File | Peran Saat Ini | Rencana Penyesuaian |
| :--- | :--- | :--- |
| `scripts/Main.gd` | Mengelola `CanvasLayer` UI, berpindah antara `LudoMainLobby`, `LudoLobby`, `ProfilePage`, `RankingPanel`, `MissionsPage`, dan `LudoMode`. | Pertahankan kontrak sinyal; pastikan `_lobby_state` menyimpan `ludo_board`, `ludo_dice`, `ludo_flag`, `ludo_players`, `ludo_pawns`, `diff`, `pc`. |
| `scripts/LudoMainLobby.gd` | Masih memakai `HBoxContainer` datar dalam `ScrollContainer` & top bar tombol teks standar. | Upgrade penuh menyamai `LobbyMenu.gd` The Cup Tip: Profile Chip, CyberNavBtn, Carousel fokus-tengah + panah ◀/▶ + snap geser + efek skala/dimming + Bottom Dock dengan dot indikator. |
| `modes/ludo/LudoLobby.gd` | Sub-menu sudah memiliki pemilih warna pion, 2P/4P, Klasik/Cepat, dadu, bendera, AI level, dan Mabar, tetapi masih menampilkan pemilih arena (`_step_board`) di kolom kanan. | Fokuskan kolom kanan pada ringkasan/preview **Map Terpilih** dari Lobi Utama + pilihan **Type Game**, **Dadu**, **Bendera**, dan **AI Level** (opsi ganti map cukup lewat tombol Kembali). |
| `modes/ludo/LudoCatalog.gd` | Menyediakan 7 map bawaan (`sky_island`, `candi_nusantara`, `rumah_adat`, `candy_lollipop`, `copper_lab`, `royal_gold`, `neon_nexus`) + map DLC dari `DlcManager`. | Sumber tunggal data kartu map (`id`, `title`, `subtitle`, thumbnail, `bg_<id>.jpg`) untuk carousel Lobi Utama. |
| `scripts/UiTheme.gd` & `scripts/LobbyKit.gd` | Menyediakan `HexBulletButton`, `sub_header`, `hud_panel`, `HexMediaFrame`, `pill`, `cta`, `neon_box`. | Tambahkan/pakai ulang komponen gaya The Cup Tip (`CyberArrowBtn`, `CyberNavBtn`, `TILT_SHADER` opsional, dot indikator) agar konsisten tanpa duplikasi kode. |

---

## 3. Perbandingan Kondisi Saat Ini vs Target (The Cup Tip Style)

1. **Header / Top Bar:**
   - *Saat ini:* Hanya label `"3D LUDO"` + 3 tombol biasa (`Profil`, `RANK`, `BATTLE PASS`).
   - *Target:* **Profile Chip** (avatar lingkaran + frame, nama, pill warna aktif, Lv & Rank title, mini XP bar), **Dock Navigasi** (`MISI`, `RANK`, `BATTLE PASS`), serta **Utility & Currency Pills** di kanan (Gear Settings, Rank, Koin/VP, Gem/RP).
2. **Carousel Pemilihan Map (Sistem Geser):**
   - *Saat ini:* Semua kartu berukuran sama (`256×360`), scroll bebas tanpa snap, tidak ada panah kiri/kanan, background tidak otomatis berubah saat menggeser kartu.
   - *Target:*
     - Tombol panah kiri/kanan (`◀` / `▶`) di sisi carousel.
     - Kartu yang berada di fokus tengah tampil **terang penuh (`scale 1.0`, border/glow aktif)**, sedangkan kartu samping **sedikit mengecil (`scale 0.93`) dan redup**.
     - Mendukung **geser sentuh (swipe)** dan **klik kartu samping** dengan *smooth tween auto-center* ke kartu terpilih, sekaligus mengganti backdrop `bg_<board_id>.jpg` secara dinamis.
     - Tap kartu yang sudah di tengah atau tekan tombol **`PLAY ▶`** (`HexBulletButton`) langsung membuka **Sub-Menu (`LudoLobby`)**.
3. **Bottom Dock Bar:**
   - *Saat ini:* Hanya label teks versi & jumlah map.
   - *Target:* Panel dock cyber berisi **dot indikator interaktif** (pill emas memanjang untuk map aktif) + informasi singkat map/versi.
4. **Sub-Menu (`LudoLobby.gd`):**
   - Setelah map dipilih di Lobi Utama, pemain masuk ke `LudoLobby.gd` dengan backdrop map tersebut untuk mengatur:
     - **Warna Pion** (Biru, Merah, Kuning, Hijau)
     - **Type Game** (`2P · 1v1` / `4P · vs 3 AI`, `KLASIK (4 PION)` / `CEPAT (2 PION)`, `AI LEVEL`, serta mode `◈ MABAR`)
     - **Dadu** & **Bendera Markas**
     - Tombol **START** untuk masuk ke arena 3D `LudoMode`.
