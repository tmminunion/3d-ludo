# Plan & To-Do: Backsound DLC Per Map (Gaya Chrono Cross)

Seluruh backsound map disimpan sebagai **DLC opsional (`kind: "bgm"`, `required: false`, MP3 96 kbps ~1.5–2.2 MB)** — **bukan core APK** — sehingga:
- Ukuran APK/AAB tetap ringan.
- Unduh otomatis *on-demand* di latar belakang saat pemain membuka map tersebut.
- **Bisa diatur live dari 3D Ludo Studio**: Studio cukup menyimpan `meta_json.bgm_id` pada paket `board_<id>` (atau `<id>`), dan `Sfx.set_ludo_map_bgm(board_id)` otomatis memprioritaskan track pilihan Studio (termasuk memilih 1 track untuk dipakai bersama di beberapa map, atau `"default"` untuk kembali ke lagu bawaan).

---

## Arsitektur & Integrasi Studio
- [x] **Client `3d-ludo`**: `Sfx.set_ludo_map_bgm(board_id)` membaca override `meta_json.bgm_id` dari Studio → fallback otomatis ke `bgm_<board_id>` → fallback aman ke `ludo_theme.mp3`.
- [x] **Studio `3d-ludo-studio`**: Tambahkan dropdown **Pilih Track BGM DLC (`bgm_id`)** pada panel Live Override Map (`DlcAdminPanel` / Map Editor) yang mengambil daftar live `kind == "bgm"` dari `/api/dlc`.

---

## Daftar To-Do Track BGM DLC (21 Map — Gaya Chrono Cross)

### Grup 1 — Tropis, Laut & Nusantara Alami
- [x] `bgm_raja_ampat` — **Raja Ampat Karst** (*The Jade Lagoon* — gitar nilon akustik, harpa Celtic, seruling bambu, marimba pulau) — **LIVE v1**
- [x] `bgm_samudra_karang` — **Laguna Karang Mutiara** *(LIVE v1)* (harpa berkilau, gitar akustik lembut, *celesta* bawah laut & seruling tenang)
- [x] `bgm_sawah_padi` — **Sawah Padi Nusantara** *(LIVE v1)* (gitar akustik pastoral, suling Sunda, petikan kecapi/harpa & perkusi bambu hangat)
- [x] `bgm_sawah_aurora` — **Sawah Aurora** *(LIVE v1)* (versi malam magis: harpa lembut, suling ber-reverb, *string pad* berkilau & lonceng angin)
- [x] `bgm_pasar_apung` — **Pasar Apung Lampion** *(LIVE v1)* (ritme sungai ceria ala *Termina*, gitar akustik, akordeon/mandolin ringan & perkusi kayu)

### Grup 2 — Budaya Nusantara & Ikonik
- [x] `bgm_candi_nusantara` — **Candi Nusantara** *(LIVE v1)* (gamelan lembut berpadu biola nostalgik, seruling bambu & gitar akustik khidmat)
- [x] `bgm_rumah_adat` — **Rumah Adat Nusantara** *(LIVE v1)* (gitar akustik hangat, sasando/harpa, biola folk Nusantara & perkusi ringan)
- [x] `bgm_monas_jakarta` — **Monas Jakarta** *(LIVE v1)* (petualangan senja kota: gitar akustik ritmis, biola ceria, flute & bass akustik ringan)

### Grup 3 — Fantasi, Sihir & Alam Mistis
- [x] `bgm_kastil_penyihir` — **Kastil Penyihir** *(LIVE v1)* (waltz sihir ala Chrono Cross: *celesta*, harpa, biola melankolis & flute misterius)
- [x] `bgm_hutan_naga` — **Hutan Naga Kayangan** *(LIVE v1)* (hutan epik penuh keajaiban: harpa cepat, seruling panpipe, biola petualang & gendang suku lembut)
- [x] `bgm_hutan_jamur` — **Kota Jamur Kunang** *(LIVE v1)* (pizzicato string jenaka, marimba kayu, lonceng peri & gitar akustik malam)
- [x] `bgm_taman_sakura` — **Taman Sakura Torii** *(LIVE v1)* (koto Jepang, seruling shakuhachi, gitar nilon akustik & denting lonceng sakura)
- [x] `bgm_istana_langit` — **Istana Langit** *(LIVE v1)* (orkestra surgawi ringan: harpa melayang, biola tinggi, flute & pad vokal tanpa lirik lembut)

### Grup 4 — Elemen Ekstrem (Es, Gurun, Lava)
- [x] `bgm_kutub_kristal` — **Gletser Aurora Kristal** *(LIVE v1)* (kristal *glockenspiel*, harpa dingin, piano akustik & biola jernih penuh nostalgia)
- [x] `bgm_gurun_malam` — **Gurun Malam** *(LIVE v1)* (oud/gitar akustik bergaya gurun bintang, seruling eksotis, tamborin halus & string hangat)
- [x] `bgm_bromo_lava` — **Kawah Bromo Lava** (ritme petualangan intens ala *Dragon God*: gitar flamenco cepat, biola dramatis & perkusi taiko ringan)

