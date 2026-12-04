# 3D Ludo Studio — Kontrak Integrasi Paralel (Fase 1–3 ↔ Fase 4–6)

Dokumen ini memastikan pekerjaan **Fase 1–3** dan **Fase 4–6** dapat berjalan paralel tanpa konflik merge.

## 1. Pembagian Kepemilikan File

### Fase 1–3 (Selesai / Milik Core & Inspector)
- `tools/export_studio_manifest.py`
- `web-studio/index.html`
- `web-studio/css/studio.css`
- `web-studio/data/manifest.json`
- `web-studio/js/app.js`
- `web-studio/js/core/SceneEngine.js`
- `web-studio/js/io/GLBImporter.js`
- `web-studio/js/io/GLBExporter.js`
- `web-studio/js/modules/InspectorModule.js`
- `web-studio/js/modules/MaterialManagerModule.js`
- `web-studio/js/modules/DLCViewerModule.js`

### Fase 4–6 (Area Bebas Konflik untuk Agen AI Lain)
- **Fase 4 (Editor Aksesoris):** `web-studio/js/modules/AccessoryEditorModule.js`
- **Fase 5 (Map & Board Theme Editor):** `web-studio/js/modules/MapEditorModule.js`
- **Fase 6 (Local Save API & CI):**
  - `tools/studio_server.py`
  - `.github/workflows/deploy-studio.yml`

> `web-studio/js/app.js` otomatis mencoba memuat `AccessoryEditorModule.js` dan `MapEditorModule.js` via dynamic `import()` saat startup. Agen Fase 4–5 **tidak perlu mengubah `index.html` atau `app.js`**—cukup ekspor fungsi `register(studio)` di masing-masing file modul!

---

## 2. API Hook `window.LudoStudio`

```js
// Contoh di web-studio/js/modules/AccessoryEditorModule.js
export function register(studio) {
  studio.registerTab({
    id: "accessories",
    label: "Aksesoris",
    mount(leftEl, rightEl, ctx) {
      // Render UI modul di sidebar kiri & panel kanan
    },
    onActivate(ctx) {
      // Dipanggil saat tab dipilih
    },
    onDeactivate(ctx) {
      // Bersihkan gizmo/overlay saat pindah tab
      ctx.engine.detachGizmo();
    },
  });
}
```

### Properti `studio` (`window.LudoStudio`)
- `studio.manifest`: Objek hasil `web-studio/data/manifest.json`.
- `studio.engine`: Instance `SceneEngine`:
  - `scene`, `camera`, `renderer`, `controls`, `gizmo` (`TransformControls`)
  - `getActiveRoot()` → `THREE.Object3D | null`
  - `setActiveRoot(object3D, meta)` → tampilkan model utama di panggung
  - `attachGizmo(object3D, mode = "translate")` / `detachGizmo()`
  - `setGizmoMode("translate" | "rotate" | "scale")`
  - `on(eventName, handler)` / `emit(eventName, payload)`
    - Event bawaan: `"model:loaded"`, `"mesh:selected"`, `"material:updated"`, `"tab:changed"`
- `studio.io`:
  - `importFromFile(file)` → `Promise<{ root, metrics }>`
  - `autoNormalize(root, targetHeight = 1.35)` → `{ scaleApplied, metrics }`
  - `exportGLB(root, filename)` → download `.glb` (atau kirim ke Save API jika aktif)
  - `exportJSON(dataObj, filename)` → download `.json`
  - `saveToRepo(endpoint, payload)` → otomatis deteksi `studio_server.py` lokal (`http://localhost:8080/api/...`)

---

## 3. Kontrak Endpoint `tools/studio_server.py` (Fase 6)

Jika `studio_server.py` berjalan lokal di Termux, sediakan endpoint berikut:
- `GET /api/health` → `{ "ok": true, "mode": "local-termux" }`
- `POST /api/save-glb` (body `multipart/form-data`: `file`, `target_path`) → simpan ke `assets/...`
- `POST /api/save-json` (body JSON: `{ "target_path": "...", "data": {...} }`) → simpan preset material / `board_theme.json` / `accessory_pack.json`
- `POST /api/rebuild-manifest` → jalankan `tools/export_studio_manifest.py` dan kembalikan `manifest.json` terbaru

## 4. Kontrak Socket Aksesoris Standar (Fase 4)
Koordinat relatif terhadap pion ternormalisasi (`H = 1.35`, `Ymin = 0.000`):
- `head`: `[0, 1.18, 0]`
- `back`: `[0, 0.72, -0.24]`
- `hand_left`: `[-0.30, 0.62, 0.12]`
- `hand_right`: `[0.30, 0.62, 0.12]`
- `aura_base`: `[0, 0.02, 0]`
