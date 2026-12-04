import * as THREE from "three";

const DEFAULT_BOARD = {
  id: "custom_board",
  title: "Papan Custom Baru",
  subtitle: "Dibuat lewat 3D Ludo Studio Map Editor",
  version: 1,
  environment: {
    sky_top: "#0b1120",
    sky_horizon: "#1e293b",
    ground_bottom: "#0f172a",
    ambient_color: "#dbeafe",
    ambient_energy: 0.6,
    sun_color: "#fff7ed",
    sun_energy: 0.9,
    fog_color: "#1e293b",
    fog_density: 0.002,
  },
  board: {
    frame_color: "#2b3445",
    trim_color: "#f5c542",
    tile_color: "#e2e8f0",
    tile_alt_color: "#cbd5e1",
    star_color: "#fbbf24",
    center_color: "#334155",
    crown_color: "#f5c542",
    tile_height: 0.25,
    glow_intensity: 0.5,
    team_colors: ["#dc4c4c", "#3b82d6", "#38a169", "#d9a426"],
    tile_style: "stone",
    yard_elevation: 0.35,
    home_step_rise: 0.18,
    center_style: "crown",
    yard_deco: "pillar",
    lounge_enabled: true,
  },
  rules: {
    bonus_on_six: true,
    bonus_on_capture: true,
    max_six_chain: 3,
    blockade: false,
    safe_stars: [0, 8, 13, 21, 26, 34, 39, 47],
    blurb: "Aturan Ludo standar.",
  },
  props: [
    { type: "island", pos: [0, -1.2, 0], scale: [16, 1.8, 16], color: "#1e293b", accent: "#f5c542" },
    { type: "pillar", pos: [-6.4, 0.9, -6.4], scale: [0.8, 1.8, 0.8], color: "#475569", accent: "#f5c542" },
    { type: "pillar", pos: [6.4, 0.9, -6.4], scale: [0.8, 1.8, 0.8], color: "#475569", accent: "#f5c542" },
    { type: "pillar", pos: [-6.4, 0.9, 6.4], scale: [0.8, 1.8, 0.8], color: "#475569", accent: "#f5c542" },
    { type: "pillar", pos: [6.4, 0.9, 6.4], scale: [0.8, 1.8, 0.8], color: "#475569", accent: "#f5c542" },
  ],
};

function buildPropMesh(prop) {
  const g = new THREE.Group();
  const mainMat = new THREE.MeshStandardMaterial({
    color: new THREE.Color(prop.color || "#64748b"),
    roughness: 0.78,
    metalness: 0.08,
  });
  const accMat = new THREE.MeshStandardMaterial({
    color: new THREE.Color(prop.accent || "#f5c542"),
    roughness: 0.35,
    metalness: 0.55,
  });

  const t = (prop.type || "pillar").toLowerCase();
  if (t === "island") {
    const m = new THREE.Mesh(new THREE.CylinderGeometry(0.55, 0.35, 1.0, 8), mainMat);
    g.add(m);
  } else if (t === "ring") {
    const m = new THREE.Mesh(new THREE.TorusGeometry(0.5, 0.05, 10, 48), accMat);
    m.rotation.x = Math.PI / 2;
    g.add(m);
  } else if (t === "tree") {
    const trunk = new THREE.Mesh(new THREE.CylinderGeometry(0.12, 0.16, 0.5, 8), mainMat);
    trunk.position.y = -0.25;
    const crown = new THREE.Mesh(new THREE.ConeGeometry(0.45, 0.75, 10), accMat);
    crown.position.y = 0.25;
    g.add(trunk, crown);
  } else if (t === "stupa" || t === "lantern") {
    const base = new THREE.Mesh(new THREE.CylinderGeometry(0.35, 0.42, 0.45, 12), mainMat);
    const top = new THREE.Mesh(new THREE.ConeGeometry(0.28, 0.55, 12), accMat);
    top.position.y = 0.45;
    g.add(base, top);
  } else {
    // pillar / default
    const col = new THREE.Mesh(new THREE.CylinderGeometry(0.35, 0.40, 0.85, 12), mainMat);
    const cap = new THREE.Mesh(new THREE.BoxGeometry(0.9, 0.15, 0.9), accMat);
    cap.position.y = 0.48;
    g.add(col, cap);
  }

  g.position.set(...(prop.pos || [0, 0, 0]));
  g.scale.set(...(prop.scale || [1, 1, 1]));
  return g;
}

