# TODO — 3D Ludo (Standalone Game)

> **Status:** Versi **`1.0.24` (build 24)** resmi **LIVE 100%** di Google Play Store (`2026-12-15`)! Fokus berikutnya: **Phase 22 (`1.0.25`)** — menyelesaikan 2 catatan Google Play Console (*dukungan layar besar tanpa batas orientasi/resize* & *verdict opsional Play Integrity API*).

---

## Phase 1: Fondasi Standalone & Audit Gameplay (Done)
- [x] Proyek mandiri `~/3d-ludo` (`id.nufat.ludo3d`) dengan `PLAN.md` dan `TODO.md`
- [x] Audit paritas gameplay offline & online (`LudoMode.gd`, `LudoBoardBuilder.gd`, `LudoCatalog.gd`, `LudoMabar.gd`, `LudoNet.gd`, `MabarNet.gd`, `DlcManager.gd`)
- [x] Identitas standalone `ludo3d` terpasang di `RankingClient.gd` dan `DlcManager.gd`

## Phase 2: Menyamakan Lobi Utama `3D Ludo` dengan `The Cup Tip` (`LudoMainLobby.gd`)
- [x] **Header Kiri (Profile Chip + Nav):** Pasang Profile Chip neon (Avatar `AvatarCatalog` + Frame + Nama + Pill Warna Tim + `★ LV.X · Rank` + mini XP bar) dan 3 tombol `CyberNavBtn` (`MISI` dengan badge klaim, `RANK`/Battle Pass, `SHOP`)
- [x] **Header Tengah (Logo & Pita):** Pasang logo bersayap emas + mahkota (`WingedLogoArt`) bertuliskan `3D LUDO` dan pita `HexBanner` (`PILIH MAP LUDO`)
- [x] **Header Kanan (Aksi & Currency):** Tambahkan `GearButton` (panel Settings/Bahasa/Status), `RankButton` (piala Leaderboard `RankingPanel`), serta currency pill `VP` (tombol `+` Sponsor Ad) dan `RP` (tombol `+` Ranking)
- [x] **Carousel Geser Map Gaya Cyber:** Upgrade kartu map di `LudoMainLobby.gd` menjadi kartu chamfered neon (`310×408` atau proporsional) dengan vignette bawah, badge kategori/DLC, `CyberArrowBtn` (`◀`/`▶`), snap smooth saat geser, dan `HexBulletButton` (`PILIH MAP ▶` / `BUKA PAPAN`)
- [x] **Handling Unlock DLC di Lobi Utama:** Pastikan tap kartu map DLC terkunci di Lobi Utama bisa langsung memicu beli VP (`RankingClient.buy_cosmetic`) atau menampilkan hint syarat unlock (Battle Pass/Misi)
- [x] **Bottom Cyber Dock:** Bungkus footer dot indikator + tagline/versi menjadi `PanelContainer` Bottom Cyber Dock bergaya `LobbyMenu.gd`
- [x] **Sinkronisasi Signal Realtime:** Hubungkan signal `RankingClient` (`profile_bootstrapped`, `profile_synced`, `missions_loaded`, `mission_claimed`, `item_purchased`) agar saldo `VP`, `RP`, XP bar, dan badge `MISI` di Lobi Utama selalu update otomatis

## Phase 3: Alur Masuk Sub-Menu Warna, Type Game & Dadu (`Main.gd` → `LudoLobby.gd`)
- [x] **Direct Sub-Menu Entry:** Ubah `LudoLobby.gd` agar saat dibuka dari `Main.gd` langsung masuk ke `_view_mode = "sub_menu"` (tidak menampilkan pilih map 2 kali)
- [x] **Sinkronisasi State Map & Opsi:** Sinkronkan key `ludo_board` ↔ `map`, `ludo_dice`, `ludo_flag`, `ludo_players`, dan `pc` antara `Main.gd` dan `LudoLobby.gd` agar map yang dipilih dari carousel Lobi Utama langsung tampil di banner Sub-Menu
- [x] **Verifikasi Pilihan di Sub-Menu:** Pastikan di Sub-Menu tersedia lengkap:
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
---

## Phase 5: Galeri Karakter Pion 3D (`.glb`) — Core & Global DLC (Done)

### Target Arsitektur
- **Core Skins (`res://assets/pawns/*.glb`):** 6 pion 3D stylized low-poly bawaan (`classic_buddy`, `raja_dadu`, `ksatria_merah`, `ninja_hijau`, `penyihir_dadu`, `pion_mecha`) yang langsung tersedia offline di APK.
- **Global DLC Skins (`kind = "pawn"`, `user://dlc/pawns/<id>.glb`):** Skin pion tambahan diunduh dinamis dari backend `https://thecuptip.nufat.id/api/dlc` (termasuk model hasil Blender / Image-to-3D dari koleksi avatar HD) dengan `thumb_url`, `unlock_type` (`free`/`vp`/`coin`/`rank`), dan `target_games = "ludo3d"`.
- **Standar Aset `.glb` Pion:** Pivot tepat di dasar `(0, 0, 0)`, tinggi ~`1.8` unit (menghadap `+Z`), target `< 4.000` tris & `< 300 KB` per file, mendukung material slot `TeamPrimary`/`TeamAccent` (plus cincin warna tim di kaki pion) agar 4 warna tim selalu jelas saat bermain.

### Checklist Implementasi
- [x] **5.1 Backend & MCP (`crate-buddies` & `mcp-coding-server`):**
  - [x] Tambah `"pawn"` ke `VALID_KINDS` di `server/ranking-vercel/api/dlc.js` dan dropdown Admin Panel (`index.html`).
  - [x] Tambah `"pawn"` ke dokumentasi/schema `adminpanel_upsert_dlc` di `mcp-coding-server` dan restart MCP.
  - [x] Verifikasi endpoint live `GET /api/dlc?game=ludo3d` mengembalikan paket `kind = "pawn"`.
- [x] **5.2 Aset Model 3D `.glb` Core (6 Pion Pertama):**
  - [x] Buat generator skrip 3D low-poly (Python `trimesh`/Blender) untuk mengekspor 5 pion 3D baru (`raja_dadu.glb`, `ksatria_merah.glb`, `ninja_hijau.glb`, `penyihir_dadu.glb`, `pion_mecha.glb`) + pertahankan `buddy.glb` sebagai `classic_buddy`.
  - [x] Validasi skala, pivot `y=0`, orientasi, ukuran file (`< 300 KB`), dan tampilan tekstur/warna tim.
- [x] **5.3 Katalog & Loader Runtime (`PawnCatalog.gd` + `DlcManager.gd` + `PlayerProfile.gd`):**
  - [x] Tambah folder `user://dlc/pawns` dan handler `kind == "pawn"` (`.glb` + thumbnail) di `scripts/DlcManager.gd` dengan validasi header biner `glTF`.
  - [x] Buat `scripts/PawnCatalog.gd` yang menggabungkan daftar **Core** + **Global DLC**, serta loader `load_pawn_scene(pawn_id)` berbasis `GLTFDocument` + `GLTFState` dengan cache di memori dan fallback aman ke `buddy.glb`.
  - [x] Tambah field persisten `equipped_pawn_id` (default `"classic_buddy"`) di `scripts/PlayerProfile.gd` (dan sinkronisasi profil/loadout ke `RankingClient.gd`).
