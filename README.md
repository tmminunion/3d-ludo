# 3D Ludo

Game **3D Ludo** standalone berbasis **Godot 4.5** (`id.nufat.ludo3d`).

## Fitur Utama
- **Main Lobby bergaya kartu**: menampilkan seluruh 7 arena Ludo 3D (Sky Island, Candi Nusantara, Rumah Adat Nusantara, Candy Lollipop, Copper Lab, Royal Gold Palace, Neon Nexus).
- **Sub-Menu Pilih Pion & Persiapan**: pilih warna pion (dengan sinkronisasi warna real-time saat Mabar), jumlah pemain (2–4), dadu 3D (Classic, Copper Neon, Gold 24K, Cyber Carbon), bendera markas, serta mode Solo vs AI / Mabar online.
- **Gameplay 3D Lengkap**: papan bertingkat & jalur pulang menanjak, medali juara 1–3 untuk tim yang sudah finis, dan dukungan AdMob produksi.

## Skema Versi Otomatis (GitHub Actions)
- **Development (`push` ke `main` atau `play_track = none`)**: versi selalu tetap **`1.0.0` (`versionCode = 1`)**, release tag `dev-1.0.0` diperbarui di tempat tanpa menaikkan nomor versi.
- **Play Store (`workflow_dispatch` dengan `play_track` = `internal` / `alpha` / `beta` / `production`)**: otomatis membaca tag `play-v*` terakhir lalu menaikkan `versionCode` (+1) dan `versionName` (`1.0.0` → `1.0.1` → `1.0.2`, dst.), mengunggah AAB ke Google Play Store, dan menyimpan tag `play-v<ver>+<code>`.

## GitHub Secrets (Opsional untuk Rilis Play Store & AdMob)
- `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`
- `PLAY_STORE_SERVICE_ACCOUNT_JSON`
- `ADMOB_APP_ID`, `ADMOB_REWARDED_ID`, `ADMOB_INTERSTITIAL_ID`
