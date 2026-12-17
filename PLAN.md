# PLAN — 3D Ludo (Standalone Godot 4 Android Game)

Dokumen ini menjadi panduan arsitektur & pengembangan **3D Ludo** sebagai **game standalone** mandiri berbasis Godot 4.5 (`id.nufat.ludo3d`) di direktori `~/3d-ludo`, dengan tampilan lobi utama yang disamakan persis dengan **The Cup Tip** (`~/crate-buddies/scripts/LobbyMenu.gd`) serta alur geser pilih map → sub-menu warna pion, type game, dan dadu.

---

## 1. Identitas & Lingkungan Proyek
- **Nama Game:** 3D Ludo (Standalone)
- **Engine:** Godot 4.5 (`GL Compatibility` renderer, `1280×720`, `canvas_items` stretch)
- **Direktori Proyek:** `~/3d-ludo`
- **Entry Point:** `scenes/Main.tscn` → `scripts/Main.gd`
- **Autoloads (`project.godot`):** `RankingClient`, `GoogleAuth`, `MabarNet`, `SponsorAds`, `DlcManager`, `AdMobClient`

---

## 2. Hasil Audit Lobi Utama Saat Ini (`3d-ludo` vs `The Cup Tip`)

| Komponen | The Cup Tip (`crate-buddies/scripts/LobbyMenu.gd`) | 3D Ludo Saat Ini (`LudoMainLobby.gd` & `LudoLobby.gd`) | Rencana Penyamakan |
| :--- | :--- | :--- | :--- |
| **Header Kiri** | Profile Chip neon (Avatar lingkaran + Frame + Nama + Pill Warna + `★ LV.X · Rank` + mini XP bar) + 3 tombol `CyberNavBtn` (`MISI` berbadge, `RANK`/Battle Pass, `SHOP`) | Masih tombol datar sederhana (`👤 Profil`, `🏆 RANK`, `⭐ BATTLE PASS`, `🛒 SHOP`) tanpa avatar, XP bar, dan badge klaim misi | Terapkan Profile Chip neon lengkap (`AvatarCatalog`, `PlayerProfile`, XP bar, pill warna) + `CyberNavBtn` (`MISI`, `RANK`, `SHOP`) |
| **Header Tengah** | Logo bersayap emas + mahkota (`WingedLogoArt`) + pita `HexBanner` (`GAME MODES`) | Label teks `3D LUDO` + subjudul biasa | Terapkan logo bersayap + mahkota `3D LUDO` dengan pita `HexBanner` (`PILIH MAP LUDO`) |
| **Header Kanan** | `GearButton` (Settings/Bahasa) + `RankButton` (Piala Leaderboard) + pill `VP` (tombol `+` Sponsor Ad) + pill `RP` (tombol `+` Ranking) | Belum ada `GearButton`, `RankButton`, serta pill `VP` dan `RP` | Tambahkan `GearButton`, `RankButton`, serta currency pill `VP` & `RP` di sisi kanan header |
| **Carousel Geser Map** | Carousel horizontal dengan `CyberArrowBtn` (`◀` / `▶`), kartu chamfered neon (`CARD_W=310, CARD_H=408`), vignette bawah, badge kategori, dan `HexBulletButton` (`PLAY ▶`) | `ScrollContainer` geser sudah ada, tetapi memakai `PanelContainer` standar + `LobbyKit.nav_btn` dan tombol biasa `PILIH PION & MAIN »` | Ubah kartu map menjadi chamfered neon card ala `LobbyMenu.gd`, pakai `CyberArrowBtn`, badge status DLC/Lock/Free, dan `HexBulletButton` (`PILIH MAP ▶` / `BUKA PAPAN`) |
| **Bottom Cyber Dock** | `PanelContainer` dock bawah (`/////` kiri · dot indikator tengah · tagline kanan) | `HBoxContainer` polos tanpa bingkai cyber dock | Bungkus footer menjadi Bottom Cyber Dock ala `LobbyMenu.gd` |
| **Transisi ke Sub-Menu** | Pilih kartu langsung membuka sub-lobby mode tersebut | **Bug alur:** `Main.gd` memanggil `LudoLobby.gd`, tetapi `LudoLobby.gd` masih default ke `_view_mode = "map_select"` (pilih map 2x) dan key state `ludo_board` vs `map` belum sinkron | `LudoLobby.gd` langsung masuk ke mode **Sub-Menu** (`sub_menu`) membawa `board_id` terpilih dari `LudoMainLobby`; tombol `◀ GANTI MAP` kembali ke `LudoMainLobby` |

