# Plan Fitur Baru 3D Ludo

Dikerjakan satu per satu. Tiap fitur: kode, cek parse, build, tes di HP.

| # | Fitur | Cakupan | Bergantung pada |
|---|---|---|---|
| 0 | Tes APK terbaru | popup emote, Gift, submenu, map sawah | HP |
| 1 | Achievement & leaderboard Play Games | plugin SDK, pencatatan menang/tangkap, tombol | ID dari Play Console |
| 2 | Sawah hidup | burung pipit, orang-orangan sawah, kincir bambu, jangkrik/air | aset suara |
| 3 | Gift khas desa | lumpur, bebek, tumpeng | PNG ikon |
| 4 | Event Panen Raya | misi main di sawah, hadiah dadu bambu/pion petani | server event, DLC |
| 5 | Cuaca & waktu | kabut, siang, hujan, malam; sinkron online | - |
| 6 | Seri map Nusantara | Pantai Bali, Pasar Apung, Bromo, Raja Ampat | art |
| 7 | Tombol "Balas!" | muncul saat kena gift, langsung ke pengirim | - |

## TODO
- [ ] 0. Tes APK di HP
- [ ] 1. Achievement & leaderboard
  - [x] Plugin: unlock, setSteps, submitScore, tampilan achievement & leaderboard
  - [x] PlayGamesClient: total lokal + kirim setelah pertandingan
  - [x] Tombol di halaman Rank
  - [ ] Buat achievement & leaderboard di Play Console, isi ID di `scripts/PlayGamesClient.gd`
  - [ ] Tes dari instalasi Play Store
- [x] 2. Sawah hidup
- [ ] 3. Gift khas desa
- [ ] 4. Event Panen Raya
- [ ] 5. Cuaca & waktu
- [ ] 6. Seri map Nusantara
- [x] 7. Tombol "Balas!"

## Achievement yang perlu dibuat di Console
| Kunci | Nama | Tipe | Target |
|---|---|---|---|
| first_win | Menang Pertama | biasa | - |
| hunter | Pemburu Pion | inkremental | 50 langkah |
| veteran | Pemain Setia | inkremental | 25 langkah |
| champion | Juara Ludo | inkremental | 10 langkah |

Leaderboard: `total_wins` (Total Kemenangan, angka, makin besar makin baik).
