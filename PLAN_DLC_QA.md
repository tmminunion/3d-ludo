# PLAN — Sistem QA DLC (`draft` → `review` → `published`) + Mode QA & APK Staging (`3D Ludo QA`)

## 1. Tujuan
Menjamin setiap DLC baru (**Map, Dadu, Bendera, Emote/GIF, BGM, Pion**) dapat diuji dulu secara nyata di perangkat Android **sebelum tampil ke pemain publik Play Store**, tanpa perlu meng-clone repo `3d-ludo`.

---

## 2. Alur Status QA DLC (`qa_status`)
Setiap item di tabel `dlc_packages` memiliki kolom baru `qa_status TEXT NOT NULL DEFAULT 'published'`:

| Status | Arti | Tampil di Studio? | Tampil di `3D Ludo QA` / Mode QA? | Tampil di Pemain Publik (Play Store)? |
| :--- | :--- | :---: | :---: | :---: |
| **`draft`** | Baru dibuat / masih diedit di Studio | Ya | Tidak | Tidak |
| **`review`** | Siap QA / uji coba di HP Aa | Ya | **Ya** (dengan label `QA`) | **Tidak** |
| **`published`** | Lolos QA & Live untuk semua pemain | Ya | Ya | **Ya** |
| **`archived`** | Ditarik / nonaktif sementara | Ya | Tidak | Tidak |

> **Migrasi Aman (Zero Downtime)**: Semua paket DLC lama yang saat ini `active = 1` otomatis mendapat `qa_status = 'published'`, sedangkan `active = 0` mendapat `qa_status = 'draft'`. Pemain Play Store (`v1.0.20`) yang belum update tetap aman karena endpoint default `GET /api/dlc?game=ludo3d` hanya mengembalikan `qa_status = 'published' AND active = 1`.

---

## 3. Arsitektur 4 Lapisan (Fase Q1 – Q4)

### Fase Q1 — Backend Server (`~/crate-buddies/server/ranking-vercel/api/dlc.js`)
1. **Migrasi Turso otomatis**:
   - `ALTER TABLE dlc_packages ADD COLUMN qa_status TEXT NOT NULL DEFAULT 'published'`
   - `ALTER TABLE dlc_packages ADD COLUMN qa_notes TEXT DEFAULT ''`
   - `ALTER TABLE dlc_packages ADD COLUMN qa_updated_at TEXT DEFAULT ''`
2. **Filter `GET /api/dlc`**:
   - Default (publik): `active = 1 AND qa_status = 'published'`.
   - Channel QA (`?channel=review` + header `X-QA-Key` atau query `qa_key` yang cocok dengan env `LUDO_QA_KEY` / `ADMIN_KEY`): mengembalikan `active = 1 AND qa_status IN ('published', 'review')` dengan `Cache-Control: no-store` agar hasil edit Studio langsung terasa instan!
   - Admin (`?all=1` + `X-Admin-Key`): mengembalikan semua status (`draft`, `review`, `published`, `archived`).
3. **Aksi `POST /api/dlc`**:
   - `upsert`: menerima `qa_status` (`draft | review | published | archived`) dan `qa_notes`.
   - `set_qa_status`: endpoint ringkas 1-klik untuk transisi status (`draft → review → published → archived`) + catatan QA, tanpa menimpa field file/URL.

### Fase Q2 — 3D Ludo Studio (`~/3d-ludo-studio`)
1. **Default Publish = `review` (Siap QA)** di:
   - `EmoteStudioSection.tsx`
   - `DiceStudioSection.tsx`
   - `DlcToolsSection.tsx`
   - `AssetReleasePanel.tsx`
   - (Dengan opsi dropdown pilih langsung: `Draft`, `Review / QA (Disarankan)`, atau `Langsung Publish`).
2. **Filter & Tombol Transisi Cepat di `LivePackagesSection.tsx`**:
   - Filter tab status: **Semua | Draft | Review (QA) | Published | Archived**.
   - Badge warna jelas di setiap kartu DLC (`DRAFT` abu-abu, `REVIEW / QA` kuning-oranye, `PUBLISHED` hijau, `ARCHIVED` merah).
   - Tombol 1-klik:
     - `Kirim ke QA (Review)` (`draft → review`)
     - `Approve & Publish Live` (`review → published`)
     - `Kembalikan ke Draft` (`review/published → draft`)
3. **API Route**: Update `src/app/api/publish-dlc/route.ts` & `src/app/api/dlc-list/route.ts` agar meneruskan `qa_status` & `qa_notes`.

### Fase Q3 — Client Game Opsi A: Mode QA di APK Utama (`~/3d-ludo`)
1. **Konfigurasi Channel di `scripts/DlcManager.gd`**:
   - Properti `dlc_channel: String = "published"` (default) dan `qa_key: String = ""`.
   - Saat startup, cek apakah build adalah **QA Build** (lewat file marker `res://qa_build.cfg`) **ATAU** pengguna mengaktifkan **Mode QA** di penyimpanan lokal (`user://qa_mode.cfg` dengan PIN QA).
   - Bila Mode QA aktif: request manifest ke `/api/dlc?game=ludo3d&channel=review&qa_key=...` dan nonaktifkan cache stale agar DLC `review` langsung terunduh!
2. **Toggle Mode QA & Indikator Visual**:
   - Di menu Pengaturan / Profil (tersembunyi rapi, misal ketuk versi app 5× atau tombol kecil `QA` dengan input PIN): aktif/nonaktifkan **Mode QA** + tombol **"Refresh DLC Sekarang"**.
   - Saat Mode QA aktif, tampilkan badge tipis **`QA MODE (REVIEW)`** di pojok layar lobi agar Aa tidak pernah tertukar antara tampilan QA dan tampilan publik.

### Fase Q4 — Client Game Opsi B: APK Khusus `3D Ludo QA` dari Repo yang Sama (Tanpa Clone)
1. **Workflow GitHub Actions baru**: `.github/workflows/build-qa-apk.yml` (manual trigger `workflow_dispatch` atau saat tag `qa-*`):
   - Menggunakan **100% kode repo `tmminunion/3d-ludo` yang sama** (tidak perlu clone repo!).
   - Sebelum export Godot, skrip CI memodifikasi sementara (hanya di runner CI, tidak di-commit):
     - `export_presets.cfg`: `package/unique_name="id.nufat.ludo3d.qa"`, `package/name="3D Ludo QA"`.
     - Menulis `qa_build.cfg` berisi `channel=review` dan `qa_key=${{ secrets.LUDO_QA_KEY }}` ke dalam bundle APK.
   - Menghasilkan artifact **`3d-ludo-qa.apk`** yang bisa di-install **berdampingan** dengan `3D Ludo` (Play Store `id.nufat.ludo3d`) di 1 HP tanpa bentrok save data / cache DLC!

---

## 4. Urutan Eksekusi & Verifikasi
1. **Q1 (Server)** → deploy Vercel → test `curl` `/api/dlc?game=ludo3d` vs `?channel=review&qa_key=...`.
2. **Q2 (Studio)** → `tsc --noEmit` → push Vercel → uji ubah status `draft → review → published`.
3. **Q3 (Client Opsi A)** → push `3d-ludo` → uji toggle Mode QA & badge `QA MODE`.
4. **Q4 (Workflow Opsi B)** → tambah `build-qa-apk.yml` → jalankan manual di GitHub Actions → install `3d-ludo-qa.apk` berdampingan dengan APK utama di HP Aa.