---

## 3. Arsitektur Alur Game Standalone

```
LudoMainLobby (Lobi Utama — Gaya The Cup Tip, Carousel Geser Map Ludo)
   ├── Header Kiri  : Profile Chip (Avatar + Nama + Pill Warna + Lv/Rank + XP Bar) + CyberNavBtn (MISI, RANK, SHOP)
   ├── Header Tengah: Logo Bersayap 3D LUDO + HexBanner ("PILIH MAP LUDO")
   ├── Header Kanan : GearButton (Settings) + RankButton (Leaderboard) + Pill VP & RP
   ├── Tengah       : Carousel Geser Map Ludo (◀ CyberArrowBtn | Kartu Map Chamfered Neon | ▶ CyberArrowBtn)
   ├── Bawah        : Bottom Cyber Dock (///// · Dot Indikator Map · Versi/Tagline)
   └── Tap "PILIH MAP ▶" ──► signal map_selected(board_id)
        │
        ▼
LudoLobby (Sub-Menu Pengaturan Pertandingan untuk Map Terpilih)
   ├── Header : Tombol Kembali ke Lobi Utama + Tombol ◈ MABAR (room online)
   ├── Kiri   : Pilihan Warna Pion (Biru, Merah, Kuning, Hijau + preview hero 720px)
   └── Kanan  : Banner Map Terpilih + Tombol "◀ GANTI MAP"
                Type Game (2P/4P, Klasik 4 Pion / Cepat 2 Pion, AI Easy/Normal/Hard)
                Pilihan Dadu 3D (bawaan + DLC texture/atlas) & Bendera Markas + START LUDO 3D
        │
        ▼  signal start_mode_requested("ludo", options)
LudoMode (Arena 3D Ludo — Offline Solo/AI & Online Mabar)
   ├── Kamera orbit 360° + mode atas
   ├── Dadu 3D interaktif + UV atlas 3x2 + callout angka 1–4 + indikator makan (⚔)
   └── Sinkronisasi Mabar via LudoNet & MabarNet + pelaporan statistik/ranking/misi
```

- **21 Map Core Bawaan (`modes/ludo/boards/*.json`):** 16 map sebelumnya (`samudra_karang`, `istana_langit`, `monas_jakarta`, `kutub_kristal`, `candy_lollipop`, `sky_island`, `copper_lab`, `rumah_adat`, `sawah_padi`, `sawah_aurora`, `candi_nusantara`, `royal_gold`, `neon_nexus`, `gurun_malam`, `kastil_penyihir`, `hutan_naga`) + **5 Map Core Baru Phase 13** (`bromo_lava`, `pasar_apung`, `taman_sakura`, `raja_ampat`, `hutan_jamur`) lengkap dengan elevasi `pyramid`/`rolling`, zona aman 3D tematik, dekorasi 3D markas & pusat Finish, serta bonus rank `+PTS` sinkron server.
- **28 Dadu 3D Core Bawaan (`modes/ludo/LudoCatalog.gd` & `assets/ludo/dice/`):** Termasuk 10 dadu futuristik ber-atlas UV 3×2 & emisi mata dadu HDR (`quantum_core`, `mecha_titanium`, `plasma_vortex`, `matrix_cipher`, `holo_prism`, `cyber_samurai`, `ion_thruster`, `solar_fusion`, `cryo_zero`, `omega_singularity`).

---

