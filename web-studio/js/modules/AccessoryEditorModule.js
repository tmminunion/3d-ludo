import * as THREE from "three";

const SOCKETS = {
  head: { label: "Kepala", pos: [0, 1.18, 0] },
  back: { label: "Punggung", pos: [0, 0.72, -0.24] },
  hand_left: { label: "Tangan Kiri", pos: [-0.30, 0.62, 0.12] },
  hand_right: { label: "Tangan Kanan", pos: [0.30, 0.62, 0.12] },
  aura_base: { label: "Aura Bawah", pos: [0, 0.03, 0] },
};

const BUILTIN_ACCESSORIES = [
  { id: "crown_gold", name: "Mahkota Emas", socket: "head", color: "#f5c542" },
  { id: "halo_neon", name: "Halo Cyber", socket: "head", color: "#22d3ee" },
  { id: "wizard_hat", name: "Topi Penyihir", socket: "head", color: "#6366f1" },
  { id: "wings_neon", name: "Sayap Kristal", socket: "back", color: "#38bdf8" },
  { id: "sword_knight", name: "Pedang Ksatria", socket: "hand_right", color: "#e2e8f0" },
  { id: "shield_nusantara", name: "Perisai Emas", socket: "hand_left", color: "#d97706" },
  { id: "aura_ring", name: "Cincin Aura", socket: "aura_base", color: "#a855f7" },
];

function buildProceduralAccessory(id, colorHex) {
  const g = new THREE.Group();
  g.name = `acc_${id}`;
  const mainMat = new THREE.MeshStandardMaterial({
    color: new THREE.Color(colorHex),
    roughness: 0.32,
    metalness: 0.72,
  });
  const glowMat = new THREE.MeshStandardMaterial({
    color: new THREE.Color(colorHex),
    emissive: new THREE.Color(colorHex),
    emissiveIntensity: 0.9,
    roughness: 0.2,
    metalness: 0.3,
  });

  if (id === "crown_gold") {
    const band = new THREE.Mesh(new THREE.CylinderGeometry(0.18, 0.16, 0.09, 16, 1, true), mainMat);
    g.add(band);
    for (let i = 0; i < 6; i++) {
      const a = (i / 6) * Math.PI * 2;
      const spike = new THREE.Mesh(new THREE.ConeGeometry(0.04, 0.11, 5), mainMat);
      spike.position.set(Math.cos(a) * 0.16, 0.08, Math.sin(a) * 0.16);
      g.add(spike);
    }
  } else if (id === "halo_neon") {
    const ring = new THREE.Mesh(new THREE.TorusGeometry(0.24, 0.024, 12, 36), glowMat);
    ring.rotation.x = Math.PI / 2;
    ring.position.y = 0.14;
    g.add(ring);
  } else if (id === "wizard_hat") {
    const brim = new THREE.Mesh(new THREE.CylinderGeometry(0.28, 0.30, 0.03, 24), mainMat);
    const cone = new THREE.Mesh(new THREE.ConeGeometry(0.18, 0.38, 20), mainMat);
    cone.position.y = 0.20;
    const band = new THREE.Mesh(new THREE.TorusGeometry(0.175, 0.02, 10, 24), glowMat);
    band.rotation.x = Math.PI / 2;
    band.position.y = 0.04;
    g.add(brim, cone, band);
  } else if (id === "wings_neon") {
    for (const side of [-1, 1]) {
      const wing = new THREE.Group();
      for (let i = 0; i < 3; i++) {
        const feather = new THREE.Mesh(new THREE.BoxGeometry(0.32 - i * 0.05, 0.06, 0.02), glowMat);
        feather.position.set(side * (0.20 + i * 0.03), 0.10 - i * 0.09, -0.04);
        feather.rotation.z = side * (0.35 - i * 0.18);
        wing.add(feather);
      }
      g.add(wing);
    }
  } else if (id === "sword_knight") {
    const blade = new THREE.Mesh(new THREE.BoxGeometry(0.05, 0.48, 0.02), mainMat);
    blade.position.y = 0.24;
    const guard = new THREE.Mesh(new THREE.BoxGeometry(0.18, 0.035, 0.04), glowMat);
    const hilt = new THREE.Mesh(new THREE.CylinderGeometry(0.02, 0.02, 0.14, 10), mainMat);
    hilt.position.y = -0.08;
    g.add(blade, guard, hilt);
  } else if (id === "shield_nusantara") {
    const disc = new THREE.Mesh(new THREE.CylinderGeometry(0.20, 0.18, 0.04, 20), mainMat);
    disc.rotation.x = Math.PI / 2;
    const boss = new THREE.Mesh(new THREE.SphereGeometry(0.06, 14, 12), glowMat);
    boss.position.z = 0.03;
    g.add(disc, boss);
  } else if (id === "aura_ring") {
    const outer = new THREE.Mesh(new THREE.TorusGeometry(0.46, 0.022, 12, 48), glowMat);
    outer.rotation.x = Math.PI / 2;
    const inner = new THREE.Mesh(new THREE.TorusGeometry(0.34, 0.015, 10, 36), mainMat);
    inner.rotation.x = Math.PI / 2;
    g.add(outer, inner);
  }

  g.traverse((n) => {
    if (n.isMesh) {
      n.castShadow = true;
      n.receiveShadow = true;
    }
  });
  return g;
}