- [x] **5.4 Integrasi Gameplay & Mabar (`LudoBoardBuilder.gd`, `LudoMode.gd`, `MabarNet.gd`):**
  - [x] Update `LudoBoardBuilder.create_pawn_mesh()` agar menerima `pawn_id`, meng-instantiate scene `.glb` dari `PawnCatalog`, menerapkan pewarnaan tim + cincin warna tim di dasar, dan menempelkan collider + `PawnCallout` secara konsisten.
  - [x] Terapkan pion aktif pemain di `LudoMode.gd`, acak pion koleksi untuk lawan AI agar papan lebih variatif, dan kirim `pawn_id` lewat `MabarNet` untuk mode online.
- [x] **5.5 UI Galeri Karakter Pion 3D (`WorkshopPage.gd` / `PawnGalleryPage.gd`):**
  - [ ] Tambah tab/halaman **GALERI PION** (dapat diakses dari Lobby, Sub-Menu `LudoLobby`, dan `WorkshopPage`).
  - [x] Tampilkan **Preview 3D Berputar (`SubViewport` + `Camera3D` + pencahayaan studio + switcher 4 warna tim)** untuk melihat pion `.glb` secara langsung sebelum dipasang/diunduh.
  - [x] Tampilkan grid kartu karakter (filter `SEMUA` / `BAWAAN` / `DLC GLOBAL`) lengkap dengan badge (`TERPASANG`, `BAWAAN`, `UNDUH DLC`, `TERKUNCI RANK/VP`) dan aksi **PAKAI / UNDUH / BELI**.
- [ ] **5.6 Pengujian & Rilis:**
  - [ ] Uji `gdparse` semua script terkait + uji runtime unduh 1 contoh pion DLC global dari `https://thecuptip.nufat.id/api/dlc`.
  - [ ] Uji performa FPS di Android (4 pemain × 4 pion = 16 pion di papan) serta build APK/AAB via GitHub Actions.
---

## Phase 6: Polishing Lanjutan, Mabar Skin Sync & Global DLC Live (Next)
- [x] **6.1 Sinkronisasi Pion `.glb` & Dadu di Mabar Online (`MabarNet.gd`, `LudoMode.gd`):** Kirim `pawn_id` dan `dice_id` tiap pemain di payload room Mabar agar skin 3D masing-masing pemain tampil di semua perangkat.
- [x] **6.2 Publikasi Contoh Pion 3D Global DLC (`kind = "pawn"`):** Unggah `bajak_dadu.glb` & `ratu_permata.glb` + thumbnail ke server `/api/dlc` (`target_games = "ludo3d"`) dan uji unduh live dari tab **DLC GLOBAL** di Android.
- [x] **6.3 Lepas Instan Lease Bot AI (`api/_ludo_ai.js`):** Hapus entri `ludo_ai_leases` milik 3 bot segera saat `POST /api/match` (solo selesai) agar bot langsung kembali tersedia di pool tanpa menunggu 6 menit penuh.
- [x] **6.4 Pemisahan Season/Battle Pass & Form Shop Admin (`ranking-vercel`):** Pisahkan Season/Battle Pass `ludo3d` vs `cuptip` (`api/bootstrap.js`, `api/_tier.js`) dan lengkapi form kelola item Shop di Admin Panel.
- [ ] **6.5 Uji Perangkat Android (APK terbaru):** Verifikasi 50 avatar Ludo, 12 dadu 3D (VP & Rank unlock + tombol `PAKAI`), 6 pion `.glb` Core + Preview 3D di Shop 5 tab besar, kartu login besar, dan geser/posisi sendiri di Rank.
---

## Phase 7: Emote Mabar + Reaksi AI, VFX 3D & Perayaan Juara Menang/Kalah (Done)
- [x] **7.1 Emote Mabar Online (`LudoNet.gd`, `LudoSync.gd`, `LudoMode.gd`):** Tambah paket `ludo_emote` agar emote (`cheer`/`spin`/`dance`/`taunt`/`dizzy`) terkirim dan tampil realtime di layar pemain lain saat Mabar.
- [x] **7.2 Reaksi Emote AI Natural (`LudoMode.gd`):** Lawan AI bereaksi otomatis dengan emote (`taunt`/`spin` saat makan pion, `cheer` saat dapat dadu 6, `dizzy` saat 3× angka 6 hangus).
- [x] **7.3 Efek VFX 3D Instan (`LudoMode.gd`):** Tambah *shockwave* neon + ledakan partikel 3D saat dadu keluar **6**, saat **capture/makan pion**, dan ledakan **konfeti emas 3D** saat pion masuk Mahkota Tengah.
- [x] **7.4 Perayaan Akhir Pertandingan Menang vs Kalah (`LudoMode.gd`):**
  - Menang: 3 gelombang konfeti emas 3D di papan, seluruh pionmu joget/salto, plus **Panggung Perayaan 3D Live** pionmu menari di dalam modal juara.
  - Kalah: Pionmu bergaya `dizzy` lucu di papan & di Panggung 3D modal kalah, sementara pion tim pemenang joget merayakan kemenangan.
- [x] **7.5 Login Bonus 7 Hari (`PlayerProfile.gd`, `LudoMainLobby.gd`):** Tombol **HADIAH** ber-badge notifikasi di Lobi Utama + kalender klaim 7 hari (+50 sampai +350 VP + bonus Dadu Cyber Neon di Hari ke-7).
- [x] **7.6 Statistik Ludo & Gelar Profil (`PlayerProfile.gd`, `ProfilePage.gd`):** Ganti K/D Ratio menjadi Total Menang Ludo + 8 Gelar Milestone Profil yang terbuka otomatis & dapat diganti langsung di Profil.
- [ ] **7.7 Backlog Lanjutan (Opsional):** Mode Ludo Turbo (Petak Power-Up).

---

## Phase 8: Koleksi 11 Karakter Chibi Poster Resmi (`.glb` + Thumbnail Estetik Profil)
- [x] **8.1 Desain & Ekstrak 11 Thumbnail Potret Estetik (`assets/pawns/thumbs/*.jpg`):** Potong & poles 11 potret `256×256` langsung dari poster resmi `191901.png` (`chibi_pangeran`, `chibi_robot`, `chibi_astronot`, `chibi_penguin`, `chibi_ondel`, `chibi_shogun`, `chibi_kucing_disko`, `chibi_ninja_beat`, `chibi_samurai_muda`, `chibi_panda_beat`, `chibi_malaikat`) agar tampil tajam & estetik di halaman Profil & Galeri Pion.
- [x] **8.2 Generator 11 Model 3D Chibi (`tools/gen_poster11_pawns.py` → `assets/pawns/chibi_*.glb`):** Bangun 11 model `.glb` bergaya Chibi PBR dengan aksesoris khas tiap karakter, alas datar sumbu-Y bebas bug roda vertikal, dan normalisasi seragam `H = 1.35`, `Ymin = 0.000`.
- [x] **8.3 Registrasi Katalog & Manifest Studio (`scripts/PawnCatalog.gd`, `web-studio/data/manifest.json`):** Daftarkan seluruh 11 karakter Chibi Poster lengkap dengan `thumb_path` baru dan perbarui manifest 3D Ludo Studio (total 47 pion).
- [ ] **8.4 Verifikasi Visual di Profil, Galeri Pion & 3D Ludo Studio:** Cek tampilan kartu thumbnail estetik di halaman Profil/Lobby Android dan inspeksi 3D di Studio.

---