## 4. Strategi Backend DLC & User Rank
- **Keputusan Arsitektur:** Menggunakan **satu backend gabungan** (`thecuptip.nufat.id` di `server/ranking-vercel` + database Turso/libSQL) untuk manajemen DLC (`/api/dlc`) dan data user/rank/VP/misi/shop (`/api/leaderboard`, `/api/match`, `/api/missions`, `/api/shop`, `/api/profile`, `/api/bootstrap`), sambil memakai filter/identitas `ludo3d` (`?game=ludo3d` & `X-Game-Id: ludo3d`) serta pemisahan aset biner/media ke CDN/Drive proxy.
- **Kontrak Sistem Rank `ludo3d` (`RankTiers.gd` ↔ `api/_ludo_rank.js` & `api/_ludo_ai.js`):**
  - 6 Tier (`Prajurit`, `Ksatria`, `Tumenggung`, `Adipati`, `Patih`, `Raja`) dengan batas dinamis `top * [0, 1, 3, 7, 15, 31] / 31` (`DEFAULT_TOP = 2480` → `0, 80, 240, 560, 1200, 2480`, dikendalikan dari Admin Panel via `app_config.ludo_rank`).
  - Rumus skor pertandingan: poin posisi finis (`{2: [20,-10], 3: [25,5,-15], 4: [25,10,-5,-15]}`) `+ 10 * captures - 5 * deaths`, delta PTS `= clamp(round_sym(score / 10), -10, 30)` dikalikan kesulitan (`easy: 0.5`, `normal: 1.0`, `hard: 1.25` bila positif), durasi valid `>= 60s`, dan `RP >= 0`.
  - Pool lawan solo menggunakan 144 bot `ai-bot-l001`..`ai-bot-l144` (`AiAccountsCatalog.gd`) ditambah guest tidak aktif dari server; klaim misi harian khusus `ludo3d` memberi XP (`reward_rp = 0`).

---

## 5. Sistem Login Google & Tamu (Login Sekali, Sesi Dipertahankan)
- **Prinsip Utama:** Layar pilihan masuk (`scripts/LoginGate.gd`) hanya tampil **sekali** saat pertama kali game dibuka (atau setelah pemain memilih **Keluar** di menu Profil). Setelah memilih **Masuk dengan Google** atau **Main sebagai Tamu**, sesi disimpan permanen di `user://google_auth.json` sehingga pembukaan aplikasi berikutnya langsung masuk ke `LudoMainLobby`.
- **Mode Tamu (Guest):** Menyimpan `auth_mode = "guest"` beserta `player_id` lokal (`RankingClient`). Pemain langsung bermain penuh dan bisa menautkan akun Google kapan saja lewat `ProfilePage` tanpa kehilangan progres, VP, atau item.
- **Mode Google (Credential Manager):** Memakai plugin Android `CupTipGoogleSignIn` (`android_plugin/`) → `POST /api/auth` (`action: "google"`) → menyimpan `auth_mode = "google"`, `token`, `expires`, `name`, dan `email_masked`.
- **Validasi Sesi Senyap (Offline-Safe):** Setiap startup saat `is_linked()`, `GoogleAuth.verify_session_silent()` memverifikasi/menyegarkan sesi ke `/api/auth` (`action: "session"`) di latar belakang. Kegagalan jaringan/offline **tidak** menghapus sesi lokal; sesi hanya dicabut bila server membalas `401` eksplisit atau pemain menekan **Keluar**.

## 7. Global Pawn Action & Dance Emotes (`.glb` Hybrid Animation System)
- **Arsitektur Hybrid 2-Lapis (`LudoBoardBuilder.PawnIdlePivot`):**
  1. **Lapis 1 — Native `.glb` `AnimationPlayer` & Global Animation Pack:** Saat pion `.glb` memiliki `AnimationPlayer`, `play_emote(kind)` otomatis mencari clip animasi yang cocok (dari clip bawaan `.glb` maupun `AnimationLibrary` global yang di-inject dari `res://assets/anims/*.glb` atau `user://dlc/anims/*.glb`), memutarnya sekali, lalu kembali halus ke clip `Idle`.
  2. **Lapis 2 — Koreografi Prosedural 3D + VFX (`LudoVfx.spawn_action_vfx`):** Bila model `.glb` tidak memiliki rig/clip tersebut, pion langsung menjalankan koreografi 3D penuh (`disco`, `backflip`, `breakdance`, `wave`, `cheer`, `taunt`, `spin`, `victory`, `dance`, `dizzy`) lengkap dengan efek panggung/not musik/cincin cahaya 3D sehingga 100% pion kompatibel.