function buildBoardPreview(cfg) {
  const root = new THREE.Group();
  root.name = `LudoBoard_${cfg.id}`;
  // Scale down 0.22 so the 15x15 board fits nicely in the Studio viewport
  root.scale.setScalar(0.22);

  const b = cfg.board || DEFAULT_BOARD.board;
  const frameMat = new THREE.MeshStandardMaterial({ color: b.frame_color || "#334155", roughness: 0.82, metalness: 0.05 });
  const trimMat = new THREE.MeshStandardMaterial({ color: b.trim_color || "#f5c542", roughness: 0.45, metalness: 0.4 });
  const tileMat = new THREE.MeshStandardMaterial({ color: b.tile_color || "#cbd5e1", roughness: 0.84, metalness: 0.0 });
  const tileAltMat = new THREE.MeshStandardMaterial({ color: b.tile_alt_color || "#94a3b8", roughness: 0.84, metalness: 0.0 });

  // Outer board slab
  const slab = new THREE.Mesh(new THREE.BoxGeometry(11.6, 0.45, 11.6), frameMat);
  slab.position.y = -0.22;
  slab.receiveShadow = true;
  root.add(slab);

  // Decorative trim border
  const trim = new THREE.Mesh(new THREE.BoxGeometry(11.9, 0.18, 11.9), trimMat);
  trim.position.y = -0.36;
  root.add(trim);

  // 4 soft-matte team basecamps
  const teams = b.team_colors || DEFAULT_BOARD.board.team_colors;
  const yardCoords = [
    [-3.4, -3.4],
    [3.4, -3.4],
    [3.4, 3.4],
    [-3.4, 3.4],
  ];
  const yardH = Math.max(0.15, b.yard_elevation || 0.35);
  yardCoords.forEach(([x, z], i) => {
    const mat = new THREE.MeshStandardMaterial({
      color: teams[i] || "#64748b",
      roughness: 0.86,
      metalness: 0.0,
    });
    const yard = new THREE.Mesh(new THREE.BoxGeometry(4.1, yardH, 4.1), mat);
    yard.position.set(x, yardH / 2, z);
    yard.receiveShadow = true;
    root.add(yard);

    // Center dice pad in each basecamp
    const pad = new THREE.Mesh(new THREE.CylinderGeometry(0.95, 1.0, 0.06, 24), tileMat);
    pad.position.set(x, yardH + 0.03, z);
    root.add(pad);
  });

  // Cross track tiles (15x15 simplified arms)
  const th = Math.max(0.1, b.tile_height || 0.25);
  const step = 0.72;
  for (let gx = -7; gx <= 7; gx++) {
    for (let gz = -7; gz <= 7; gz++) {
      const inCross = Math.abs(gx) <= 1 || Math.abs(gz) <= 1;
      const inCenter = Math.abs(gx) <= 1 && Math.abs(gz) <= 1;
      if (!inCross || inCenter) continue;
      const mat = (gx + gz) % 2 === 0 ? tileMat : tileAltMat;
      const tile = new THREE.Mesh(new THREE.BoxGeometry(0.66, th, 0.66), mat);
      tile.position.set(gx * step, th / 2, gz * step);
      root.add(tile);
    }
  }

  // Center monument
  const centerMat = new THREE.MeshStandardMaterial({ color: b.center_color || "#475569", roughness: 0.7, metalness: 0.1 });
  const crownMat = new THREE.MeshStandardMaterial({ color: b.crown_color || "#f5c542", roughness: 0.3, metalness: 0.65 });
  const centerBase = new THREE.Mesh(new THREE.BoxGeometry(2.1, th + 0.15, 2.1), centerMat);
  centerBase.position.y = (th + 0.15) / 2;
  const crown = new THREE.Mesh(new THREE.ConeGeometry(0.65, 1.1, 8), crownMat);
  crown.position.y = th + 0.75;
  root.add(centerBase, crown);

  // Props group
  const propsGroup = new THREE.Group();
  propsGroup.name = "__BoardProps";
  (cfg.props || []).forEach((pr, idx) => {
    const pm = buildPropMesh(pr);
    pm.userData.propIndex = idx;
    propsGroup.add(pm);
  });
  root.add(propsGroup);

  return { root, propsGroup };
}