## Phase 9: Audit & Sinkronisasi Sistem Rank Server ↔ Game & UI (Done)
- [x] **9.1 Katalog 144 Bot AI Ludo (`scripts/AiAccountsCatalog.gd`, `scripts/RankingClient.gd`):** Samakan 144 bot lokal (`ai-bot-l001`..`ai-bot-l144`) dengan `LUDO_AI` di `api/_ludo_ai.js`, terima guest bot dari matchmaking server, teruskan field `deaths` AI ke `/api/match`, dan samakan rumus `_compute_ai_match_delta` untuk Ludo.
- [x] **9.2 Header Lobi Utama (`scripts/LudoMainLobby.gd`, `scripts/RankingClient.gd`):** Perbaiki signature handler signal (`mission_claimed`, `item_purchased`), hubungkan `leaderboard_loaded` & `sync_completed`, perbaiki typo `claimable_missions_count()`, dan tambah `level_progress_ratio()` untuk mini XP bar.
- [x] **9.3 Konsistensi Hadiah Misi & Status Unranked (`api/_ludo_rank.js`, `MissionsPage.gd`, `RankingPanel.gd`, `PlayerProfile.gd`, `SeasonProgressPage.gd`, `LudoMode.gd`):** Kunci `reward_rp = 0` pada misi Ludo agar UI tidak menampilkan `+PTS` semu, kenali status `"Belum Berperingkat"` di Leaderboard & Season Progress, ubah default tier ke `"Prajurit"`, serta tampilkan delta PTS lokal langsung di modal akhir pertandingan.
- [x] **9.4 Sinkronisasi Total 16 Map Bonus Rank & Rumus AI Lokal (`api/_ludo_rank.js`, `api/match.js`, `RankingClient.gd`, `RANK_RULES.md`):** Tambah 6 map baru (`istana_langit`, `kastil_penyihir`, `hutan_naga`, `sawah_aurora`, `monas_jakarta`, `gurun_malam`) ke `DEFAULT_MAP_RANK_BONUS` server, perbarui `match_history.rp_delta` Ludo setelah `applyLudoSolo`/`submitLudoReport`, dan samakan `_compute_ai_match_delta` lokal dengan `aiDeltaFor` server (`diff_mult` + `map_bonus` + lantai 0).

---

## Phase 10: Dua Map Core Baru yang Segar (`samudra_karang` & `kutub_kristal`) (Done)
- [x] **10.1 Map Core #1 — Laguna Karang Mutiara (`modes/ludo/boards/samudra_karang.json`):** Tema bawah laut tropis pirus dengan ubin riak air mutiara (`tile_style: "coral"`), Kerang Mutiara Raksasa terbuka + Mutiara bercahaya melayang di tengah (`center_style: "pearl_shell"`), gugus karang bercabang & diorama laguna (`yard_deco: "coral_reef"`), serta aturan giliran bonus dari angka 6 & makan pion.
- [x] **10.2 Map Core #2 — Gletser Aurora Kristal (`modes/ludo/boards/kutub_kristal.json`):** Tema dataran es sebening kaca di bawah langit Aurora Borealis dengan ubin faset es (`tile_style: "ice"`), Obelisk Kristal Es melayang ber-halo aurora (`center_style: "ice_crystal"`), kristal kuarsa heksagonal & teras gletser (`yard_deco: "ice_crystal"`), aturan blokade beku, serta partikel salju (`snow`) di Lobi Utama.
- [x] **10.3 Aset Poster & Backdrop + Integrasi Lobi & Studio (`assets/ludo/*`, `LudoCatalog.gd`, `LudoMainLobby.gd`, `web-studio/data/manifest.json`):** Tambahkan `poster_samudra_karang.jpg`, `bg_samudra_karang.jpg`, `poster_kutub_kristal.jpg`, dan `bg_kutub_kristal.jpg`, daftarkan di urutan terdepan `BUILTIN_ORDER`, dan perbarui manifest Studio.

---

## Phase 11: 10 Core Dadu 3D Futuristik Ber-Atlas UV & Emisi HDR (Done)
- [x] **11.1 Generator 10 Atlas UV 3×2 & Thumbnail Pameran 3D (`tools/gen_futuristic_dice.py` → `assets/ludo/dice/`):** Bangun 10 skin dadu futuristik (`quantum_core`, `mecha_titanium`, `plasma_vortex`, `matrix_cipher`, `holo_prism`, `cyber_samurai`, `ion_thruster`, `solar_fusion`, `cryo_zero`, `omega_singularity`) lengkap dengan pola PCB/karbon/matriks/singularitas, bingkai chamfer neon, dan thumbnail kubus 3D isometrik di atas pedestal reaktor.
- [x] **11.2 Emisi HDR Mata Dadu pada Dadu Atlas (`modes/ludo/LudoBoardBuilder.gd`):** Aktifkan dukungan `pip_emission` selektif untuk dadu ber-atlas UV agar mata dadu laser berpendar tajam di 3D tanpa mencuci warna bodi gelap.
- [x] **11.3 Registrasi Katalog & Preferensi AI (`modes/ludo/LudoCatalog.gd`, `modes/ludo/LudoMode.gd`):** Daftarkan ke-10 dadu baru ke `BUILTIN_DICE_ORDER` & `BUILTIN_DICE` (4 Gratis, 3 VP, 3 Rank sesuai skala baru) serta tambahkan ke variasi dadu lawan AI.

---

## Phase 12: Koleksi Map Fantasi Baru & Variasi Bentuk Base (Next — dikerjakan satu per satu)
Pola tiap map (ikuti Phase 10): `modes/ludo/boards/<id>.json` (`tile_style`, `center_style`, `yard_deco`, aturan) + gaya baru di `modes/ludo/LudoBoardBuilder.gd` + `poster_<id>.jpg` & `bg_<id>.jpg` di `assets/ludo/` + daftar di `BUILTIN_ORDER` (`LudoCatalog.gd`) + perbarui `web-studio/data/manifest.json` (`python3 tools/export_studio_manifest.py`). Arah visual: **fantasi cerah biru-emas, bukan sci-fi**.

### Tema papan baru (urutan prioritas)
- [x] **12.1 Kastil Penyihir (`kastil_penyihir`) — kode & aset selesai, belum diuji di Godot/perangkat (uji di 12.15):** menara melayang di tiap sudut, lantai catur rune bercahaya, Kristal Sihir melayang di pusat. Implementasi: `tile_style: rune` (cincin rune + belah ketupat bercahaya), `yard_deco: wizard_tower`, `center_style: magic_crystal`, jalur `rolling` (amp 0.34), `tools/gen_kastil_penyihir_art.py` (poster & backdrop), terdaftar di `LudoCatalog.gd` (+5 PTS) & lobi (`SIHIR · PAPAN 3D`, partikel firefly). Manifest Studio belum diregenerasi (menunggu map Gurun Malam & Sawah Aurora selesai).
- [x] **12.2 Hutan Naga Kayangan (`hutan_naga`) — kode & aset selesai, belum diuji di Godot/perangkat (uji di 12.15):** akar pohon raksasa sebagai jalur, lentera peri, naga kecil melingkar di pusat. Implementasi: `tile_style: root` (serat kayu, lumut sudut, urat & bintik cahaya hijau), `yard_deco: fairy_lantern` (tiang lentera + daun + jamur), `center_style: dragon_coil` (tunggul berakar + naga zamrud 2 gulungan bertanduk emas), jalur `rolling` (amp 0.30), `tools/gen_hutan_naga_art.py`, terdaftar di `LudoCatalog.gd` (+5 PTS) & lobi (`RIMBA · PAPAN 3D`).
- [ ] **12.3 Gunung Api Bromo Fantasi (`bromo_fantasi`):** jalur batu hitam dengan retakan lava bercahaya, kawah menyala di tengah sebagai home.
- [ ] **12.4 Istana Es Krim Awan (`istana_awan`):** jalur wafer & krim di atas awan, nuansa "dessert kingdom" (bedakan dari Candy Lollipop).
- [ ] **12.5 Kerajaan Bawah Laut Atlantis (`atlantis`):** ubin giok & gelembung, kerang raksasa di pusat (bedakan dari Samudra Karang).
- [ ] **12.6 Pasar Malam Lampion (`pasar_lampion`):** lantai kayu, lampion menggantung, bianglala di pusat.
- [ ] **12.7 Wayang Kulit Bayangan (`wayang_bayangan`):** papan layar kain, siluet gunungan, budaya Nusantara.
- [ ] **12.8 Hutan Jamur Raksasa (`hutan_jamur`):** jalur di atas topi jamur, kunang-kunang, warna 4 base mudah dibedakan.