- **UI Panel Emote 3 Tab (`LudoMode.gd`):** Tab **Emoticon** (`emote`), **Tarian** (`action` — flashmob 1 tim di papan), dan **Gift** (`throw` — objek lempar ke lawan), seluruhnya tersinkronisasi Mabar via `_sync.broadcast_my_emote(...)`.
- **Ekstensi Fase 2 (DLC Animation Pack & Victory Dance):** Paket `.glb` animasi tanpa mesh (`kind = "anim"`, `user://dlc/anims/<id>.glb`) dan slot *Equipped Victory Dance* di Shop/Profile yang diputar saat Cinematic Perayaan Kemenangan.

---

## 8. Firebase Analytics & Firebase Cloud Messaging (FCM)
- **Plugin Android (`android_plugin_firebase/`):** Satu plugin gabungan `LudoFirebaseAnalytics` (`LudoFirebaseAnalytics.java` + `LudoFirebaseMessagingService.java`) yang membawa `com.google.firebase:firebase-analytics:22.2.0` dan `com.google.firebase:firebase-messaging:24.1.0`, dibuild otomatis di CI (`release-production.yml`) bersama `FIREBASE_GOOGLE_SERVICES_B64` → `android/build/google-services.json`.
- **Kanal & Izin Notifikasi:** Notification channel default `ludo3d_general` dibuat otomatis di Android 8+, sedangkan izin runtime `POST_NOTIFICATIONS` untuk Android 13+ diminta sekali secara halus melalui `AnalyticsManager.ensure_notification_permission_once()` saat pemain masuk ke `LudoMainLobby`.
- **API GDScript (`scripts/AnalyticsManager.gd`):** Auto-request FCM token dan auto-subscribe ke topik broadcast `all_players` di Android, serta menyediakan `subscribe_topic`, `unsubscribe_topic`, `get_fcm_token`, `get_initial_push_data`, dan signal `fcm_token_received` / `fcm_message_received`.

---

## 9. Mode Mabar Offline 1 HP (Local Pass & Play PvP 1–4 Pemain)
- **Konfigurasi Sub-Menu (`modes/ludo/LudoLobby.gd`):** Pilihan mode **`OFFLINE · MABAR 1 HP (PvP)`** menampilkan 4 kotak tombol warna bersih (**Biru, Merah, Kuning, Hijau**) dalam 1 baris tanpa input nama; cukup 1-tap langsung di kotak warna untuk siklus **`HUMAN` → `AI` → `OFF`**, dengan validasi minimal 2 warna aktif (minimal 1 `HUMAN`).
- **Kontrak Payload (`opts["local_pvp"]`):** `{"enabled": true, "slots": {team_color_idx: {"role": "player"|"ai"|"off", "name": String}}}` dipetakan ke indeks papan Ludo melalui `TEAM_COLOR_TO_LUDO` di `modes/ludo/LudoMode.gd`.
- **Aturan Gameplay, Smart Auto Camera ON/OFF & Fair Ranking (`modes/ludo/LudoMode.gd`):** Mendukung 2, 3, atau 4 warna aktif (campuran Human & AI); tombol pill **`AUTO CAM: ON / OFF`** di kanan-atas (tersimpan persisten di `user://ludo_cam_prefs.cfg`) berdampingan dengan tombol kamera normal (toggle 3D `40°` ↔ Atas `81°`). Saat **OFF**, seluruh fitur auto-rotate & auto-elevate nonaktif (kamera normal penuh). Saat **ON**, Solo vs AI stabil di sudut depan-kanan Human, Mabar 1 HP (≥2 Human) merotasi kamera lembut/cooling (`TRANS_SINE`, ~0.98s 90° / ~1.50s 180°) hanya saat ganti giliran Human dengan countdown 10s mulai setelah kamera on posisi, serta pitch & zoom naik halus (`48°` → `56°` → `62°`) saat papan ramai/pilih pion. Pertandingan Pass & Play dengan ≥2 pemain manusia bersifat friendly (tidak melapor/mengubah PTS rank kompetitif server).
- **Sinkronisasi Kosmetik Profil (`scripts/ProfilePage.gd`, `scripts/Main.gd`):** Saat halaman Profil dibuka (`_ready()` dan `refresh()`), state `_sel_avatar`, `_sel_frame`, `_sel_pawn`, `_sel_dice`, dan `_sel_flag` selalu dimuat dari `PlayerProfile` (`user://profile.cfg`) dengan `_refresh_pawn_preview(true)` serta warna tim terakhir dari `_lobby_state["pc"]`, sehingga pion 3D di Profil selalu sesuai pilihan terakhir pemain (tidak reset ke `classic_buddy`).
- **Popup Promo & Event Live (`scripts/PromoPopup.gd`, `scripts/LudoMainLobby.gd`):** Membaca konfigurasi promo aktif dari `DlcManager.get_item_meta("config_promo")` (`promos[]`), mengunduh & men-cache hero PNG transparan ke `user://promos/`, menampilkan kartu dengan efek sinar berputar & hero melayang, tombol CTA menuju halaman tujuan (`shop`, `season`, `missions`, `rank`, `profile`, `pawns`, `daily`, `map`, `url`), serta tombol `PROMO` dengan badge di Lobi Utama.

