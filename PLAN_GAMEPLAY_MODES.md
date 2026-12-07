# PLAN — Mode Gameplay Anti-Mainstream 3D Ludo (Item 1–5)

Dokumen desain untuk 5 mode gameplay unik 3D Ludo yang dapat dimainkan **di semua map (opsional dari Sub-Menu `LudoLobby.gd`)** maupun **diaktifkan khusus sebagai mode bawaan map tertentu** lewat JSON papan (`rules.gameplay_mode`) atau live config server.

---

## 1. Arsitektur Fleksibilitas Map (`All Maps` vs `Map Khusus`)

Setiap mode gameplay memakai kontrak konfigurasi seragam di `LudoMode.gd` & JSON papan:

```json
"rules": {
  "gameplay_mode": "classic",
  "allowed_modes": ["classic", "quick", "powerup", "reverse", "meteor", "skill_card", "king_crown"],
  "mode_exclusive": false
}
```

- **Mode Bebas (`mode_exclusive: false`, default):** Pemain bebas memilih salah satu dari 5 mode gameplay anti-mainstream ini di **seluruh 21+ map** lewat pemilih Format/Mode di `LudoLobby.gd`.
- **Mode Khusus Map (`mode_exclusive: true` atau `gameplay_mode` preset):** Map tertentu dapat memiliki mode signature bawaan (mis. *Kawah Bromo Lava* langsung menyalakan **Meteor Arena**, atau *Kota Jamur* langsung menyalakan **Power-Up**), dan tetap dapat di-override dari server DLC (`meta_json`).
- **Sinkronisasi Mabar Online:** `gameplay_mode` & event acak (lokasi boks power-up, petak meteor, posisi mahkota, status reverse) ditentukan oleh **Host** dan dikirim via `LudoSync.gd` agar 100% sinkron antar-perangkat.

---

## 2. Daftar 5 Mode Gameplay Anti-Mainstream

### Item 1 — ⚡ Ludo Turbo: Kotak Power-Up & Swap (`powerup`)
- **Cakupan Map:** Semua map *(Signature rekomendasi: `hutan_jamur`, `candy_lollipop`, `neon_nexus`)*.
- **Mekanik:** Setiap 2–3 ronde muncul 4–6 **Kotak Misteri 3D berputar** di jalur luar (bukan petak aman):
  - **🛡️ Perisai Emas:** Pion kebal dimakan selama 2 giliran (cincin pelindung 3D di pion).
  - **🔄 Tukar Posisi (*Swap!*):** Tukar posisi pionmu dengan pion lawan paling depan.
  - **⚡ Dash +3:** Melesat 3 petak tambahan otomatis.
  - **💣 Ranjau Petak:** Pasang jebakan di petak belakang; lawan yang menginjak mundur 4 langkah.

### Item 2 — 🌀 Reverse Chaos: Arah Putaran Terbalik (`reverse`)
- **Cakupan Map:** Semua map *(Signature rekomendasi: `kastil_penyihir`, `sky_island`, `copper_lab`)*.
- **Mekanik:** 4 **Petak Portal Panah 3D** ditempatkan simetris di jalur luar. Saat pion berhenti di petak portal, **arah gerak seluruh papan berbalik** (searah jarum jam ↔ berlawanan arah jarum jam) disertai efek gelombang neon & notifikasi HUD.

### Item 3 — ☄️ Meteor Arena: Survival Ludo (`meteor`)
- **Cakupan Map:** Semua map *(Signature rekomendasi: `bromo_lava`, `gurun_malam`, `hutan_naga`)*.
- **Mekanik:** Setiap 4 ronde, 2 petak acak jalur luar menyala **zona peringatan merah** selama 1 giliran penuh. Pada giliran berikutnya, **Meteor / Petir 3D** jatuh menghantam petak tersebut — pion yang masih berdiri di luar zona aman langsung terpental kembali ke markas.

### Item 4 — 🃏 Ultimate Dadu: Skill Bar (`skill_card`)
- **Cakupan Map:** Semua map *(Signature rekomendasi: `royal_gold`, `istana_langit`, `taman_sakura`)*.
- **Mekanik:** Setiap makan pion (+50%) atau lempar angka 6 (+25%), bar **ULTI** pemain terisi. Saat 100%, pemain dapat mengaktifkan 1 dari 3 jurus sekali pakai:
  - **🎯 Dadu Kendali:** Pilih angka dadu `1–6` sendiri.
  - **🎲 Dadu Ganda:** Lempar 2 dadu sekaligus dan bagi langkah ke 2 pion berbeda.
  - **❄️ Bekukan Lawan:** Lewati 1 giliran pemain peringkat teratas.

### Item 5 — 👑 Rebut Mahkota: King of the Board (`king_crown`)
- **Cakupan Map:** Semua map *(Signature rekomendasi: `candi_nusantara`, `monas_jakarta`, `raja_ampat`, `pasar_apung`)*.
- **Mekanik:** Muncul **1 Mahkota Emas 3D** di petak acak jalur luar. Pion yang mengambilnya mengenakan mahkota emas di kepalanya dan mencetak **+2 Poin Mahkota** setiap giliran. Memakan pembawa mahkota langsung merebut mahkota. Pemenang ditentukan oleh siapa yang pertama mencapai **15 Poin Mahkota** atau masuk Finish sambil membawa Mahkota.

---

## 3. Urutan Implementasi Bertahap
1. **Fondasi Hook Mode (`LudoLobby.gd` + `LudoMode.gd` + `LudoSync.gd`)**: Pemilih mode + pembacaan `rules.gameplay_mode` / `allowed_modes` per map.
2. **Item 1 (`powerup`)** → paling instan heboh & visual 3D kuat.
3. **Item 3 (`meteor`)** → dramatis & sangat cocok di `bromo_lava` / semua map.
4. **Item 2 (`reverse`)** → variasi taktik arah terbalik.
5. **Item 4 (`skill_card`)** → bar ULTI & 3 kartu skill.
6. **Item 5 (`king_crown`)** → objektif alternatif perebutan mahkota 3D.