### Variasi bentuk base model (jalur naik-turun)
Konsep: urutan 52 petak + kolom home TIDAK berubah (aturan & gameplay sama); hanya tinggi (sumbu Y) tiap petak yang berbeda, pion melangkah naik/turun mengikuti selisih tinggi. Opsi `base_style` di JSON papan (`flat` = default, `rolling`, `terrace`, `spiral`).
- [x] **12.9 Dasar teknis ketinggian petak (kode selesai; uji di 12.13):** `base_style` + fungsi tinggi petak per indeks di `LudoBoardBuilder.gd`; animasi lompat pion mengikuti selisih tinggi antar petak; kamera & raycast sentuh tidak meleset di petak tinggi; fallback `flat` bila tidak ada opsi. Implementasi: `"board": {"elevation": {"style": "rolling", "amp": 0.34}}` di JSON papan; `LudoBoardBuilder.track_elev(idx)` dipakai petak, panah, bintang & `pawn_world_pos` (satu bukit per sisi, tinggi nol di pintu masuk lane home).
- [x] **12.10 Gaya `rolling` — jalur bergelombang (kode selesai; aktifkan per map lewat JSON, uji di 12.13):** tinggi petak mengikuti kurva halus (naik di tikungan, turun di lurusan) seperti bukit/ombak; pion tetap jelas dari kamera atas.
- [ ] **12.11 Gaya `terrace` — empat teras bertangga:** tiap sisi beda level (mis. Biru terendah, Kuning tertinggi) dengan tangga/ramp pendek di sudut; periksa petak tinggi tidak menutupi petak di belakangnya dari sudut kamera.
- [ ] **12.12 Gaya `spiral` — spiral ke pusat (versi spesial untuk satu map):** jalur luar rendah, kolom home menanjak seperti tangga ke podium tengah; cocok untuk Kastil Penyihir atau Hutan Jamur.
- [ ] **12.13 Uji gaya naik-turun:** sentuhan petak, kamera, performa di Android; pastikan aturan makan/blokade/home tidak berubah.

### Pendukung tiap map
- [ ] **12.14 Aset per map:** poster + backdrop (`poster_<id>.jpg`, `bg_<id>.jpg`) dan thumbnail DLC; daftarkan di katalog & manifest Studio.
- [ ] **12.15 Uji tiap map:** muat di Lobi, 2P & 4P, format Klasik & Cepat, performa di perangkat Android.
- [ ] **12.16 Redesign Lobi/sub-menu bertema Fantasi** (referensi biru-emas bubbly; ganti gaya `CyberUiKit`/`CyberPageKit` yang sci-fi) — sub-task terpisah, tentukan cakupan dulu.

---

## Phase 13: 5 Map Core Baru Nusantara & Fantasi dengan Track Naik-Turun & Zona Aman 3D Kustom (Done)
- [x] **13.1 Kawah Bromo Lava (`bromo_lava`, `+5 PTS`):** Jalur batu vulkanik berretak lava (`elevation: pyramid 0.65`), kawah menyala di pusat (`center_style: volcano`), menara batu bara di markas (`yard_deco: lava_spire`), zona aman 4 obor obsidian, aturan `6×2` + blokade.
- [x] **13.2 Pasar Apung Lampion (`pasar_apung`, `+2 PTS`):** Papan dermaga kayu di atas sungai senja (`elevation: rolling 0.32`), paviliun lampion di tengah (`center_style: lantern_pavilion`), perahu jukung di 4 markas (`yard_deco: jukung_boat`), zona aman lentera dermaga, aturan standar `6×3` + `+1` capture.
- [x] **13.3 Taman Sakura Torii (`taman_sakura`, `+4 PTS`):** Jalur batu Zen & kelopak sakura (`elevation: pyramid 0.50`), pagoda emas di pusat (`center_style: pagoda`), pohon sakura di 4 markas (`yard_deco: sakura_tree`), zona aman **Gerbang Torii Merah Mini**, aturan blokade (`x2`).
- [x] **13.4 Raja Ampat Karst (`raja_ampat`, `+3 PTS`):** Pulau karst hijau di 4 sudut (`yard_deco: karst_island`), jembatan batu-kayu di atas laguna biru (`elevation: rolling 0.28`), menara pandang karst di pusat (`center_style: karst_tower`), zona aman kompas emas, aturan klasik (`+0` capture).
- [x] **13.5 Kota Jamur Kunang-Kunang (`hutan_jamur`, `+4 PTS`):** Petak topi jamur warna-warni (`elevation: rolling 0.36`), jamur raksasa bercahaya di tengah (`center_style: giant_mushroom`), gugus jamur menyala di 4 markas (`yard_deco: glow_mushroom`), zona aman kelopak bunga bercahaya, aturan `6×2`.
- [x] **13.6 Aset Poster & Backdrop + Katalog, Server Rank & Studio Manifest:** Generate `poster_<id>.jpg` & `bg_<id>.jpg` (1280×720) untuk ke-5 map, daftarkan di `LudoCatalog.gd`, `LudoMainLobby.gd`, `RANK_RULES.md`, server `_ludo_rank.js`, dan `web-studio/data/manifest.json`.

---

## Phase 14: 5 Mode Gameplay Anti-Mainstream — All Maps & Map Khusus (Done — detail di `PLAN_GAMEPLAY_MODES.md`)
- [x] **14.0 Fondasi Selector Mode di Sub-Menu (`LudoLobby.gd`, `LudoMode.gd`):** Hapus pilih map di Sub-Menu (pilih map tetap di Main Lobby) dan ganti dengan pemilih **Mode Game** (`KLASIK LUDO`, `LUDO TURBO`, `REVERSE CHAOS`, `METEOR ARENA`, `ULTIMATE DADU`, `REBUT MAHKOTA`) yang bisa dipakai di semua 21 map.
- [x] **14.1 Item 1 — Ludo Turbo Power-Up & Swap (`powerup`):** Kotak misteri 3D (Perisai Emas kebal 2 giliran, Tukar Posisi/Swap, Dash +3, Ranjau mundur 3 langkah) + auto-respawn.
- [x] **14.2 Item 2 — Reverse Chaos (`reverse`):** 4 Petak Portal Panah 3D yang membalik arah giliran seluruh papan.
- [x] **14.3 Item 3 — Meteor Arena (`meteor`):** 2 zona merah peringatan 1 giliran + hantaman Meteor 3D tiap 4 ronde.
- [x] **14.4 Item 4 — Ultimate Dadu (`skill_card`):** Bar ULTI (+50% makan, +25% angka 6) memicu Dadu Emas 6 otomatis saat 100%.
- [x] **14.5 Item 5 — Rebut Mahkota (`king_crown`):** 1 Mahkota Emas 3D perebutan di jalur luar (+2 poin/giliran, rebut saat makan, menang instan di 15 poin atau Finish bawa mahkota).
- [x] **14.6 Sinkronisasi Mabar Online (`LudoNet.gd`, `LudoSync.gd`, `LudoLobby.gd`, `LudoMode.gd`):** Host menyiarkan pilihan mode di lobi (`ludo_gmode_lobby`) & snapshot state Host-Authoritative (`ludo_gmode`) sehingga posisi 3D Power-Up, Meteor, arah Reverse, Bar ULTI, Mahkota Emas, serta efek Swap/Dash/Ranjau/Meteor 100% sinkron di semua HP.


