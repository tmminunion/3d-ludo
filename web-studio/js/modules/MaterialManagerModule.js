import * as THREE from "three";

const MATERIAL_PRESETS = [
  { id: "soft_matte", label: "Soft-Matte", color: "#cbd5e1", roughness: 0.86, metalness: 0.0, emissive: "#000000", emissiveIntensity: 0.0 },
  { id: "emas_nusantara", label: "Emas Nusantara", color: "#f5c542", roughness: 0.28, metalness: 0.88, emissive: "#5c3d00", emissiveIntensity: 0.15 },
  { id: "cyber_neon", label: "Cyber Neon", color: "#22d3ee", roughness: 0.25, metalness: 0.45, emissive: "#06b6d4", emissiveIntensity: 1.2 },
  { id: "kristal_es", label: "Kristal Es", color: "#93c5fd", roughness: 0.12, metalness: 0.2, emissive: "#3b82f6", emissiveIntensity: 0.35 },
  { id: "logam_gelap", label: "Logam Gelap", color: "#334155", roughness: 0.38, metalness: 0.82, emissive: "#000000", emissiveIntensity: 0.0 },
  { id: "merah_keraton", label: "Merah Keraton", color: "#b91c1c", roughness: 0.65, metalness: 0.12, emissive: "#450a0a", emissiveIntensity: 0.1 },
];