---

## 10. Rencana Rilis Berikutnya (`1.0.25`) — Kepatuhan Layar Besar (Android 16) & Play Integrity API
- **Status Produksi:** Versi **`1.0.24` (build 24)** resmi disetujui dan live **100%** di Google Play Store (`2026-12-15`).
- **Catatan Play Console untuk Next Release (`1.0.25`, `targetSdk=36`):**
  1. **Hapus Batasan Orientasi & Perubahan Ukuran (Perangkat Layar Besar / Tablet / Foldable / Multi-Window):**
     - **Konfigurasi Godot (`project.godot`):** Ganti `display/window/handheld/orientation=0` (`landscape` 1 arah) menjadi `4` (`sensor_landscape` — mendukung kedua sisi landscape kiri/kanan tanpa pernah masuk mode portrait yang merusak UI 16:9) dengan tetap menjaga `window/stretch/mode="canvas_items"` dan `window/stretch/aspect="expand"`.
     - **Patch Manifest CI (`.github/workflows/release-production.yml` & `build-apk.yml`):** Saat Gradle build (`android/build/AndroidManifest.xml`), pastikan `android:appCategory="game"` (pengecualian resmi game Android 16), `android:resizeableActivity="true"`, `android:screenOrientation="sensorLandscape"`, hapus `minAspectRatio`/`maxAspectRatio`, dan pastikan `android:configChanges` memuat `orientation|screenSize|smallestScreenSize|screenLayout|density`.
     - **Responsivitas UI & Kamera 3D:** Pastikan `LudoMainLobby.gd`, `LudoLobby.gd`, `LudoMode.gd` (termasuk jarak/FOV kamera 3D agar papan tetap penuh pada rasio `4:3`, `1:1` split-screen, hingga `9:16` portrait), `ProfilePage.gd`, `ShopPage.gd`, `LoginGate.gd`, dan `PromoPopup.gd` beradaptasi rapi saat ukuran viewport berubah (`get_viewport().size_changed`).
     - **Verifikasi CI:** Tambahkan cek otomatis di workflow (inspeksi `AndroidManifest.xml` hasil merge/AAB) untuk memastikan tidak ada penguncian orientasi maupun `resizeableActivity="false"`.
  2. **Aktifkan Verdict Opsional Play Integrity API:**
     - Aktifkan verdict opsional pada **Google Play Console → Kelola perlindungan → Play Integrity API** untuk sinyal keamanan perangkat & lisensi tambahan.
     - Opsional: siapkan verifikasi token Play Integrity di backend (`thecuptip.nufat.id`) untuk validasi anti-cheat skor ranked di fase lanjutan.

---