---

## Phase 15: DLC Emote & GIF Animasi via 3D Ludo Studio (Default FREE Promo) (Done)
- [x] **15.1 Auto-Download DLC Emote/GIF (`scripts/DlcManager.gd`):** Paket `emote_*` otomatis ikut diunduh saat startup bersama aset Mabar lain agar stiker/GIF tampil sinkron tanpa rebuild APK.
- [x] **15.2 Katalog & Sprite Sheet Parser (`modes/ludo/LudoEmoteCatalog.gd`):** Dukungan `.png`/`.webp`/`.jpg`/`.img`, pembacaan metadata `frames`/`cols`/`rows`/`fps`/`is_gif` dari `meta_json`, crop Frame 0 (`AtlasTexture`) via `get_emote_icon_texture()`, dan prioritas emote DLC terbaru di baris atas grid.
- [x] **15.3 Bubble 3D Animasi GIF & Badge (`modes/ludo/LudoVfx.gd`, `modes/ludo/LudoMode.gd`):** `Sprite3D` memutar `hframes`/`vframes`/`frame` sesuai `fps` untuk GIF animasi + normalisasi `pixel_size`, serta badge `GIF` pada tombol emote di panel.


---

## Phase 16: Sistem QA DLC (`draft` → `review` → `published`) + Mode QA & APK `3D Ludo QA` (Done — detail di `PLAN_DLC_QA.md`)
- [x] **16.1 Server QA Status (`crate-buddies` `api/dlc.js`):** Tambah kolom `qa_status` (`draft | review | published | archived`), `qa_notes`, filter `?channel=review&qa_key=...` (`no-store`), aksi `set_qa_status`, dan endpoint publik `verify_qa_voucher`.
- [x] **16.2 Studio QA Controls (`3d-ludo-studio`):** Default publish ke `review` (Siap QA), filter status (`Draft / Review / Published / Archived`), serta tombol 1-klik **Kirim ke QA** & **Approve & Publish Live** di `LivePackagesSection.tsx`.
- [x] **16.3 Client Opsi A — Shop Kode Voucher & Mode QA (`scripts/DlcManager.gd`, `scripts/WorkshopPage.gd`, `scripts/LudoMainLobby.gd`):** Tombol **VOUCHER** di Shop sebagai gerbang kode promo & kode DLC Preview (`QA-LUDO-2026` / `QA-OFF`), simpan di `user://qa_mode.cfg`, request `?channel=review`, dan badge `QA PREVIEW` di lobi.
- [x] **16.4 Client Opsi B — APK Staging Terpisah Tanpa Clone (`.github/workflows/build-qa-apk.yml`):** Build otomatis `id.nufat.ludo3d.qa` (`3D Ludo QA`) dengan `qa_build.cfg` aktif dari repo yang sama agar bisa di-install berdampingan dengan APK Play Store.


---

