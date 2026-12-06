# PLAN_SKY_SPIRAL.md — Mode Baru "Sky Spiral" (Papan Ludo 3D Bertingkat)

> **Prinsip Arsitektur Modular:**
> Seluruh logika jalur, builder 3D, scene gameplay, dan aset map Sky Spiral dipisah penuh ke folder `modes/sky_spiral/` agar **tidak mengganggu Ludo Classic (`modes/ludo/`)**. Pion 3D tetap berbagi `PawnCatalog` (90 pion Core PBR normal tanpa emission) & `AvatarCatalog` (91 avatar Core).

## Struktur Folder Modular
```text
modes/sky_spiral/
├── maps/
│   └── sky_spiral_temple.json     # Aset konfigurasi map (palet, tinggi lantai, trampolin, perosotan, pulau langit)
├── SkySpiralTrack.gd              # Logika murni jalur 3 lantai, koordinat 3D, aturan trampolin/perosotan/capture
├── SkySpiralBoardBuilder.gd       # Builder papan 3D bertingkat + tangga + trampolin + perosotan + puncak mahkota
└── SkySpiralMode.gd               # Controller scene 3D (kamera orbital 3 lantai, dadu, animasi lompat/meluncur, AI, HUD)
```

---

## Roadmap & TODO Bertahap

### Fase 1 — Fondasi Modular, Mapping Jalur & Aset Map (Logic + Data Terpisah)
- [x] Pisahkan folder `modes/sky_spiral/` & `modes/sky_spiral/maps/` dari jalur utama `modes/ludo/`.
- [x] Buat aset map pertama `modes/sky_spiral/maps/sky_spiral_temple.json` (3 lantai: `Y=0.0`, `Y=1.8`, `Y=3.6`, Puncak Mahkota `Y=5.1`, trampolin, perosotan, petak aman bintang, palet pulau langit).
- [x] Buat `modes/sky_spiral/SkySpiralTrack.gd`:
  - Ring 1 (Lantai Dasar): 24 petak keliling (`7×7`, 4 gerbang start Biru/Merah/Kuning/Hijau).
  - Ring 2 (Balkon Tengah): 16 petak (`5×5`, `Y=1.8`).
  - Ring 3 (Puncak Suci): 8 petak (`3×3`, `Y=3.6`).
  - Finish Summit: Puncak Mahkota (`progress = 48`, `Y=5.1`).
  - Aturan **Trampolin/Lift** (loncat naik ke lantai atas), **Perosotan** (meluncur turun ke lantai 1), **Petak Bintang Aman**, dan **Capture bertingkat** (dimakan di Lantai 2/3 jatuh ke Lantai 1 atau markas).
- [x] Tambahkan `modes/sky_spiral/maps/*.json` ke `export_presets.cfg`.

### Fase 2 — Builder Papan 3D Bertingkat (`SkySpiralBoardBuilder.gd`)
- [x] Bangun 3 lantai kuil langit bertingkat (plaza dasar, pilar marmer, balkon pagar emas, podium puncak mahkota berputar).
- [x] Bangun 4 markas kastil warna tim di sudut Lantai 1 + petak tangga penghubung antar-lantai.
- [x] Bangun visual **Trampolin hijau glossy** & **Perosotan pelangi melengkung** sesuai data `SkySpiralTrack.gd` (material PBR normal estetik tanpa glow berlebih).
- [x] Bangun pulau-pulau langit dekoratif & pencahayaan Sky IBL cerah.

### Fase 3 — Controller Gameplay & Animasi 3D (`SkySpiralMode.gd`)
- [ ] Integrasikan 90 pion Core (`PawnCatalog.instantiate_pawn`) agar langsung tampil di 4 markas Lantai 1.
- [ ] Kamera 3D dinamis yang otomatis meninggi mengikuti pion di Lantai 1/2/3 + drag orbit bebas.
- [ ] Sistem giliran, lempar dadu 3D/HUD, pilihan pion, dan AI bot pintar (memprioritaskan trampolin & menghindari perosotan).
- [ ] Animasi khusus: **lompatan busur tinggi** saat kena Trampolin & **meluncur cepat** saat kena Perosotan + efek suara `Sfx`.

### Fase 4 — Integrasi Menu & Seleksi Mode (`Main.gd` & `LudoMainLobby.gd`)
- [ ] Tambahkan kartu/tab mode **"SKY SPIRAL (3 LANTAI)"** di `LudoMainLobby.gd` / `LudoLobby.gd` dengan poster konsep Sky Spiral.
- [ ] Hubungkan rute `mode_id == "sky_spiral"` di `scripts/Main.gd` menuju `SkySpiralMode.gd` tanpa menyentuh alur Ludo Classic.

### Fase 5 — Ekspansi Map & Mabar Online
- [ ] Tambah variasi aset map Sky Spiral JSON lain (mis. `sky_spiral_monas.json`, `sky_spiral_candi.json`) cukup lewat file JSON tanpa ubah kode logic.
- [ ] Sinkronisasi state Sky Spiral untuk mode Mabar Online (WebSocket room + replay/reconnect).