export function register(studio) {
  let leftRoot = null;
  let rightRoot = null;
  let attached = []; // { uid, id, name, socket, obj }
  let selectedUid = null;
  let gizmoMode = "translate";
  let socketMarkers = null;

  function ensureAccessoryParent() {
    const root = studio.engine.getActiveRoot();
    if (!root) return null;
    let holder = root.getObjectByName("__LudoStudioAccessories");
    if (!holder) {
      holder = new THREE.Group();
      holder.name = "__LudoStudioAccessories";
      root.add(holder);
    }
    return holder;
  }

  function showSocketMarkers(visible) {
    const root = studio.engine.getActiveRoot();
    if (!root) return;
    if (!socketMarkers) {
      socketMarkers = new THREE.Group();
      socketMarkers.name = "__SocketMarkers";
      const mat = new THREE.MeshBasicMaterial({ color: 0x38bdf8, wireframe: true });
      Object.entries(SOCKETS).forEach(([k, s]) => {
        const dot = new THREE.Mesh(new THREE.SphereGeometry(0.038, 10, 8), mat);
        dot.name = `socket_${k}`;
        dot.position.set(...s.pos);
        socketMarkers.add(dot);
      });
    }
    if (visible && socketMarkers.parent !== root) {
      root.add(socketMarkers);
    } else if (!visible && socketMarkers.parent) {
      socketMarkers.parent.remove(socketMarkers);
    }
  }

  function selectAccessory(uid) {
    selectedUid = uid;
    const item = attached.find((a) => a.uid === uid);
    if (item) {
      studio.engine.setAutoRotate(false);
      studio.engine.attachGizmo(item.obj, gizmoMode);
    } else {
      studio.engine.detachGizmo();
    }
    renderAttachedList();
    renderTransformPanel();
  }

  function addAccessoryObject(id, name, socketKey, obj) {
    const holder = ensureAccessoryParent();
    if (!holder) {
      studio.toast("Muat pion dulu di tab Pion 3D sebelum pasang aksesoris");
      return;
    }
    const sock = SOCKETS[socketKey] || SOCKETS.head;
    obj.position.set(...sock.pos);
    holder.add(obj);

    const uid = `${id}_${Date.now().toString(36)}`;
    attached.push({ uid, id, name, socket: socketKey, obj });
    selectAccessory(uid);
    studio.toast(`Aksesoris "${name}" dipasang di ${sock.label}`);
  }

  function removeAccessory(uid) {
    const idx = attached.findIndex((a) => a.uid === uid);
    if (idx === -1) return;
    const [removed] = attached.splice(idx, 1);
    removed.obj.parent?.remove(removed.obj);
    if (selectedUid === uid) {
      selectedUid = attached[0]?.uid || null;
      selectAccessory(selectedUid);
    } else {
      renderAttachedList();
      renderTransformPanel();
    }
  }

  function renderAttachedList() {
    if (!leftRoot) return;
    const listEl = leftRoot.querySelector("#acc-attached-list");
    if (!listEl) return;
    if (attached.length === 0) {
      listEl.innerHTML = `<div class="pawn-sub">Belum ada aksesoris terpasang. Pilih dari library di atas atau upload .glb.</div>`;
      return;
    }
    listEl.innerHTML = "";
    attached.forEach((a) => {
      const row = document.createElement("div");
      row.className = `pawn-item${a.uid === selectedUid ? " active" : ""}`;
      row.style.gridTemplateColumns = "1fr auto";
      row.innerHTML = `
        <div>
          <div class="pawn-name">${a.name}</div>
          <div class="pawn-sub">Socket: ${SOCKETS[a.socket]?.label || a.socket}</div>
        </div>
        <button class="btn btn-secondary btn-sm acc-del" type="button">Hapus</button>
      `;
      row.addEventListener("click", (e) => {
        if (e.target.closest(".acc-del")) {
          e.stopPropagation();
          removeAccessory(a.uid);
          return;
        }
        selectAccessory(a.uid);
      });
      listEl.appendChild(row);
    });
  }

  function renderTransformPanel() {
    if (!rightRoot) return;
    const body = rightRoot.querySelector("#acc-transform-body");
    if (!body) return;
    const item = attached.find((a) => a.uid === selectedUid);
    if (!item) {
      body.innerHTML = `<div class="pawn-sub">Pilih aksesoris terpasang untuk atur posisi, rotasi, dan skala dengan gizmo 3D.</div>`;
      return;
    }

    const p = item.obj.position;
    const s = item.obj.scale;
    body.innerHTML = `
      <div class="pawn-sub">Aktif: <strong>${item.name}</strong></div>
      <div class="row">
        <button class="btn ${gizmoMode === "translate" ? "btn-primary" : "btn-secondary"} btn-sm gz-btn" data-mode="translate" type="button" style="flex:1">Geser</button>
        <button class="btn ${gizmoMode === "rotate" ? "btn-primary" : "btn-secondary"} btn-sm gz-btn" data-mode="rotate" type="button" style="flex:1">Putar</button>
        <button class="btn ${gizmoMode === "scale" ? "btn-primary" : "btn-secondary"} btn-sm gz-btn" data-mode="scale" type="button" style="flex:1">Skala</button>
      </div>
      <div class="field-row">
        <label>Pindah Socket</label>
        <select id="acc-socket-sel" class="select">
          ${Object.entries(SOCKETS)
            .map(([k, v]) => `<option value="${k}" ${k === item.socket ? "selected" : ""}>${v.label}</option>`)
            .join("")}
        </select>
      </div>
      <div class="field-row">
        <label><span>Skala Seragam</span><span id="acc-scale-val">${s.x.toFixed(2)}×</span></label>
        <input id="acc-scale-rng" type="range" min="0.2" max="2.5" step="0.05" value="${s.x.toFixed(2)}" />
      </div>
      <div class="metric-grid">
        <div class="metric-box"><div class="metric-label">Posisi X / Y</div><div class="metric-val">${p.x.toFixed(2)} / ${p.y.toFixed(2)}</div></div>
        <div class="metric-box"><div class="metric-label">Posisi Z</div><div class="metric-val">${p.z.toFixed(2)}</div></div>
      </div>
    `;

    body.querySelectorAll(".gz-btn").forEach((b) => {
      b.addEventListener("click", () => {
        gizmoMode = b.dataset.mode;
        studio.engine.setGizmoMode(gizmoMode);
        renderTransformPanel();
      });
    });

    body.querySelector("#acc-socket-sel").addEventListener("change", (e) => {
      item.socket = e.target.value;
      const sock = SOCKETS[item.socket];
      if (sock) item.obj.position.set(...sock.pos);
      renderAttachedList();
      renderTransformPanel();
    });

    body.querySelector("#acc-scale-rng").addEventListener("input", (e) => {
      const v = parseFloat(e.target.value);
      item.obj.scale.setScalar(v);
      body.querySelector("#acc-scale-val").textContent = `${v.toFixed(2)}×`;
    });
  }

  studio.engine.on("model:loaded", () => {
    attached = [];
    selectedUid = null;
    socketMarkers = null;
    renderAttachedList();
    renderTransformPanel();
  });

  studio.registerTab({
    id: "accessories",
    label: "Aksesoris",
    mount(leftEl, rightEl) {
      leftRoot = leftEl;
      rightRoot = rightEl;

      leftEl.innerHTML = `
        <div class="card">
          <h3>Library Aksesoris 3D</h3>
          <div id="acc-lib-grid" class="preset-grid"></div>
          <label class="btn btn-secondary btn-sm btn-block">
            + Upload Aksesoris .GLB (Blender)
            <input id="acc-glb-upload" type="file" accept=".glb,.gltf" hidden />
          </label>
        </div>
        <div class="card">
          <h3>Terpasang di Pion</h3>
          <div id="acc-attached-list" class="pawn-list"></div>
        </div>
      `;

      const saveLocalBtn = studio.localServer?.ok
        ? `<button id="btn-acc-save-repo" class="btn btn-primary btn-sm btn-block" type="button">Save .GLB Langsung ke Repo Termux</button>`
        : "";

      rightEl.innerHTML = `
        <div class="card">
          <h3>Gizmo &amp; Transform Aksesoris</h3>
          <div id="acc-transform-body"></div>
        </div>
        <div class="card">
          <h3>Bake &amp; Export Kitbash</h3>
          <button id="btn-acc-publish-dlc" class="btn btn-primary btn-sm btn-block" type="button">Publish Pion ke Server DLC (Live Game)</button>
          <button id="btn-acc-export-glb" class="btn btn-secondary btn-sm btn-block" type="button">Bake &amp; Download .GLB Gabungan</button>
          ${saveLocalBtn}
          <button id="btn-acc-export-json" class="btn btn-secondary btn-sm btn-block" type="button">Export Config DLC (accessory_pack.json)</button>
        </div>
      `;

      const libGrid = leftEl.querySelector("#acc-lib-grid");
      BUILTIN_ACCESSORIES.forEach((acc) => {
        const b = document.createElement("button");
        b.type = "button";
        b.className = "btn btn-secondary btn-sm";
        b.textContent = `+ ${acc.name}`;
        b.addEventListener("click", () => {
          const obj = buildProceduralAccessory(acc.id, acc.color);
          addAccessoryObject(acc.id, acc.name, acc.socket, obj);
        });
        libGrid.appendChild(b);
      });

      leftEl.querySelector("#acc-glb-upload").addEventListener("change", async (e) => {
        const file = e.target.files?.[0];
        if (!file) return;
        e.target.value = "";
        try {
          const { root } = await studio.io.importFromFile(file);
          studio.io.autoNormalize(root, 0.35);
          addAccessoryObject(
            file.name.replace(/\.(glb|gltf)$/i, ""),
            file.name,
            "head",
            root
          );
        } catch (err) {
          studio.toast(`Gagal muat aksesoris: ${err.message || err}`);
        }
      });

      rightEl.querySelector("#btn-acc-publish-dlc").addEventListener("click", () => {
        const root = studio.engine.getActiveRoot();
        if (!root) return studio.toast("Belum ada pion aktif");
        const meta = studio.engine.activeMeta || {};
        studio.publishDLC({
          kind: "pawn",
          defaultId: `${meta.id || "custom_pawn"}_mod`,
          defaultTitle: `${(meta.name || meta.id || "Pion Custom").replace(/\s*\(Blender Import\)$/i, "")} Mod`,
          defaultDescription: "Pion 3D kitbash aksesoris dari 3D Ludo Studio",
          getPayload: async (slug) => {
            showSocketMarkers(false);
            studio.engine.detachGizmo();
            try {
              const res = await studio.io.buildGLBBlob(root, `${slug}.glb`);
              return { blob: res.blob, filename: res.filename };
            } finally {
              showSocketMarkers(true);
            }
          },
        });
      });

      rightEl.querySelector("#btn-acc-export-glb").addEventListener("click", async () => {
        const root = studio.engine.getActiveRoot();
        if (!root) return studio.toast("Belum ada pion aktif");
        showSocketMarkers(false);
        studio.engine.detachGizmo();
        const base = studio.engine.activeMeta?.id || "custom_pawn";
        try {
          const res = await studio.io.exportGLB(root, `${base}_kitbash.glb`);
          studio.toast(`Bake berhasil: ${res.filename} (${res.size_kb} KB)`);
        } catch (err) {
          studio.toast(`Bake gagal: ${err.message || err}`);
        } finally {
          showSocketMarkers(true);
        }
      });

      rightEl.querySelector("#btn-acc-save-repo")?.addEventListener("click", async () => {
        const root = studio.engine.getActiveRoot();
        if (!root) return studio.toast("Belum ada pion aktif");
        const base = prompt("Nama file pion baru (tanpa .glb):", `${studio.engine.activeMeta?.id || "custom"}_mod`);
        if (!base) return;
        showSocketMarkers(false);
        studio.engine.detachGizmo();
        try {
          const res = await studio.io.exportGLB(root, `${base}.glb`);
          const fd = new FormData();
          fd.append("file", res.blob, `${base}.glb`);
          fd.append("target_path", `assets/pawns/${base}.glb`);
          await studio.io.saveToRepo("/api/save-glb", fd);
          studio.toast(`Tersimpan ke assets/pawns/${base}.glb!`);
        } catch (err) {
          studio.toast(`Save gagal: ${err.message || err}`);
        } finally {
          showSocketMarkers(true);
        }
      });

      rightEl.querySelector("#btn-acc-export-json").addEventListener("click", () => {
        const pack = {
          base_pawn: studio.engine.activeMeta?.id || "unknown",
          exported_at: new Date().toISOString(),
          accessories: attached.map((a) => ({
            id: a.id,
            name: a.name,
            socket: a.socket,
            pos: a.obj.position.toArray().map((n) => Number(n.toFixed(3))),
            rot: [a.obj.rotation.x, a.obj.rotation.y, a.obj.rotation.z].map((n) => Number(n.toFixed(3))),
            scale: a.obj.scale.toArray().map((n) => Number(n.toFixed(3))),
          })),
        };
        studio.io.exportJSON(pack, `${pack.base_pawn}_accessory_pack.json`);
        studio.toast("Konfigurasi aksesoris diekspor ke JSON");
      });

      renderAttachedList();
      renderTransformPanel();
    },
    onActivate() {
      showSocketMarkers(true);
    },
    onDeactivate() {
      showSocketMarkers(false);
      studio.engine.detachGizmo();
    },
  });
}