export function register(studio) {
  let leftRoot = null;
  let rightRoot = null;
  let currentCfg = structuredClone(DEFAULT_BOARD);
  let boardRoot = null;
  let propsGroup = null;
  let selectedPropIdx = -1;

  function rebuildBoardStage() {
    studio.engine.detachGizmo();
    const built = buildBoardPreview(currentCfg);
    boardRoot = built.root;
    propsGroup = built.propsGroup;
    studio.engine.setActiveRoot(boardRoot, {
      id: currentCfg.id,
      name: `Map: ${currentCfg.title}`,
      source: "map_editor",
    });
    studio.engine.setAutoRotate(false);
    studio.engine.setRulerVisible(false);
    studio.engine.camera.position.set(3.2, 3.4, 3.6);
    studio.engine.controls.target.set(0, 0.15, 0);
    studio.engine.controls.update();

    if (selectedPropIdx >= 0 && propsGroup.children[selectedPropIdx]) {
      studio.engine.attachGizmo(propsGroup.children[selectedPropIdx], "translate");
    }
    renderPropsList();
  }

  async function loadExistingBoard(boardId) {
    try {
      const res = await fetch(`../modes/ludo/boards/${boardId}.json`, { cache: "no-store" });
      if (!res.ok) throw new Error(`HTTP ${res.status}`);
      currentCfg = await res.json();
      selectedPropIdx = -1;
      rebuildBoardStage();
      renderThemeControls();
      studio.toast(`Papan "${currentCfg.title}" dimuat`);
    } catch (err) {
      studio.toast(`Gagal muat papan ${boardId}: ${err.message || err}`);
    }
  }

  function syncSelectedPropTransform() {
    if (selectedPropIdx < 0 || !propsGroup?.children[selectedPropIdx]) return;
    const obj = propsGroup.children[selectedPropIdx];
    const pr = currentCfg.props[selectedPropIdx];
    if (!pr) return;
    pr.pos = obj.position.toArray().map((n) => Number(n.toFixed(2)));
    pr.scale = obj.scale.toArray().map((n) => Number(n.toFixed(2)));
  }

  function renderPropsList() {
    if (!leftRoot) return;
    const listEl = leftRoot.querySelector("#map-props-list");
    if (!listEl) return;
    const props = currentCfg.props || [];
    listEl.innerHTML = "";
    props.forEach((pr, idx) => {
      const row = document.createElement("div");
      row.className = `pawn-item${idx === selectedPropIdx ? " active" : ""}`;
      row.style.gridTemplateColumns = "20px 1fr auto";
      row.innerHTML = `
        <span style="width:16px;height:16px;border-radius:4px;background:${pr.color || "#64748b"};border:1px solid #fff3"></span>
        <div>
          <div class="pawn-name">${pr.type} #${idx + 1}</div>
          <div class="pawn-sub">pos: [${(pr.pos || [0,0,0]).join(", ")}]</div>
        </div>
        <button class="btn btn-secondary btn-sm pr-del" type="button">✕</button>
      `;
      row.addEventListener("click", (e) => {
        if (e.target.closest(".pr-del")) {
          e.stopPropagation();
          currentCfg.props.splice(idx, 1);
          selectedPropIdx = -1;
          rebuildBoardStage();
          return;
        }
        selectedPropIdx = idx;
        if (propsGroup?.children[idx]) {
          studio.engine.attachGizmo(propsGroup.children[idx], "translate");
        }
        renderPropsList();
      });
      listEl.appendChild(row);
    });
  }

  function renderThemeControls() {
    if (!rightRoot) return;
    const el = rightRoot.querySelector("#map-theme-controls");
    if (!el) return;
    const b = currentCfg.board;
    const tc = b.team_colors || DEFAULT_BOARD.board.team_colors;

    el.innerHTML = `
      <div class="field-row">
        <label>ID Papan</label>
        <input id="map-id" class="input" value="${currentCfg.id || ""}" />
      </div>
      <div class="field-row">
        <label>Judul Papan</label>
        <input id="map-title" class="input" value="${currentCfg.title || ""}" />
      </div>
      <div class="row-between"><label>Frame Papan</label><input id="c-frame" type="color" value="${b.frame_color || "#334155"}" /></div>
      <div class="row-between"><label>Trim / Aksen</label><input id="c-trim" type="color" value="${b.trim_color || "#f5c542"}" /></div>
      <div class="row-between"><label>Ubin Utama</label><input id="c-tile" type="color" value="${b.tile_color || "#e2e8f0"}" /></div>
      <div class="row-between"><label>Ubin Selang</label><input id="c-tile-alt" type="color" value="${b.tile_alt_color || "#cbd5e1"}" /></div>
      <div class="row-between"><label>Mahkota Tengah</label><input id="c-crown" type="color" value="${b.crown_color || "#f5c542"}" /></div>
      <div class="field-row">
        <label>Warna 4 Basecamp Tim</label>
        <div class="row">
          <input id="tc-0" type="color" value="${tc[0] || "#dc4c4c"}" />
          <input id="tc-1" type="color" value="${tc[1] || "#3b82d6"}" />
          <input id="tc-2" type="color" value="${tc[2] || "#38a169"}" />
          <input id="tc-3" type="color" value="${tc[3] || "#d9a426"}" />
        </div>
      </div>
      <div class="field-row">
        <label><span>Elevasi Basecamp</span><span id="val-elev">${(b.yard_elevation ?? 0.35).toFixed(2)}</span></label>
        <input id="rng-elev" type="range" min="0.15" max="0.80" step="0.02" value="${b.yard_elevation ?? 0.35}" />
      </div>
    `;

    el.querySelector("#map-id").addEventListener("input", (e) => (currentCfg.id = e.target.value.trim()));
    el.querySelector("#map-title").addEventListener("input", (e) => (currentCfg.title = e.target.value));

    const bindColor = (sel, key) => {
      el.querySelector(sel).addEventListener("input", (e) => {
        b[key] = e.target.value;
        rebuildBoardStage();
      });
    };
    bindColor("#c-frame", "frame_color");
    bindColor("#c-trim", "trim_color");
    bindColor("#c-tile", "tile_color");
    bindColor("#c-tile-alt", "tile_alt_color");
    bindColor("#c-crown", "crown_color");

    for (let i = 0; i < 4; i++) {
      el.querySelector(`#tc-${i}`).addEventListener("input", (e) => {
        b.team_colors[i] = e.target.value;
        rebuildBoardStage();
      });
    }

    el.querySelector("#rng-elev").addEventListener("input", (e) => {
      const v = parseFloat(e.target.value);
      b.yard_elevation = v;
      el.querySelector("#val-elev").textContent = v.toFixed(2);
      rebuildBoardStage();
    });
  }

  studio.engine.gizmo.addEventListener("objectChange", () => {
    syncSelectedPropTransform();
  });

  studio.registerTab({
    id: "map_editor",
    label: "Map Editor",
    mount(leftEl, rightEl) {
      leftRoot = leftEl;
      rightRoot = rightEl;

      const boards = (studio.manifest?.dlc || []).filter((d) => d.category === "ludo_board");
      const boardOpts = boards
        .map((b) => `<option value="${b.id}">${b.name} (${b.id})</option>`)
        .join("");

      const saveLocalBtn = studio.localServer?.ok
        ? `<button id="btn-map-save-repo" class="btn btn-primary btn-sm btn-block" type="button">Save Langsung ke modes/ludo/boards/</button>`
        : "";

      leftEl.innerHTML = `
        <div class="card">
          <h3>Muat Template Papan 3D Ludo</h3>
          <select id="map-board-sel" class="select">
            <option value="">-- Pilih Papan Bawaan --</option>
            ${boardOpts}
          </select>
          <div class="row">
            <button id="btn-map-load" class="btn btn-primary btn-sm" type="button" style="flex:1">Muat Papan</button>
            <button id="btn-map-new" class="btn btn-secondary btn-sm" type="button">Baru</button>
          </div>
        </div>
        <div class="card">
          <h3>Tambah Dekorasi Prop</h3>
          <div class="preset-grid">
            <button class="btn btn-secondary btn-sm add-pr" data-type="pillar" type="button">+ Pilar</button>
            <button class="btn btn-secondary btn-sm add-pr" data-type="tree" type="button">+ Pohon</button>
            <button class="btn btn-secondary btn-sm add-pr" data-type="stupa" type="button">+ Stupa</button>
            <button class="btn btn-secondary btn-sm add-pr" data-type="ring" type="button">+ Cincin</button>
          </div>
          <div id="map-props-list" class="pawn-list"></div>
        </div>
      `;

      rightEl.innerHTML = `
        <div class="card">
          <h3>Tema &amp; Material Papan</h3>
          <div id="map-theme-controls"></div>
        </div>
        <div class="card">
          <h3>Export ke Godot 4 (DLC Board)</h3>
          <button id="btn-map-export-json" class="btn btn-primary btn-sm btn-block" type="button">Download board_theme.json</button>
          ${saveLocalBtn}
        </div>
      `;

      leftEl.querySelector("#btn-map-load").addEventListener("click", () => {
        const id = leftEl.querySelector("#map-board-sel").value;
        if (id) loadExistingBoard(id);
      });

      leftEl.querySelector("#btn-map-new").addEventListener("click", () => {
        currentCfg = structuredClone(DEFAULT_BOARD);
        selectedPropIdx = -1;
        rebuildBoardStage();
        renderThemeControls();
      });

      leftEl.querySelectorAll(".add-pr").forEach((btn) => {
        btn.addEventListener("click", () => {
          currentCfg.props = currentCfg.props || [];
          currentCfg.props.push({
            type: btn.dataset.type,
            pos: [0, 0.8, 6.4],
            scale: [1.0, 1.4, 1.0],
            color: currentCfg.board.frame_color || "#475569",
            accent: currentCfg.board.trim_color || "#f5c542",
          });
          selectedPropIdx = currentCfg.props.length - 1;
          rebuildBoardStage();
        });
      });

      rightEl.querySelector("#btn-map-export-json").addEventListener("click", () => {
        syncSelectedPropTransform();
        const fname = `${currentCfg.id || "custom_board"}.json`;
        studio.io.exportJSON(currentCfg, fname);
        studio.toast(`Papan diekspor ke ${fname}`);
      });

      rightEl.querySelector("#btn-map-save-repo")?.addEventListener("click", async () => {
        syncSelectedPropTransform();
        const bid = currentCfg.id || "custom_board";
        try {
          await studio.io.saveToRepo("/api/save-json", {
            target_path: `modes/ludo/boards/${bid}.json`,
            data: currentCfg,
          });
          studio.toast(`Tersimpan ke modes/ludo/boards/${bid}.json!`);
        } catch (err) {
          studio.toast(`Save gagal: ${err.message || err}`);
        }
      });

      renderThemeControls();
      rebuildBoardStage();
    },
    onDeactivate() {
      studio.engine.detachGizmo();
      studio.engine.setRulerVisible(true);
      studio.engine.resetCamera();
    },
  });
}