export function register(studio) {
  let leftRoot = null;
  let rightRoot = null;
  let selectedMesh = null;
  const texLoader = new THREE.TextureLoader();

  function collectMeshes(root) {
    const out = [];
    if (!root) return out;
    root.traverse((n) => {
      if (n.isMesh) out.push(n);
    });
    return out;
  }

  function ensureStandardMaterial(mesh) {
    if (!mesh) return null;
    if (Array.isArray(mesh.material)) return mesh.material[0];
    if (!mesh.material) {
      mesh.material = new THREE.MeshStandardMaterial({ color: 0xcccccc, roughness: 0.7, metalness: 0.1 });
    }
    return mesh.material;
  }

  function renderMeshList() {
    if (!leftRoot) return;
    const list = leftRoot.querySelector("#mesh-list");
    if (!list) return;
    const meshes = collectMeshes(studio.engine.getActiveRoot());

    if (meshes.length === 0) {
      list.innerHTML = `<div class="pawn-sub">Muat pion dari tab <strong>Pion 3D</strong> atau drag-drop <strong>.glb</strong> dari Blender terlebih dahulu.</div>`;
      return;
    }

    list.innerHTML = "";
    meshes.forEach((m, idx) => {
      const mat = ensureStandardMaterial(m);
      const hex = mat?.color ? `#${mat.color.getHexString()}` : "#888888";
      const btn = document.createElement("button");
      btn.type = "button";
      btn.className = `pawn-item${m === selectedMesh ? " active" : ""}`;
      btn.style.gridTemplateColumns = "24px 1fr auto";
      btn.innerHTML = `
        <span style="width:20px;height:20px;border-radius:6px;background:${hex};border:1px solid #fff3"></span>
        <div style="min-width:0">
          <div class="pawn-name">${m.name || `Mesh_${idx + 1}`}</div>
          <div class="pawn-sub">${mat?.name || mat?.type || "Standard"} • R:${(mat?.roughness ?? 0.5).toFixed(2)} M:${(mat?.metalness ?? 0).toFixed(2)}</div>
        </div>
        <span class="pawn-sub">#${idx + 1}</span>
      `;
      btn.addEventListener("click", () => {
        selectedMesh = m;
        studio.engine.selectMesh(m);
        renderMeshList();
        renderEditor();
      });
      list.appendChild(btn);
    });
  }

  function renderEditor() {
    if (!rightRoot) return;
    const editorEl = rightRoot.querySelector("#mat-editor-body");
    if (!editorEl) return;

    const mat = ensureStandardMaterial(selectedMesh);
    if (!mat) {
      editorEl.innerHTML = `<div class="pawn-sub">Klik bagian 3D di viewport atau pilih mesh di kiri untuk mengedit material PBR.</div>`;
      return;
    }

    const baseHex = mat.color ? `#${mat.color.getHexString()}` : "#ffffff";
    const emiHex = mat.emissive ? `#${mat.emissive.getHexString()}` : "#000000";
    const rough = mat.roughness ?? 0.7;
    const metal = mat.metalness ?? 0.0;
    const emiInt = mat.emissiveIntensity ?? 0.0;

    editorEl.innerHTML = `
      <div class="pawn-sub">Mesh aktif: <strong>${selectedMesh.name || "Unnamed Mesh"}</strong></div>
      <div class="row-between">
        <label>Warna Dasar (BaseColor)</label>
        <input id="mat-color" type="color" value="${baseHex}" />
      </div>
      <div class="field-row">
        <label><span>Roughness</span><span id="val-rough">${rough.toFixed(2)}</span></label>
        <input id="mat-rough" type="range" min="0" max="1" step="0.01" value="${rough}" />
      </div>
      <div class="field-row">
        <label><span>Metalness</span><span id="val-metal">${metal.toFixed(2)}</span></label>
        <input id="mat-metal" type="range" min="0" max="1" step="0.01" value="${metal}" />
      </div>
      <div class="row-between">
        <label>Emissive Color</label>
        <input id="mat-emissive" type="color" value="${emiHex}" />
      </div>
      <div class="field-row">
        <label><span>Emissive Intensity</span><span id="val-emi">${emiInt.toFixed(2)}</span></label>
        <input id="mat-emi-int" type="range" min="0" max="3" step="0.05" value="${emiInt}" />
      </div>
      <div class="field-row">
        <label>Upload Tekstur Albedo (PNG/JPG)</label>
        <input id="mat-tex-albedo" class="input" type="file" accept="image/*" />
      </div>
      <div class="card" style="padding:8px">
        <h3>Preset Material 3D Ludo</h3>
        <div class="preset-grid" id="preset-grid"></div>
      </div>
    `;

    const bind = (id, fn) => editorEl.querySelector(id)?.addEventListener("input", fn);
    bind("#mat-color", (e) => {
      mat.color?.set(e.target.value);
      renderMeshList();
    });
    bind("#mat-rough", (e) => {
      const v = parseFloat(e.target.value);
      mat.roughness = v;
      editorEl.querySelector("#val-rough").textContent = v.toFixed(2);
    });
    bind("#mat-metal", (e) => {
      const v = parseFloat(e.target.value);
      mat.metalness = v;
      editorEl.querySelector("#val-metal").textContent = v.toFixed(2);
    });
    bind("#mat-emissive", (e) => {
      mat.emissive?.set(e.target.value);
    });
    bind("#mat-emi-int", (e) => {
      const v = parseFloat(e.target.value);
      mat.emissiveIntensity = v;
      editorEl.querySelector("#val-emi").textContent = v.toFixed(2);
    });

    editorEl.querySelector("#mat-tex-albedo").addEventListener("change", (e) => {
      const file = e.target.files?.[0];
      if (!file) return;
      const url = URL.createObjectURL(file);
      texLoader.load(url, (tex) => {
        tex.colorSpace = THREE.SRGBColorSpace;
        tex.flipY = false;
        mat.map = tex;
        mat.needsUpdate = true;
        studio.toast(`Tekstur ${file.name} diterapkan`);
      });
    });

    const pGrid = editorEl.querySelector("#preset-grid");
    MATERIAL_PRESETS.forEach((pr) => {
      const b = document.createElement("button");
      b.type = "button";
      b.className = "btn btn-secondary btn-sm";
      b.textContent = pr.label;
      b.addEventListener("click", () => {
        mat.color?.set(pr.color);
        mat.roughness = pr.roughness;
        mat.metalness = pr.metalness;
        mat.emissive?.set(pr.emissive);
        mat.emissiveIntensity = pr.emissiveIntensity;
        mat.needsUpdate = true;
        renderMeshList();
        renderEditor();
        studio.toast(`Preset "${pr.label}" diterapkan`);
      });
      pGrid.appendChild(b);
    });
  }

  studio.engine.on("model:loaded", ({ root }) => {
    const meshes = collectMeshes(root);
    selectedMesh = meshes[0] || null;
    renderMeshList();
    renderEditor();
  });

  studio.engine.on("mesh:selected", ({ mesh }) => {
    selectedMesh = mesh;
    renderMeshList();
    renderEditor();
  });

  studio.registerTab({
    id: "material",
    label: "Material & Blender",
    mount(leftEl, rightEl) {
      leftRoot = leftEl;
      rightRoot = rightEl;

      leftEl.innerHTML = `
        <div class="card">
          <h3>Alat Import Blender (.GLB)</h3>
          <div class="pawn-sub">Drag-drop file <strong>.glb</strong> ke viewport atau klik <strong>+ Import .GLB</strong> di atas.</div>
          <div class="row">
            <button id="btn-auto-norm" class="btn btn-primary btn-sm" type="button" style="flex:1">Auto-Normalize H=1.35</button>
            <button id="btn-rot-90" class="btn btn-secondary btn-sm" type="button">Putar 90°</button>
          </div>
          <button id="btn-mat-publish-dlc" class="btn btn-primary btn-sm btn-block" type="button">Publish Pion ke Server DLC</button>
          <button id="btn-export-mat-json" class="btn btn-secondary btn-sm btn-block" type="button">Export Preset Material (.JSON)</button>
        </div>
        <div class="card">
          <h3>Daftar Mesh Model Aktif</h3>
          <div id="mesh-list" class="pawn-list"></div>
        </div>
      `;

      rightEl.innerHTML = `
        <div class="card">
          <h3>Editor Material PBR</h3>
          <div id="mat-editor-body"></div>
        </div>
      `;

      leftEl.querySelector("#btn-auto-norm").addEventListener("click", () => {
        const root = studio.engine.getActiveRoot();
        if (!root) return studio.toast("Belum ada model aktif");
        const { scaleApplied, metrics } = studio.io.autoNormalize(root, 1.35);
        studio.engine.refreshBBox();
        studio.setHUD(
          studio.engine.activeMeta?.name || "Model Aktif",
          `Normalized (×${scaleApplied}) • H=${metrics.bbox.h} • Ymin=${metrics.bbox.ymin}`
        );
        studio.toast(`Auto-Normalize selesai (H=${metrics.bbox.h}, Ymin=${metrics.bbox.ymin})`);
      });

      leftEl.querySelector("#btn-rot-90").addEventListener("click", () => {
        const root = studio.engine.getActiveRoot();
        if (!root) return;
        root.rotation.y += Math.PI / 2;
        studio.engine.refreshBBox();
      });

      leftEl.querySelector("#btn-mat-publish-dlc").addEventListener("click", () => {
        const root = studio.engine.getActiveRoot();
        if (!root) return studio.toast("Belum ada pion aktif untuk di-publish");
        const meta = studio.engine.activeMeta || {};
        studio.publishDLC({
          kind: "pawn",
          defaultId: meta.id || "custom_pawn",
          defaultTitle: (meta.name || meta.id || "Pion Baru").replace(/\s*\(Blender Import\)$/i, ""),
          defaultDescription: "Pion 3D custom dari 3D Ludo Studio",
          getPayload: async (slug) => {
            const res = await studio.io.buildGLBBlob(root, `${slug}.glb`);
            return { blob: res.blob, filename: res.filename };
          },
        });
      });

      leftEl.querySelector("#btn-export-mat-json").addEventListener("click", () => {
        const root = studio.engine.getActiveRoot();
        if (!root) return studio.toast("Belum ada model aktif");
        const materials = collectMeshes(root).map((m, idx) => {
          const mat = ensureStandardMaterial(m);
          return {
            mesh: m.name || `Mesh_${idx + 1}`,
            color: mat?.color ? `#${mat.color.getHexString()}` : "#ffffff",
            roughness: Number((mat?.roughness ?? 0.7).toFixed(3)),
            metalness: Number((mat?.metalness ?? 0.0).toFixed(3)),
            emissive: mat?.emissive ? `#${mat.emissive.getHexString()}` : "#000000",
            emissiveIntensity: Number((mat?.emissiveIntensity ?? 0.0).toFixed(3)),
          };
        });
        const baseName = studio.engine.activeMeta?.id || "custom_model";
        studio.io.exportJSON({ model: baseName, materials }, `${baseName}_materials.json`);
        studio.toast("Preset material diekspor ke JSON");
      });

      renderMeshList();
      renderEditor();
    },
  });
}