## Phase 17: Pro Esports UI Overhaul — Shop, Rank, Leaderboard & Profile (Done)
- [x] **17.1 Design System (`scripts/EsportsStyle.gd`):** Palet Dark Obsidian-Navy + Glassmorphism + aksen Neon Cyan/Gold/Magenta/Emerald, sudut presisi (`8–12px`), *top accent bar*, tombol Pro Esports tanpa bevel kartun tebal, tab bergaris bawah neon, kartu rarity, & kartu Podium Top 3.
- [x] **17.2 Shop (`scripts/WorkshopPage.gd`):** Header glassmorphism `ARMORY · SHOP 3D LUDO`, tab kategori neon bar, kartu pion/item dengan border rarity & latar studio gelap.
- [x] **17.3 Rank (`scripts/SeasonProgressPage.gd`):** Header `SEASON & RANK DIVISION`, Hero Player Card obsidian-emas, progress bar slim bercahaya, 4 stat chip tajam, & panel ladder/hadiah Esports.
- [x] **17.4 Leaderboard (`scripts/RankingPanel.gd`):** Podium **TOP 3 CHAMPION** (#2 Perak kiri, #1 Emas tengah lebih tinggi bermahkota, #3 Perunggu kanan), tabel turnamen modern #4+, & tab Esports.
- [x] **17.5 Profile (`scripts/ProfilePage.gd`):** Seragamkan `HudFrame`, header bar glassmorphism, & judul `PLAYER PROFILE & LOADOUT` dengan `EsportsStyle.gd`.
- [x] **17.6 Fix Elevasi Piramida Map Candi & Map Menanjak (`modes/ludo/LudoBoardBuilder.gd`, `modes/ludo/boards/candi_nusantara.json`):** Izinkan `elevation.style == "pyramid"` (sebelumnya ter-reset ke `"flat"`), naikkan clamp `elev_amp` piramida hingga `1.60`, naikkan `candi_nusantara` `amp` menjadi `0.85`, dan batasi `SkyPalaceLifeController` khusus `istana_langit`/`sky_tower`.
- [x] **17.7 Cinematic Capture & Perayaan Kemenangan 3D (`modes/ludo/LudoVfx.gd`, `modes/ludo/LudoMode.gd`):** Tambah kamera zoom-in + micro-shake + slow-mo 0.16s + pilar cahaya impact & banner `KO!` saat makan pion lawan; serta sekuens perayaan kemenangan 2.1s (kamera orbit 360° di puncak panggung, roket kembang api 3D, hujan confetti 3D, banner juara, & orbit latar belakang saat modal hasil tampil).

---

## Phase 18: Global Pawn Action & Dance Emotes (`.glb` Hybrid System) (Fase 1 Done)
- [x] **18.1 Hybrid `.glb` Animator (`modes/ludo/LudoBoardBuilder.gd`):** Upgrade `PawnIdlePivot` agar otomatis mendeteksi & memutar clip `AnimationPlayer` yang cocok di `.glb` (termasuk loader global `res://assets/anims/*.glb` & `user://dlc/anims/*.glb`) lalu kembali ke `Idle`, dengan fallback koreografi prosedural 3D (`disco`, `backflip`, `breakdance`, `wave`, `cheer`, `taunt`, `spin`, `victory`) serta gerak prosedural `Head`/`ArmL`/`ArmR`/`LegL`/`LegR` untuk `buddy.glb`.
- [x] **18.2 Katalog Global Action Emote (`modes/ludo/LudoEmoteCatalog.gd`):** Tambah 8 aksi/tarian bawaan gratis (`category: "action"`) lengkap dengan ikon, judul, warna aksen, dan animasi pion.
- [x] **18.3 VFX Panggung & Aksi 3D (`modes/ludo/LudoVfx.gd`):** Tambah `spawn_action_vfx` (cincin disko, kilau bintang, not musik/efek melayang di atas pion saat menari/salto).
- [x] **18.4 Panel Emote 3 Tab & Sinkron Mabar (`modes/ludo/LudoMode.gd`):** Upgrade panel emote menjadi 3 tab (`Emoticon` · `Tarian` · `Gift`), flashmob seluruh pion tim saat memicu tarian, + broadcast sinkron ke Mabar.
- [ ] **18.5 Fase 2 (Berikutnya):** DLC Global `.glb` Animation Pack via 3D Ludo Studio + slot *Equipped Victory Dance* di Shop/Profile.
- [x] **18.6 Tab Musik (BGM DLC) di In-Game Shop (`scripts/WorkshopPage.gd`):** Tambah tab **`MUSIK`** menampilkan seluruh BGM bawaan & BGM DLC dari `Sfx.list_available_bgms()` / `DlcManager`, lengkap dengan thumbnail map otomatis untuk `bgm_<map_id>`, buka/beli VP, serta 1-klik **PAKAI** (otomatis mengunduh & memutar track BGM yang dipilih).
- [x] **18.7 Playlist Koleksi Lagu Pemain (`scripts/Sfx.gd`, `scripts/WorkshopPage.gd`):** Tambah mode **`Bawaan Map`** vs **`Playlist Saya`** (tersimpan di `settings.cfg`), auto-next saat lagu selesai jika playlist > 1 lagu, tombol **`+ PLAYLIST` / `✓ PLAYLIST`** di setiap kartu lagu yang terbuka, serta tombol **`NEXT LAGU ▶`** di bar Playlist Shop.
- [x] **18.8 In-Game Playlist Player + Prev/Next (`scripts/Sfx.gd`, `modes/ludo/LudoMode.gd`):** Tambah `play_prev_playlist_track()`, `play_playlist_track_by_id()`, `get_gameplay_playlist_items()`, dan signal `bgm_track_changed` di `Sfx.gd`; upgrade panel Audio di HUD gameplay (`LudoMode.gd`) dengan judul lagu aktif, toggle mode `PLAYLIST`/`MAP BGM`, tombol **`⏮ PREV`** & **`NEXT ⏭`**, serta daftar lagu yang bisa langsung diklik saat bermain.

---

## Phase 19: Firebase Analytics & Firebase Cloud Messaging (FCM) Native Android (Done)
- [x] **19.1 Plugin Android Firebase Analytics + FCM (`android_plugin_firebase/`):** Tambah `com.google.firebase:firebase-messaging:24.1.0` di `build.gradle` & `LudoFirebaseAnalytics.gdap`, `POST_NOTIFICATIONS` + default notification channel `ludo3d_general` + `LudoFirebaseMessagingService` di `AndroidManifest.xml`, serta method/signal FCM (`getFcmToken`, `subscribeToTopic`, `unsubscribeFromTopic`, `hasNotificationPermission`, `requestNotificationPermission`, `getInitialPushData`) di `LudoFirebaseAnalytics.java`.
- [x] **19.2 Wrapper GDScript & Auto-Subscribe (`scripts/AnalyticsManager.gd`, `scripts/LudoMainLobby.gd`):** Hubungkan signal FCM native (`fcm_token_received`, `fcm_message_received`, `fcm_topic_result`, `notification_permission_result`), auto-subscribe topik broadcast `all_players`, dan panggil `ensure_notification_permission_once()` saat memasuki lobi utama (Android 13+).
- [x] **19.3 Comfort Gameplay Camera & Clean Capture VFX (`modes/ludo/LudoVfx.gd`, `modes/ludo/LudoMode.gd`):** Hapus pilar cahaya vertikal tinggi ke atas di `spawn_capture_impact()` (sisakan shockwave + burst bersih di permukaan petak), matikan kamera zoom-in/miring/slow-mo mendadak serta hapus popup banner card `KO! · PION TERMAKAN!` saat capture agar layar tetap bersih & nyaman di semua map, serta normalkan jarak kamera orbit victory ke `18.5`.

---

## Phase 20: Mode Mabar Offline 1 HP / Local Pass & Play PvP 1–4 Pemain (Done)
- [x] **20.1 Clean 4-Tile Color Picker (`modes/ludo/LudoLobby.gd`):** Pilihan mode **`OFFLINE · MABAR 1 HP (PvP)`** menampilkan 4 kotak warna simpel (**Biru, Merah, Kuning, Hijau**) tanpa input nama dan tanpa tombol berlebih; tap langsung kotak warna untuk siklus **`HUMAN` → `AI` → `OFF`**, default 2P diagonal siap main, dengan validasi minimal 2 warna aktif & minimal 1 `HUMAN`.
- [x] **20.2 Gameplay Pass & Play + Smart Auto Camera ON/OFF (`modes/ludo/LudoMode.gd`):** Dukung `opts["local_pvp"]` 2P/3P/4P campuran Human & AI; tombol **`AUTO CAM: ON / OFF`** di kanan atas (tersimpan otomatis di `user://ludo_cam_prefs.cfg`): saat **OFF** kamera berjalan 100% normal (bebas geser/zoom manual + tombol kamera toggle 3D/Atas), saat **ON** Smart Adaptive Camera aktif (Solo vs AI stabil di sudut Human, Mabar 1 HP ≥2 Human rotasi lembut/cooling `TRANS_SINE` antar Human dengan countdown mulai setelah kamera on posisi, serta auto-elevate halus `48°` → `56°` → `62°` saat papan ramai / pilih pion). Victory Modal khusus Pass & Play tidak mengubah PTS rank kompetitif online saat ≥2 pemain manusia.

---

## Phase 21: Ide Lanjutan — Efek Papan, Momen Gameplay, Pion & UI Hasil (Backlog)
Urutan rekomendasi pengerjaan: **21.5 → 21.1 → 21.10** (kill per map paling terasa & nyambung dengan rank kill/mati; efek global papan murah dan langsung terlihat di semua map; layar hasil menyatukan gaya dengan profil). Sisanya menyusul.

### Papan dan map
- [ ] **21.1 Efek global papan:** bintang safe tile berdenyut, kilau emas menyapu trim papan, bayangan awan bergerak di atas papan. (Sisa dari daftar ide sebelumnya; berlaku untuk semua map lewat `LudoBoardBuilder.gd`.)
- [ ] **21.2 Cuaca dinamis per map:** hujan sakura, salju turun di Kutub Kristal, abu vulkanik di Bromo, kunang-kunang di Hutan Jamur. Bisa dipilih acak tiap ronde (opsi `weather` di JSON map).
- [ ] **21.3 Siang-malam bertahap:** pencahayaan dan langit berubah pelan selama pertandingan; lentera/lampu menyala saat malam.
- [ ] **21.4 Jejak langkah pion:** debu di gurun, percikan di Bromo, riak di Pasar Apung, jejak salju di Kutub.

### Momen gameplay
- [ ] **21.5 Animasi makan pion (kill) per map (prioritas 1):** pion yang kena pecah menjadi efek bertema map — serpihan es, kelopak sakura, gelembung, dll. (`LudoVfx.spawn_capture_impact()`); nyambung dengan sistem rank yang menghitung kill. Jaga prinsip Phase 19.3 (tanpa pilar cahaya vertikal tinggi, kamera tetap nyaman).
- [ ] **21.6 Efek pion masuk zona aman:** ikon zona aman menyala sesaat dan berputar saat pion mendarat.
- [ ] **21.7 Perayaan finish:** konfeti + efek bertema map di objek pusat saat pion sampai home.

### Pion dan UI
- [ ] **21.8 Idle pion:** pion bernapas / mengayun pelan saat menunggu giliran (tidak mengganggu animasi lompat & emote Phase 18).
- [x] **21.9 Podium hasil akhir:** juara 1–4 berdiri di podium 3D bersama pion masing-masing, tampil di layar hasil.
- [ ] **21.10 Layar hasil emboss biru-emas:** meniru gaya halaman profil sekaligus menampilkan perubahan rank (+kill, −mati) yang sudah dihitung (lihat `RANK_RULES.md`).

### Catatan terbuka
- [x] **21.11 Pion DLC Naga Mungil bisa dimainkan** (dilaporkan sudah beres 2026-12-08): paket `naga_mungil` v1 (free, `ludo3d`) terunduh dan terpakai di pertandingan.
- [x] **21.12 Fix bug pion di Profil kembali ke default (`scripts/ProfilePage.gd`, `scripts/Main.gd`)** (2026-12-09): `_sel_pawn` (beserta `_sel_dice` & `_sel_flag`) sekarang selalu disinkronkan dari `PlayerProfile.pawn_id()` pada `_ready()` dan `refresh()`, `_refresh_pawn_preview(true)` dipanggil paksa saat `refresh()`, serta `Main._show_profile_page()` meneruskan warna tim terakhir `_lobby_state["pc"]`.
- [x] **21.13 Popup Promo / Event di Main Lobby (`scripts/PromoPopup.gd`, `scripts/LudoMainLobby.gd`, `scripts/Main.gd`)** (2026-12-09): Popup promo live dari paket `config_promo` dengan gambar hero PNG transparan menyembul keluar kartu + efek sinar/kilau berputar, countdown timer, multi-promo carousel, kontrol frekuensi (`once`/`daily`/`session`/`always`) & "Jangan tampilkan lagi hari ini", tombol `PROMO` di header lobby, serta routing CTA fleksibel (`shop`, `season`, `missions`, `rank`, `profile`, `pawns`, `daily`, `map`/`game`, `url`).

---

## Phase 22: Next Release `1.0.25` — Catatan Google Play Console (Layar Besar & Play Integrity) (Planned)
Target: `version/name="1.0.25"`, `version/code=25` (`targetSdk=36`), menghilangkan seluruh peringatan *"Untuk rilis Anda berikutnya"* di Google Play Console.

### A. Hapus Batasan Orientasi & Perubahan Ukuran (Perangkat Layar Besar / Android 16)
- [x] **22.1 Konfigurasi Orientasi Godot (`project.godot`):** Ubah `display/window/handheld/orientation` ke `4` (`sensor_landscape` — bebas putar landscape kiri/kanan, tidak pernah masuk portrait) dan pastikan `window/stretch/mode="canvas_items"` + `window/stretch/aspect="expand"` aktif.
- [x] **22.2 Patch `AndroidManifest.xml` di CI (`tools/patch_android_large_screen.py`, `.github/workflows/release-production.yml` & `build-apk.yml`):**
  - [x] Set `android:appCategory="game"` (standar resmi pengecualian game Android 16) dan `android:resizeableActivity="true"` pada template `android/build/AndroidManifest.xml`.
  - [x] Set `android:screenOrientation="sensorLandscape"` dan pastikan tidak ada `minAspectRatio`/`maxAspectRatio` yang mengunci layar besar.
  - [x] Pastikan `android:configChanges` menyertakan `orientation|screenSize|smallestScreenSize|screenLayout|density` agar perubahan ukuran/rotasi tidak me-restart game.
  - [x] Tambah langkah verifikasi manifest (`--verify android/build`) di CI untuk memastikan hasil build AAB/APK bebas batasan orientasi & resizability.
- [x] **22.3 Audit & Responsivitas UI + Kamera 3D (`LudoMode.gd`, `LudoMainLobby.gd`, `LudoLobby.gd`):**
  - [x] Audit layout UI: `window/stretch/mode="canvas_items"` + `aspect="expand"` dengan `PRESET_FULL_RECT` menjamin lebar virtual minimal `1280px` pada `4:3`, `1:1`, split-screen, hingga `9:16` portrait tanpa terpotong.
  - [x] Tambah `_on_viewport_resized()` & `_update_camera_aspect_for_viewport()` di `modes/ludo/LudoMode.gd` agar jarak & FOV kamera 3D otomatis beradaptasi saat rasio aspek menyempit (tablet `4:3`, foldable `1:1`, split-screen, portrait `9:16`) tanpa fish-eye dan papan Ludo 3D selalu terlihat penuh.
- [x] **22.3b Polish Profil & Diagnostik Login Google (`scripts/ProfilePage.gd`, `android_plugin/.../CupTipGoogleSignIn.java`):**
  - [x] Matikan `follow_focus` pada `left_scroll`, tambah margin atas/bawah/kanan `6px`, dan reset `scroll_vertical = 0` saat `refresh()` agar avatar lingkaran kiri atas di halaman Profil tidak kepotong.
  - [x] Simpan pesan error step-1 (`GetSignInWithGoogleOption`) saat fallback ke `GetGoogleIdOption` di `CupTipGoogleSignIn.java` agar kode error asli Google (mis. `[28444]`/`[16]`) tetap terlihat jika kedua tahap gagal.

### B. Play Integrity API (Verdict Opsional)
- [x] **22.4 Aktivasi di Google Play Console:** Semua 6 verdict opsional Play Integrity API (*Integritas perangkat dasar/kuat*, *Aktivitas perangkat terbaru*, *Atribut perangkat*, *Status Play Protect*, *Risiko akses aplikasi*) telah diaktifkan.
- [ ] **22.5 (Opsional) Integrasi Verifikasi Backend:** Evaluasi kebutuhan pengecekan token Play Integrity pada endpoint sensitif (`thecuptip.nufat.id` ranked/Mabar).

### C. Build & Rilis Produksi (`1.0.26` → `1.0.27`)
- [x] **22.6 Bump Versi & Build AAB:** `1.0.26` (`sensorLandscape` + `appCategory="game"` + Smart AI + Aturan Klasik) telah ACC di Play Store; lanjut rilis `1.0.27` membawa Risk-Aware AI (`ea05a54`).
- [x] **22.7 Submit ke Google Play Console & Verifikasi:** Seluruh catatan Play Console (*Layar Besar* & *Play Integrity API*) terselesaikan.

---

## Phase 23: Smart Tactical AI — Dendam, Menunggu & Menjebak Endgame (`modes/ludo/LudoMode.gd`) (Done)
- [x] **23.1 Persona Bot Unik (`_ai_persona`):** 1 bot `hard` acak berperan sebagai `master` (zero noise, strategi penuh), sedangkan bot `normal` lainnya mendapat kepribadian acak unik (`avenger`, `trapper`, `sprinter`) di setiap pertandingan.
- [x] **23.2 Memori Dendam (`_ai_grudge`, `_ai_on_capture`):** Mencatat tingkat dendam per pelaku saat pion AI dimakan (berbobot progres langkah korban), memberi bonus besar saat membuntuti/memakan balik pelaku dendam, serta memicu emote reaksi saat dendam terbalas.
- [x] **23.3 Strategi Menunggu & Menjebak Endgame (`_ai_find_matchpoint_targets`):** Mendeteksi lawan yang sisa 1 pion di jalur keliling (`0..50`), memprioritaskan makan/mencegat di `1..6` petak di belakangnya (terutama petak Bintang aman), dan menahan pion penyergap agar tidak kebablasan bila masih ada pion lain untuk dijalankan.
- [x] **23.4 Kesadaran Blokade & Mode Khusus:** Mendukung taktik blokade 2 pion (`_blockade`), penghindaran zona merah `Meteor Arena`, perebutan `Power-Up`, serta pengejaran/pengawalan `Mahkota Emas`.
- [x] **23.5 Aturan Klasik Global — Hapus `6x0` & `Kill +0` + Double/Triple Kill (`LudoMode.gd`, `LudoMainLobby.gd`, `modes/ludo/boards/*.json`):**
  - [x] Ubah semua 7 map JSON yang sebelumnya `bonus_on_capture: false` (`kutub_kristal`, `raja_ampat`, `rumah_adat`, `sawah_aurora`, `sawah_padi`) dan `bonus_on_six: false` (`istana_langit`, `sky_island` → `bonus_on_six: true`, `max_six_chain: 2`).
  - [x] Paksa `_bonus_on_capture = true` dan `_bonus_on_six = true` (minimal 1x lempar bonus) di `LudoMode.gd` & badge UI `LudoMainLobby.gd` termasuk untuk papan DLC lama, serta tambah callout & shockwave **Double Kill / Triple Kill** (`_turn_kill_streak`)!
- [x] **23.6 Risk-Aware Tactical AI Balancing (`modes/ludo/LudoMode.gd`):**
  - [x] **Reinforcement First (Dadu 6):** Saat hanya punya 0–1 pion di papan, keluarkan cadangan dari markas dapat prioritas sangat tinggi (`+220` / `+145`) agar AI tidak kehabisan pion saat pion tunggal ke-kill.
  - [x] **Rescue Before Revenge:** Hitung `exposed_allies` & `threatened_allies`; AI prioritaskan selamatkan pion tercecer ke petak Bintang/jalur pulang (`+95` / `+55`) dan memberi penalti berat bila meninggalkan petak Bintang aman ke zona bebas/berbahaya saat masih ada pion lain yang tercecer.
  - [x] **Calculated Grudge:** Batasi dendam maksimal `3.0` dan bobot membuntuti hanya aktif saat petak tujuan aman (`dst_threats == 0`), ditambah faktor risiko ekstra saat `active_on_board <= 1` atau pion sudah melangkah jauh (`st >= 30`).
- [x] **23.7 Redesign Panel Kiri Profil (`scripts/ProfilePage.gd`):**
  - [x] Redesain kartu identitas atas (panel neon terbingkai rapi, avatar `86×86`, nama + subtitle + UID + tombol SALIN + 4 badge pill) agar langsung terlihat utuh tanpa terpotong di atas.
  - [x] Proporsikan `HeroShowcase` (`205×174`), `TeamColorTile` (`38px`), tombol `GANTI NAMA` (`36px`), `GELAR` (`30px`), kartu **Akun Google** horizontal ringkas (`42–44px`), dan `SELESAI & KEMBALI` (`44px`) agar seluruh panel kiri muat 100% di layar landscape HP tanpa perlu scroll, ditambah deferred `_reset_left_scroll()`.
- [x] **23.8 Optimasi Performa & Responsivitas Lobi (`scripts/LudoMainLobby.gd`, `scripts/ProfilePage.gd`):**
  - [x] Hapus `_process()` redraw 60 FPS sia-sia di `MapPosterArt` (hemat ~1.000 redraw/detik) dan hentikan redraw idle di `CyberArrowBtn`.
  - [x] Throttle `DynamicBgAtmosphere` (16 partikel, ~20 FPS) & background Ken Burns (~24 FPS, skip layer kedua saat transparan), tambah `_bg_tex_cache`, ringankan shadow kartu (`5–8px`), dan turunkan `scroll_deadzone` (`12` → `6`).
  - [x] Matikan `MSAA_2X` → `MSAA_DISABLED` pada `HeroShowcase` 3D `SubViewport` di `ProfilePage.gd` dan otomatis set `UPDATE_DISABLED` saat halaman Profil tersembunyi.
- [x] **23.9 Layar Loading Instan Masuk Arena 3D (`scripts/Main.gd`):**
  - [x] Tampilkan overlay loading arena (`z_index=120`, artwork map + nama papan + progress bar) langsung di frame-0 saat tombol **MULAI MAIN** ditekan (blokir double-tap via `_is_launching`), tunggu 2 frame agar tergambar dulu sebelum membangun `LudoMode`, lalu putar BGM gameplay tepat setelah arena siap dan fade-out mulus (`0.22s`).
- [x] **23.10 Scroll & Responsivitas Pilih Avatar & Pion 3D (`scripts/ProfilePage.gd`):**
  - [x] Ganti `CLIP_CHILDREN_AND_DRAW` → `clip_contents = true` pada 90+ `PawnCardTile` & `AvatarCardTile` (hilangkan 90 render pass clip GPU saat scroll).
  - [x] Bungkus `_avatar_grid` dengan `ScrollContainer` (`scroll_deadzone = 6`) dan tambah direct finger-drag scroll forwarding (`_find_scroll_parent` + `_gui_input`) pada `AvatarCardTile` & `PawnCardTile` agar geser jari langsung di atas kartu 100% mulus tanpa nyangkut & tanpa salah tap.
  - [x] Lazy-build `_pawn_grid` (`_pawn_grid_dirty`) hanya saat tab `PION 3D` dibuka sehingga buka halaman Profil jauh lebih instan.
- [x] **23.11 Smooth Loading Bar 0% → 100% Sub-Lobby ke Gameplay (`scripts/Main.gd`, `modes/ludo/LudoMode.gd`):**
  - [x] Ganti track loading bar dari `PanelContainer` + `custom_minimum_size = 120px` (yang membuat bar mulai dari tengah/33%) menjadi `Panel` track (`380×14`) dengan `bar_fill.size = Vector2(0, 8)` mulai tepat di **0%**, ditambah label persentase (`0%`–`100%`), gradasi warna cyan → emas, serta fade-in overlay `0.14s`.
  - [x] Tambah `start_mode_async()` + signal `load_progress(ratio, status_text)` di `LudoMode.gd` untuk memecah setup arena 3D (`build_scene`, kamera & dadu, pion 3D, HUD) dengan jeda frame + tween interpolasi `TRANS_CUBIC` halus dari `0% → 14% → 28% → 60% → 76% → 90% → 100%` sebelum fade-out `0.26s`.
- [x] **23.12 Selebrasi Kemenangan Langsung Saat Pemain Menang (`modes/ludo/LudoMode.gd`):**
  - [x] Hapus modal polos `NONTON / MAIN LAGI / LOBI` (`_show_human_finished_modal`) saat pemain finis lebih dulu sebelum semua AI selesai.
  - [x] Di mode Solo / Local PvP (saat tidak ada manusia lain yang tersisa), langsung panggil `_finish_game()` begitu pemain finis agar langsung masuk **Victory Cinematic penuh** (kamera orbit 360°, fanfare `victory`, kembang api 3 gelombang, hujan confetti, pion menari, banner `JUARA LUDO 3D!`, dan Podium 3D Kemenangan + reward RP/XP/VP).
  - [x] Di mode Online Mabar / Local PvP yang masih ada pemain manusia lain, jalankan `_play_early_finish_celebration()` (fanfare `victory`, kembang api 3D, confetti, pion menari, banner sinematik `🏆 JUARA #1!`) lalu lanjutkan giliran otomatis sampai podium akhir.