### Grup 5 — Dunia Permen, Kerajaan & Futuristik
- [x] `bgm_candy_lollipop` — **Candy Lollipop** (marimba ceria, ukulele/gitar akustik riang, akordeon manis & pizzicato)
- [x] `bgm_royal_gold` — **Royal Gold Palace** (harpsichord/harpa megah, biola klasik ceria, flute kerajaan & perkusi pawai lembut)
- [x] `bgm_copper_lab` — **Copper Lab Arena** (steampunk petualang: akordeon ritmis, gitar akustik cepat, jam mekanik & biola)
- [x] `bgm_sky_island` — **Cyber Sky Island** (perpaduan Chrono Cross + synth lembut: gitar akustik, arpeggio kristal & flute langit)
- [x] `bgm_neon_nexus` — **Neon Nexus** (futuristik nostalgik: gitar akustik + synth pad hangat, ritme elektronik halus & melodi biola neon)
---

## Gelombang 2 — Lagu Kedua Per Map (21 Map — Tema Ludo Ceria / Board-Game Party)

Setiap map kini mendukung **rotasi otomatis 2 lagu** (`bgm_<board_id>` tema Chrono Cross + `bgm_<board_id>_ludo` tema Ludo Ceria/Party yang bouncy, riang, penuh marimba, pizzicato, dan ritme board-game).

### Grup 1 — Tropis, Laut & Nusantara Alami (Ludo Party)
- [x] `bgm_raja_ampat_ludo` — **Raja Ampat Karst (Ludo Party)** (ukulele bouncy, marimba tropis, steel drum riang & perkusi kayu ceria)
- [x] `bgm_samudra_karang_ludo` — **Laguna Karang Mutiara (Ludo Party)** (kalimba ceria, steelpan riang, pizzicato gelembung & bass groovy ringan)
- [x] `bgm_sawah_padi_ludo` — **Sawah Padi Nusantara (Ludo Party)** (angklung ritmis, kendang ringan ceria, gitar akustik upbeat & suling jenaka)
- [x] `bgm_sawah_aurora_ludo` — **Sawah Aurora (Ludo Party)** (celesta bouncy, marimba malam ceria, pizzicato berkilau & groove board-game santai)
- [x] `bgm_pasar_apung_ludo` — **Pasar Apung Lampion (Ludo Party)** (akordeon ceria, banjo/mandolin cepat, marimba pasar & tepuk ritmis)

### Grup 2 — Budaya Nusantara & Ikonik (Ludo Party)
- [x] `bgm_candi_nusantara_ludo` — **Candi Nusantara (Ludo Party)** (saron gamelan upbeat, marimba kayu, kendang ceria & pizzicato petualang)
- [x] `bgm_rumah_adat_ludo` — **Rumah Adat Nusantara (Ludo Party)** (sasando ritmis, ukulele ceria, biola folk jenaka & perkusi bambu)
- [x] `bgm_monas_jakarta_ludo` — **Monas Jakarta (Ludo Party)** (brass ceria ala karnaval kota, xylophone, bass berjalan jazzy & drum ringan)

### Grup 3 — Fantasi, Sihir & Alam Mistis (Ludo Party)
- [x] `bgm_kastil_penyihir_ludo` — **Kastil Penyihir (Ludo Party)** (pizzicato nakal ala papan sihir, harpsichord ceria, glockenspiel & perkusi ringan)
- [x] `bgm_hutan_naga_ludo` — **Hutan Naga Kayangan (Ludo Party)** (marimba petualang cepat, flute ceria, bongo/tom ringan & brass heroik jenaka)
- [x] `bgm_hutan_jamur_ludo` — **Kota Jamur Kunang (Ludo Party)** (xylophone lucu, bassoon/pizzicato memantul, lonceng peri & woodblock ritmis)
- [x] `bgm_taman_sakura_ludo` — **Taman Sakura Torii (Ludo Party)** (shamisen/koto ceria upbeat, marimba sakura, taiko ringan & flute festival)
- [x] `bgm_istana_langit_ludo` — **Istana Langit (Ludo Party)** (harpa bouncy, glockenspiel ceria, flute melompat & snare pawai ringan)

### Grup 4 — Elemen Ekstrem (Ludo Party)
- [x] `bgm_kutub_kristal_ludo` — **Gletser Aurora Kristal (Ludo Party)** (sleigh bells ceria, xylophone es, pizzicato lincah & piano ragtime ringan)
- [x] `bgm_gurun_malam_ludo` — **Gurun Malam (Ludo Party)** (oud ceria cepat, darbuka groovy, marimba oasis & flute jenaka)
- [x] `bgm_bromo_lava_ludo` — **Kawah Bromo Lava (Ludo Party)** (gitar flamenco upbeat, marimba ritmis, perkusi konga/bongo enerjik & brass ceria)

### Grup 5 — Dunia Permen, Kerajaan & Futuristik (Ludo Party)
- [x] `bgm_candy_lollipop_ludo` — **Candy Lollipop (Ludo Party)** (toy piano, xylophone super ceria, tuba bouncy & klakson kartun lembut)
- [x] `bgm_royal_gold_ludo` — **Royal Gold Palace (Ludo Party)** (trompet fanfare jenaka, harpsichord bouncy, snare pawai ceria & pizzicato)
- [x] `bgm_copper_lab_ludo` — **Copper Lab Arena (Ludo Party)** (akordeon swing cepat, efek jam mekanik lucu, xylophone tembaga & bass memantul)
- [x] `bgm_sky_island_ludo` — **Cyber Sky Island (Ludo Party)** (chiptune-marimba ceria, synth pluck bouncy, bass funk ringan & beat party)
- [ ] `bgm_neon_nexus_ludo` — **Neon Nexus (Ludo Party)** (electro-swing ringan, synth marimba neon, bass groovy ceria & beat arcade)