## 11. Smart Tactical AI — 1 Hard Master + Normal Berkarakter (`modes/ludo/LudoMode.gd`)
- **Distribusi Lawan:** Tetap tanpa mode Easy — selalu 1 bot `hard` acak sebagai **`master`** (strategi penuh, zero noise) + bot `normal` lainnya diberi kepribadian unik acak tanpa duplikat (`avenger`, `trapper`, `sprinter`).
- **Memori Dendam (`_ai_grudge` + `_ai_on_capture`):** Setiap kali pion AI dimakan, AI mencatat dendam ke tim pelaku berdasarkan seberapa jauh progres pion korban; AI jadi lebih agresif membuntuti dan memprioritaskan makan balik pelaku dendam, lalu memicu emote reaksi (`laugh`/`cool`) saat dendam terbalas.
- **Strategi Menunggu & Menjebak (`_ai_find_matchpoint_targets`):** Saat ada lawan yang tinggal **1 pion** menuju menang dan pion terakhirnya masih di jalur keliling (`0..50`), AI memberi prioritas tinggi untuk mencegat di posisi `1..6` petak di belakang target (terutama petak Bintang aman) dan **menahan pion penyergap** (memilih menggerakkan pion lain bila masih ada pilihan) agar tidak kebablasan melewati lawan.
- **Kesadaran Blokade & Mode Khusus:** AI mendukung taktik menumpuk 2 pion pada map ber-blokade (`_blockade`), menghindar dari zona merah `Meteor Arena`, berburu kotak `Ludo Turbo`, dan merebut/mengawal `Mahkota Emas` hingga Finish.
- **UI Profil Tanpa Scroll (`scripts/ProfilePage.gd`):** Panel kiri profil menggunakan kartu identitas neon ringkas (`86×86` avatar + nama + UID + 4 badge), podium 3D proporsional (`205×174`), dan kartu Akun Google horizontal (`HBoxContainer`) sehingga seluruh komponen tampil utuh di layar landscape HP tanpa terpotong dan tanpa perlu scroll awal.
- **Performa Lobi Mobile (`scripts/LudoMainLobby.gd`, `scripts/ProfilePage.gd`):** Tanpa redraw 60 FPS pada kartu map statis (`MapPosterArt`), throttle partikel & Ken Burns background (`20–24 FPS`), caching texture BG (`_bg_tex_cache`), `scroll_deadzone = 6`, shadow kartu ringan (`5–8px`), serta auto-pause `SubViewport` 3D Profil (`MSAA_DISABLED` + `UPDATE_DISABLED` saat hidden).
- **Transisi Masuk Arena Smooth 0% → 100% (`scripts/Main.gd`, `modes/ludo/LudoMode.gd`):** `_launch_match()` menampilkan `_show_match_loading_overlay()` dengan fade-in `0.14s` dan progress bar dimulai tepat dari `0%` (`Vector2(0, 8)` + label `%` + gradasi cyan→emas), lalu memanggil `LudoMode.start_mode_async()` yang memancarkan `load_progress` di antara tahap berat (`build_scene`, kamera/dadu, pion 3D, HUD) dengan tween `TRANS_CUBIC` mulus `0% → 100%` sebelum BGM mulai & fade-out `0.26s`.
- **Scroll Halus Galeri Avatar & Pion (`scripts/ProfilePage.gd`):** `AvatarCardTile` & `PawnCardTile` menggunakan `clip_contents = true` (tanpa 90 GPU clip pass), direct touch-drag forwarding ke `ScrollContainer` induk, dan lazy-build 90 kartu pion hanya saat tab `PION 3D` dibuka.
- **Selebrasi Kemenangan Instan (`modes/ludo/LudoMode.gd`):** Saat pemain manusia finis lebih dulu (`_on_team_finished`) walau AI lain belum selesai, modal polos `NONTON / MAIN LAGI / LOBI` dihapus — mode Solo langsung memicu `_finish_game()` (Victory Cinematic 360° + kembang api + confetti + Podium 3D Kemenangan + peringkat AI otomatis dari `_compute_ludo_placements()`), sedangkan Online Mabar / Pass & Play memicu `_play_early_finish_celebration()` (fanfare, kembang api, confetti, pion menari, banner `🏆 JUARA #1!`) sambil match teman berlanjut.
