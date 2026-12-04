import * as THREE from "three";

// ── Konstanta 1:1 dari modes/ludo/LudoBoardBuilder.gd ───────────────────────
const TILE_STEP = 1.05;
const BOARD_ORIGIN_OFFSET = 7.0;
const BOARD_SCALE = 0.145; // Skala tampilan agar papan 17.15 unit pas di viewport Studio

const TRACK_GRID = [
  [1, 6], [2, 6], [3, 6], [4, 6], [5, 6],
  [6, 5], [6, 4], [6, 3], [6, 2], [6, 1], [6, 0],
  [7, 0], [8, 0],
  [8, 1], [8, 2], [8, 3], [8, 4], [8, 5],
  [9, 6], [10, 6], [11, 6], [12, 6], [13, 6], [14, 6],
  [14, 7], [14, 8],
  [13, 8], [12, 8], [11, 8], [10, 8], [9, 8],
  [8, 9], [8, 10], [8, 11], [8, 12], [8, 13], [8, 14],
  [7, 14], [6, 14],
  [6, 13], [6, 12], [6, 11], [6, 10], [6, 9],
  [5, 8], [4, 8], [3, 8], [2, 8], [1, 8], [0, 8],
  [0, 7], [0, 6],
];

const START_TRACK_INDEX = [0, 13, 26, 39];

const HOME_LANES = [
  [[1, 7], [2, 7], [3, 7], [4, 7], [5, 7]],
  [[7, 1], [7, 2], [7, 3], [7, 4], [7, 5]],
  [[13, 7], [12, 7], [11, 7], [10, 7], [9, 7]],
  [[7, 13], [7, 12], [7, 11], [7, 10], [7, 9]],
];

const YARD_ORIGINS = [
  [0, 0],
  [9, 0],
  [9, 9],
  [0, 9],
];

const YARD_SLOT_OFFSETS = [
  [-1.82, -1.82],
  [1.82, -1.82],
  [-1.82, 1.82],
  [1.82, 1.82],
];

const FLAG_CORNERS = [
  { x: -2.52, z: -2.52, yaw: (-35 * Math.PI) / 180 },
  { x: 2.52, z: -2.52, yaw: (-145 * Math.PI) / 180 },
  { x: 2.52, z: 2.52, yaw: (145 * Math.PI) / 180 },
  { x: -2.52, z: 2.52, yaw: (35 * Math.PI) / 180 },
];

const DEFAULT_BOARD = {
  id: "custom_board",
  title: "Papan Custom Baru",
  subtitle: "Dibuat lewat 3D Ludo Studio Map Editor",
  version: 1,
  environment: {
    sky_top: "#10203a",
    sky_horizon: "#2b4d78",
    ground_bottom: "#151e2e",
    ambient_color: "#dbeafe",
    ambient_energy: 0.6,
    sun_color: "#fff4de",
    sun_energy: 0.85,
  },
  board: {
    frame_color: "#2b3445",
    trim_color: "#f5c542",
    tile_color: "#e2e8f0",
    tile_alt_color: "#cbd5e1",
    star_color: "#ffd84d",
    center_color: "#334155",
    crown_color: "#f5c542",
    tile_height: 0.26,
    glow_intensity: 0.85,
    team_colors: ["#dc4c4c", "#3b82d6", "#38a169", "#d9a426"],
    tile_style: "stone",
    yard_elevation: 0.42,
    home_step_rise: 0.14,
    center_style: "stupa",
    yard_deco: "stupa",
    lounge_enabled: true,
  },
  rules: {
    bonus_on_six: true,
    bonus_on_capture: true,
    max_six_chain: 3,
    blockade: false,
    safe_stars: [0, 8, 13, 21, 26, 34, 39, 47],
    blurb: "Makan lawan memberi giliran lagi. Petak bintang tetap aman.",
  },
  props: [
    { type: "island", pos: [0, -1.65, 0], scale: [18.5, 2.3, 18.5], color: "#323b4c", accent: "#f5c542" },
    { type: "ring", pos: [0, -0.35, 0], scale: [10.8, 0.14, 10.8], color: "#f5c542", accent: "#f5c542" },
  ],
};

function gridToWorld(cell, y = 0.24) {
  return new THREE.Vector3(
    (cell[0] - BOARD_ORIGIN_OFFSET) * TILE_STEP,
    y,
    (cell[1] - BOARD_ORIGIN_OFFSET) * TILE_STEP
  );
}

function makeMat(hex, rough = 0.5, metal = 0.1, emitIntensity = 0.0) {
  const c = new THREE.Color(hex || "#cccccc");
  return new THREE.MeshStandardMaterial({
    color: c,
    roughness: rough,
    metalness: metal,
    emissive: emitIntensity > 0 ? c : new THREE.Color(0x000000),
    emissiveIntensity: emitIntensity,
  });
}

function shiftColor(hex, factor) {
  const c = new THREE.Color(hex || "#888888");
  if (factor >= 0) {
    c.lerp(new THREE.Color(0xffffff), Math.min(1, factor));
  } else {
    c.lerp(new THREE.Color(0x000000), Math.min(1, -factor));
  }
  return c;
}

// ── Dekorasi 3D Tematik 1:1 (Stupa, Rumah Adat, Lollipop, Sky Tower, Tesla, Royal, Neon) ──
function buildThemedOrnament(style, mainHex, accHex, scaleF = 1.0) {
  const g = new THREE.Group();
  const s = (style || "stupa").toLowerCase();
  const mMain = makeMat(mainHex, 0.62, 0.12);
  const mAcc = makeMat(accHex, 0.30, 0.55, 0.22);
  const mGlow = makeMat(accHex, 0.22, 0.25, 0.95);

  if (s === "stupa") {
    const b1 = new THREE.Mesh(new THREE.BoxGeometry(1.75, 0.26, 1.75), mMain);
    b1.position.y = 0.13;
    const b2 = new THREE.Mesh(new THREE.CylinderGeometry(0.68, 0.82, 0.30, 12), mMain);
    b2.position.y = 0.41;
    const dome = new THREE.Mesh(new THREE.SphereGeometry(0.62, 16, 12, 0, Math.PI * 2, 0, Math.PI * 0.62), mMain);
    dome.position.y = 0.52;
    const ring = new THREE.Mesh(new THREE.TorusGeometry(0.56, 0.055, 8, 20), mAcc);
    ring.rotation.x = Math.PI / 2;
    ring.position.y = 0.60;
    const spire = new THREE.Mesh(new THREE.ConeGeometry(0.18, 0.82, 10), mAcc);
    spire.position.y = 1.45;
    g.add(b1, b2, dome, ring, spire);
  } else if (s === "rumah_adat") {
    const base = new THREE.Mesh(new THREE.BoxGeometry(1.4, 0.35, 1.1), mMain);
    base.position.y = 0.18;
    const body = new THREE.Mesh(new THREE.BoxGeometry(1.2, 0.65, 0.92), makeMat(shiftColor(mainHex, 0.15), 0.72, 0.05));
    body.position.y = 0.68;
    const roof = new THREE.Mesh(new THREE.ConeGeometry(1.08, 0.82, 4), makeMat(shiftColor(mainHex, -0.35), 0.75, 0.05));
    roof.rotation.y = Math.PI / 4;
    roof.position.y = 1.40;
    const ridge = new THREE.Mesh(new THREE.BoxGeometry(1.55, 0.12, 0.12), mAcc);
    ridge.position.y = 1.82;
    g.add(base, body, roof, ridge);
  } else if (s === "lollipop") {
    const stick = new THREE.Mesh(new THREE.CylinderGeometry(0.08, 0.08, 1.1, 10), makeMat("#f8fafc", 0.35, 0.05));
    stick.position.y = 0.55;
    const candy = new THREE.Mesh(new THREE.CylinderGeometry(0.56, 0.56, 0.22, 20), makeMat(mainHex, 0.22, 0.05, 0.15));
    candy.rotation.x = Math.PI / 2;
    candy.position.y = 1.38;
    const swirl = new THREE.Mesh(new THREE.TorusGeometry(0.32, 0.07, 8, 20), mGlow);
    swirl.position.set(0, 1.38, 0.10);
    g.add(stick, candy, swirl);
  } else if (s === "sky_tower") {
    const col = new THREE.Mesh(new THREE.CylinderGeometry(0.28, 0.50, 1.45, 8), mMain);
    col.position.y = 0.72;
    const orb = new THREE.Mesh(new THREE.OctahedronGeometry(0.38, 0), mGlow);
    orb.position.y = 1.75;
    const halo = new THREE.Mesh(new THREE.TorusGeometry(0.58, 0.045, 8, 24), mGlow);
    halo.rotation.x = Math.PI / 2;
    halo.position.y = 1.75;
    g.add(col, orb, halo);
  } else if (s === "tesla_coil") {
    const col = new THREE.Mesh(new THREE.CylinderGeometry(0.22, 0.36, 1.35, 12), makeMat(mainHex, 0.32, 0.75));
    col.position.y = 0.68;
    for (let i = 0; i < 3; i++) {
      const coil = new THREE.Mesh(new THREE.TorusGeometry(0.38 - i * 0.04, 0.055, 8, 20), mAcc);
      coil.rotation.x = Math.PI / 2;
      coil.position.y = 0.45 + i * 0.34;
      g.add(coil);
    }
    const sphere = new THREE.Mesh(new THREE.SphereGeometry(0.30, 16, 12), mGlow);
    sphere.position.y = 1.56;
    g.add(col, sphere);
  } else if (s === "royal_pillar" || s === "royal") {
    const base = new THREE.Mesh(new THREE.BoxGeometry(1.1, 0.25, 1.1), mMain);
    base.position.y = 0.125;
    const col = new THREE.Mesh(new THREE.CylinderGeometry(0.34, 0.40, 1.15, 12), mMain);
    col.position.y = 0.82;
    const crown = new THREE.Mesh(new THREE.CylinderGeometry(0.46, 0.34, 0.36, 8), mAcc);
    crown.position.y = 1.58;
    g.add(base, col, crown);
  } else if (s === "neon_pylon" || s === "blackhole") {
    const base = new THREE.Mesh(new THREE.CylinderGeometry(0.42, 0.62, 0.42, 6), mMain);
    base.position.y = 0.21;
    const spire = new THREE.Mesh(new THREE.OctahedronGeometry(0.46, 0), mGlow);
    spire.scale.set(0.8, 1.7, 0.8);
    spire.position.y = 1.15;
    const ring = new THREE.Mesh(new THREE.TorusGeometry(0.75, 0.05, 8, 28), mGlow);
    ring.rotation.x = Math.PI / 2;
    ring.position.y = 0.82;
    g.add(base, spire, ring);
  } else {
    const crown = new THREE.Mesh(new THREE.CylinderGeometry(0.65, 0.45, 0.72, 8), mAcc);
    crown.position.y = 0.36;
    g.add(crown);
  }

  g.scale.setScalar(scaleF);
  return g;
}

function buildFlag(teamHex, yawRad) {
  const g = new THREE.Group();
  const pole = new THREE.Mesh(
    new THREE.CylinderGeometry(0.032, 0.04, 1.55, 10),
    makeMat("#e2e8f0", 0.35, 0.65)
  );
  pole.position.y = 0.78;
  const finial = new THREE.Mesh(new THREE.SphereGeometry(0.07, 10, 8), makeMat("#f5c542", 0.25, 0.8));
  finial.position.y = 1.58;
  const cloth = new THREE.Mesh(
    new THREE.BoxGeometry(0.72, 0.42, 0.03),
    makeMat(teamHex, 0.68, 0.05, 0.14)
  );
  cloth.position.set(0.38, 1.28, 0);
  g.add(pole, finial, cloth);
  g.rotation.y = yawRad;
  return g;
}

function buildPropMesh(prop) {
  const g = new THREE.Group();
  const t = (prop.type || "island").toLowerCase();
  const scl = prop.scale || [1, 1, 1];
  const col = prop.color || "#3f3a36";
  const acc = prop.accent || "#f5c542";

  if (t === "island") {
    const m = new THREE.Mesh(
      new THREE.CylinderGeometry(scl[0] * 0.62, scl[0] * 0.36, scl[1], 8),
      makeMat(col, 0.58, 0.22)
    );
    g.add(m);
  } else if (t === "ring") {
    const m = new THREE.Mesh(
      new THREE.TorusGeometry(scl[0] * 0.98, Math.max(0.08, scl[0] * 0.025), 10, 48),
      makeMat(acc, 0.22, 0.22, 1.1)
    );
    m.rotation.x = Math.PI / 2;
    g.add(m);
  } else if (t === "crystal") {
    const m = new THREE.Mesh(
      new THREE.CylinderGeometry(0.05, scl[0] * 0.55, scl[1], 6),
      makeMat(col, 0.18, 0.3, 0.9)
    );
    g.add(m);
  } else {
    const body = new THREE.Mesh(new THREE.BoxGeometry(scl[0], scl[1], scl[2]), makeMat(col, 0.45, 0.3));
    body.position.y = scl[1] * 0.5;
    const cap = new THREE.Mesh(new THREE.BoxGeometry(scl[0] * 1.08, 0.35, scl[2] * 1.08), makeMat(acc, 0.22, 0.4, 0.8));
    cap.position.y = scl[1] + 0.18;
    g.add(body, cap);
  }

  g.position.set(...(prop.pos || [0, 0, 0]));
  if (prop.rot_y) g.rotation.y = (prop.rot_y * Math.PI) / 180;
  return g;
}

function buildGameAccurateBoard(cfg) {
  const root = new THREE.Group();
  root.name = `LudoBoard_${cfg.id}`;
  root.scale.setScalar(BOARD_SCALE);

  const b = cfg.board || DEFAULT_BOARD.board;
  const teamCols = b.team_colors || DEFAULT_BOARD.board.team_colors;
  const safeStars = new Set((cfg.rules?.safe_stars) || [0, 8, 13, 21, 26, 34, 39, 47]);
  const tileH = Number(b.tile_height ?? 0.26);
  const yardElev = Math.max(0, Math.min(0.85, Number(b.yard_elevation ?? 0.42)));
  const homeStepRise = Math.max(0.02, Math.min(0.30, Number(b.home_step_rise ?? 0.12)));
  const glowE = Math.min(1.4, Number(b.glow_intensity ?? 0.85));

  const frameCol = b.frame_color || "#2b3445";
  const trimCol = b.trim_color || "#f5c542";
  const tileCol = b.tile_color || "#e2e8f0";
  const tileAlt = b.tile_alt_color || "#cbd5e1";
  const starCol = b.star_color || "#ffd84d";
  const centerCol = b.center_color || "#334155";
  const crownCol = b.crown_color || "#f5c542";
  const centerStyle = (b.center_style || "stupa").toLowerCase();
  const yardDeco = (b.yard_deco || "").toLowerCase();

  // 1. Rangka papan 1:1 (15 * TILE_STEP + 1.4 = 17.15)
  const boardSpan = 15.0 * TILE_STEP + 1.4;
  const baseMesh = new THREE.Mesh(
    new THREE.BoxGeometry(boardSpan, 0.9, boardSpan),
    makeMat(frameCol, 0.42, 0.35)
  );
  baseMesh.position.y = -0.46;
  baseMesh.receiveShadow = true;
  root.add(baseMesh);

  // 4 strip trim neon di sisi papan
  const trimMat = makeMat(trimCol, 0.22, 0.15, glowE * 0.75);
  for (let sideI = 0; sideI < 4; sideI++) {
    const isZ = sideI < 2;
    const sign = sideI % 2 === 0 ? 1 : -1;
    const tm = new THREE.Mesh(
      new THREE.BoxGeometry(isZ ? boardSpan + 0.16 : 0.16, 0.14, isZ ? 0.16 : boardSpan + 0.16),
      trimMat
    );
    tm.position.set(isZ ? 0 : (boardSpan * 0.5 + 0.04) * sign, -0.06, isZ ? (boardSpan * 0.5 + 0.04) * sign : 0);
    root.add(tm);
  }

  // 2. 52 Petak Jalur Keliling 1:1 + START Panah + Bintang Aman
  const tileMatA = makeMat(tileCol, 0.52, 0.08);
  const tileMatB = makeMat(tileAlt, 0.56, 0.08);
  const starMat = makeMat(starCol, 0.26, 0.55, 0.3);
  const arrowMat = makeMat("#ffffff", 0.25, 0.15, 0.45);
  const tileGeo = new THREE.BoxGeometry(TILE_STEP * 0.88, tileH, TILE_STEP * 0.88);
  const starGeo = new THREE.CylinderGeometry(0.28, 0.32, 0.07, 5);
  const arrowGeo = new THREE.ConeGeometry(0.22, 0.40, 3);

  TRACK_GRID.forEach((cell, idx) => {
    const startTeam = START_TRACK_INDEX.indexOf(idx);
    const mat = startTeam >= 0 ? makeMat(teamCols[startTeam], 0.40, 0.10, 0.14) : (idx % 2 === 0 ? tileMatA : tileMatB);
    const tmi = new THREE.Mesh(tileGeo, mat);
    tmi.position.copy(gridToWorld(cell, tileH * 0.5));
    tmi.receiveShadow = true;
    root.add(tmi);

    if (startTeam >= 0) {
      const next = TRACK_GRID[(idx + 1) % TRACK_GRID.length];
      const dx = next[0] - cell[0];
      const dz = next[1] - cell[1];
      const arr = new THREE.Mesh(arrowGeo, arrowMat);
      arr.position.copy(gridToWorld(cell, tileH + 0.04));
      arr.rotation.x = Math.PI * 0.5;
      arr.rotation.z = -Math.atan2(dx, dz);
      root.add(arr);
    }

    if (safeStars.has(idx)) {
      const st = new THREE.Mesh(starGeo, starMat);
      st.position.copy(gridToWorld(cell, tileH + 0.035));
      root.add(st);
    }
  });

  // 3. 4x5 Petak Jalur Pulang Menanjak Bertahap (home_step_rise)
  HOME_LANES.forEach((lane, ti) => {
    const lmat = makeMat(teamCols[ti], 0.38, 0.12, 0.10);
    lane.forEach((cell, stepI) => {
      const hCur = tileH + 0.03 + (stepI + 1) * homeStepRise;
      const lmi = new THREE.Mesh(new THREE.BoxGeometry(TILE_STEP * 0.88, hCur, TILE_STEP * 0.88), lmat);
      lmi.position.copy(gridToWorld(cell, hCur * 0.5));
      lmi.receiveShadow = true;
      root.add(lmi);
    });
  });

  // 4. 4 Markas Yard Tim Bertingkat Soft-Matte + 4 Slot Sudut + Arena Dadu + Tangga + Bendera + Yard Deco
  const sockGeo = new THREE.CylinderGeometry(0.42, 0.46, 0.07, 18);
  const dpadGeo = new THREE.CylinderGeometry(1.04, 1.08, 0.02, 28);
  const dringGeo = new THREE.TorusGeometry(1.06, 0.045, 8, 28);

  YARD_ORIGINS.forEach((orig, ti) => {
    const tc = teamCols[ti];
    const yardH = tileH + yardElev + 0.08;
    const cx = (orig[0] + 2.5 - BOARD_ORIGIN_OFFSET) * TILE_STEP;
    const cz = (orig[1] + 2.5 - BOARD_ORIGIN_OFFSET) * TILE_STEP;

    const outer = new THREE.Mesh(
      new THREE.BoxGeometry(TILE_STEP * 5.82, yardH, TILE_STEP * 5.82),
      makeMat(tc, 0.84, 0.0)
    );
    outer.position.set(cx, yardH * 0.5, cz);
    outer.receiveShadow = true;
    root.add(outer);

    const rim = new THREE.Mesh(
      new THREE.BoxGeometry(TILE_STEP * 4.92, 0.05, TILE_STEP * 4.92),
      makeMat("#e6ebf5", 0.80, 0.0)
    );
    rim.position.set(cx, yardH + 0.015, cz);
    root.add(rim);

    const floor = new THREE.Mesh(
      new THREE.BoxGeometry(TILE_STEP * 4.56, 0.06, TILE_STEP * 4.56),
      makeMat(shiftColor(tc, -0.10), 0.88, 0.0)
    );
    floor.position.set(cx, yardH + 0.025, cz);
    floor.receiveShadow = true;
    root.add(floor);

    // 4 slot sudut luar (±1.82)
    const sockMat = makeMat(shiftColor(tc, -0.40), 0.86, 0.0);
    YARD_SLOT_OFFSETS.forEach(([ox, oz]) => {
      const s = new THREE.Mesh(sockGeo, sockMat);
      s.position.set(cx + ox, yardH + 0.04, cz + oz);
      root.add(s);
    });

    // Arena dadu di tengah basecamp
    const dpad = new THREE.Mesh(dpadGeo, makeMat(shiftColor(tc, -0.26), 0.92, 0.0));
    dpad.position.set(cx, yardH + 0.056, cz);
    root.add(dpad);

    const dring = new THREE.Mesh(dringGeo, makeMat(shiftColor(tc, 0.32), 0.72, 0.04, 0.14));
    dring.rotation.x = Math.PI / 2;
    dring.position.set(cx, yardH + 0.062, cz);
    root.add(dring);

    // Tangga 3 anak tangga turun menuju START
    if (yardElev > 0.08) {
      const stW = gridToWorld(TRACK_GRID[START_TRACK_INDEX[ti]], 0);
      const dirs = [[0, -1], [1, 0], [0, 1], [-1, 0]][ti];
      const stairMat = makeMat(shiftColor(tc, 0.14), 0.82, 0.0);
      for (let si = 0; si < 3; si++) {
        const sh = tileH + yardElev * ((si + 1) / 3);
        const isZ = Math.abs(dirs[1]) > 0.5;
        const sm = new THREE.Mesh(
          new THREE.BoxGeometry(isZ ? TILE_STEP * 0.78 : 0.22, sh, isZ ? 0.22 : TILE_STEP * 0.78),
          stairMat
        );
        const offD = 0.42 + si * 0.18;
        sm.position.set(stW.x + dirs[0] * offD, sh * 0.5, stW.z + dirs[1] * offD);
        root.add(sm);
      }
    }

    // Bendera tim di sudut luar
    const fc = FLAG_CORNERS[ti];
    const flag = buildFlag(tc, fc.yaw);
    flag.position.set(cx + fc.x, yardH, cz + fc.z);
    root.add(flag);

    // 3 Dekorasi sudut markas tematik (yard_deco)
    if (yardDeco) {
      for (let ci = 0; ci < 4; ci++) {
        if (ci === ti) continue;
        const dc = FLAG_CORNERS[ci];
        const deco = buildThemedOrnament(yardDeco, tileAlt, crownCol, 0.36);
        deco.position.set(cx + dc.x * 0.95, yardH, cz + dc.z * 0.95);
        root.add(deco);
      }
    }
  });

  // 5. Panggung Tengah Bertingkat + Ornamen Tengah (center_style)
  const centerH = tileH + Math.max(0.30, homeStepRise * 5.0 + 0.14);
  const centerBase = new THREE.Mesh(
    new THREE.BoxGeometry(TILE_STEP * 2.95, centerH, TILE_STEP * 2.95),
    makeMat(centerCol, 0.55, 0.18)
  );
  centerBase.position.y = centerH * 0.5;
  root.add(centerBase);

  const centerOrnament = buildThemedOrnament(centerStyle, centerCol, crownCol, 1.12);
  centerOrnament.position.y = centerH;
  root.add(centerOrnament);

  // 6. Props (island, ring, dll.)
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
  let prevBg = "";

  const viewportEl = document.getElementById("drop-zone");

  function setStageEnvForMap(active) {
    studio.engine.grid.visible = !active;
    studio.engine.padMesh.visible = !active;
    studio.engine.rimMesh.visible = !active;
    studio.engine.setRulerVisible(!active);
    if (active && viewportEl) {
      const env = currentCfg.environment || {};
      const top = env.sky_top || "#10203a";
      const hor = env.sky_horizon || "#2b4d78";
      viewportEl.style.background = `linear-gradient(180deg, ${top} 0%, ${hor} 68%, #0b111b 100%)`;
    } else if (viewportEl) {
      viewportEl.style.background = prevBg;
    }
  }

  function applyCameraPreset(preset) {
    const cam = studio.engine.camera;
    const ctrl = studio.engine.controls;
    if (preset === "top") {
      cam.position.set(0, 4.4, 0.01);
      ctrl.target.set(0, 0.05, 0);
    } else if (preset === "yard") {
      cam.position.set(-2.0, 1.8, -2.0);
      ctrl.target.set(-0.65, 0.15, -0.65);
    } else if (preset === "center") {
      cam.position.set(1.3, 1.25, 1.3);
      ctrl.target.set(0, 0.28, 0);
    } else {
      // Isometrik mirip kamera game Android 3D Ludo
      cam.position.set(2.35, 2.85, 2.75);
      ctrl.target.set(0, 0.12, 0);
    }
    ctrl.update();
  }

  function rebuildBoardStage({ resetCam = false } = {}) {
    studio.engine.detachGizmo();
    const built = buildGameAccurateBoard(currentCfg);
    boardRoot = built.root;
    propsGroup = built.propsGroup;
    studio.engine.setActiveRoot(boardRoot, {
      id: currentCfg.id,
      name: `Map 1:1 — ${currentCfg.title}`,
      source: "map_editor",
    });
    studio.engine.setAutoRotate(false);
    setStageEnvForMap(true);

    if (resetCam) applyCameraPreset("iso");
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
      rebuildBoardStage({ resetCam: true });
      renderThemeControls();
      studio.toast(`Papan "${currentCfg.title}" dimuat 1:1`);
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
      row.style.gridTemplateColumns = "18px 1fr auto";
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
    const env = currentCfg.environment || (currentCfg.environment = {});
    const tc = b.team_colors || DEFAULT_BOARD.board.team_colors;

    const styleOpts = (cur, list) =>
      list.map((s) => `<option value="${s}" ${s === cur ? "selected" : ""}>${s || "(kosong)"}</option>`).join("");

    el.innerHTML = `
      <div class="field-row">
        <label>ID &amp; Judul Papan</label>
        <div class="row">
          <input id="map-id" class="input" value="${currentCfg.id || ""}" placeholder="id_papan" />
          <input id="map-title" class="input" value="${currentCfg.title || ""}" placeholder="Judul Papan" />
        </div>
      </div>

      <div class="row">
        <div class="field-row" style="flex:1">
          <label>Ornamen Tengah</label>
          <select id="sel-center-style" class="select">
            ${styleOpts(b.center_style || "stupa", ["stupa", "rumah_adat", "lollipop", "sky_tower", "tesla_coil", "royal_pillar", "neon_pylon", "blackhole"])}
          </select>
        </div>
        <div class="field-row" style="flex:1">
          <label>Dekorasi Markas</label>
          <select id="sel-yard-deco" class="select">
            ${styleOpts(b.yard_deco || "", ["", "stupa", "rumah_adat", "lollipop", "sky_tower", "tesla_coil", "royal_pillar", "neon_pylon"])}
          </select>
        </div>
      </div>

      <div class="row-between"><label>Frame &amp; Trim Neon</label><div class="row"><input id="c-frame" type="color" value="${b.frame_color || "#334155"}" /><input id="c-trim" type="color" value="${b.trim_color || "#f5c542"}" /></div></div>
      <div class="row-between"><label>Ubin Utama &amp; Selang</label><div class="row"><input id="c-tile" type="color" value="${b.tile_color || "#e2e8f0"}" /><input id="c-tile-alt" type="color" value="${b.tile_alt_color || "#cbd5e1"}" /></div></div>
      <div class="row-between"><label>Tengah, Mahkota &amp; Bintang</label><div class="row"><input id="c-center" type="color" value="${b.center_color || "#334155"}" /><input id="c-crown" type="color" value="${b.crown_color || "#f5c542"}" /><input id="c-star" type="color" value="${b.star_color || "#ffd84d"}" /></div></div>
      <div class="row-between"><label>Langit (Atas &amp; Horizon)</label><div class="row"><input id="c-sky-top" type="color" value="${env.sky_top || "#10203a"}" /><input id="c-sky-hor" type="color" value="${env.sky_horizon || "#2b4d78"}" /></div></div>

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
        <label><span>Elevasi Markas</span><span id="val-elev">${(b.yard_elevation ?? 0.42).toFixed(2)}</span></label>
        <input id="rng-elev" type="range" min="0.00" max="0.85" step="0.02" value="${b.yard_elevation ?? 0.42}" />
      </div>
      <div class="field-row">
        <label><span>Tanjakan Jalur Pulang</span><span id="val-rise">${(b.home_step_rise ?? 0.14).toFixed(2)}</span></label>
        <input id="rng-rise" type="range" min="0.02" max="0.28" step="0.01" value="${b.home_step_rise ?? 0.14}" />
      </div>
    `;

    el.querySelector("#map-id").addEventListener("input", (e) => (currentCfg.id = e.target.value.trim()));
    el.querySelector("#map-title").addEventListener("input", (e) => (currentCfg.title = e.target.value));
    el.querySelector("#sel-center-style").addEventListener("change", (e) => {
      b.center_style = e.target.value;
      rebuildBoardStage();
    });
    el.querySelector("#sel-yard-deco").addEventListener("change", (e) => {
      b.yard_deco = e.target.value;
      rebuildBoardStage();
    });

    const bindColor = (sel, obj, key) => {
      el.querySelector(sel).addEventListener("input", (e) => {
        obj[key] = e.target.value;
        rebuildBoardStage();
      });
    };
    bindColor("#c-frame", b, "frame_color");
    bindColor("#c-trim", b, "trim_color");
    bindColor("#c-tile", b, "tile_color");
    bindColor("#c-tile-alt", b, "tile_alt_color");
    bindColor("#c-center", b, "center_color");
    bindColor("#c-crown", b, "crown_color");
    bindColor("#c-star", b, "star_color");
    bindColor("#c-sky-top", env, "sky_top");
    bindColor("#c-sky-hor", env, "sky_horizon");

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
    el.querySelector("#rng-rise").addEventListener("input", (e) => {
      const v = parseFloat(e.target.value);
      b.home_step_rise = v;
      el.querySelector("#val-rise").textContent = v.toFixed(2);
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
        .map((b) => `<option value="${b.id}">${b.name}</option>`)
        .join("");

      const saveLocalBtn = studio.localServer?.ok
        ? `<button id="btn-map-save-repo" class="btn btn-primary btn-sm btn-block" type="button">Save Langsung ke modes/ludo/boards/</button>`
        : "";

      leftEl.innerHTML = `
        <div class="card">
          <h3>Papan 3D Ludo (1:1 Game)</h3>
          <select id="map-board-sel" class="select">
            ${boardOpts || '<option value="">Papan Default</option>'}
          </select>
          <div class="row">
            <button id="btn-map-load" class="btn btn-primary btn-sm" type="button" style="flex:1">Muat Papan</button>
            <button id="btn-map-new" class="btn btn-secondary btn-sm" type="button">Baru</button>
          </div>
          <div class="preset-grid">
            <button class="btn btn-secondary btn-sm cam-preset" data-cam="iso" type="button">Kamera Game</button>
            <button class="btn btn-secondary btn-sm cam-preset" data-cam="top" type="button">Tampak Atas</button>
            <button class="btn btn-secondary btn-sm cam-preset" data-cam="yard" type="button">Zoom Markas</button>
            <button class="btn btn-secondary btn-sm cam-preset" data-cam="center" type="button">Zoom Tengah</button>
          </div>
        </div>
        <div class="card">
          <h3>Props Pulau &amp; Ring</h3>
          <div class="row">
            <button class="btn btn-secondary btn-sm add-pr" data-type="island" type="button" style="flex:1">+ Pulau</button>
            <button class="btn btn-secondary btn-sm add-pr" data-type="ring" type="button" style="flex:1">+ Ring</button>
          </div>
          <div id="map-props-list" class="pawn-list"></div>
        </div>
      `;

      rightEl.innerHTML = `
        <div class="card">
          <h3>Editor Tema &amp; Geometri 1:1</h3>
          <div id="map-theme-controls"></div>
        </div>
        <div class="card">
          <h3>Export &amp; Publish ke Game</h3>
          <button id="btn-map-publish-dlc" class="btn btn-primary btn-sm btn-block" type="button">Publish ke Server DLC (Live Game)</button>
          <button id="btn-map-export-json" class="btn btn-secondary btn-sm btn-block" type="button">Download board.json</button>
          ${saveLocalBtn}
        </div>
      `;

      leftEl.querySelector("#btn-map-load").addEventListener("click", () => {
        const id = leftEl.querySelector("#map-board-sel").value;
        if (id) loadExistingBoard(id);
      });
      leftEl.querySelector("#map-board-sel").addEventListener("change", (e) => {
        if (e.target.value) loadExistingBoard(e.target.value);
      });
      leftEl.querySelector("#btn-map-new").addEventListener("click", () => {
        currentCfg = structuredClone(DEFAULT_BOARD);
        selectedPropIdx = -1;
        rebuildBoardStage({ resetCam: true });
        renderThemeControls();
      });
      leftEl.querySelectorAll(".cam-preset").forEach((b) => {
        b.addEventListener("click", () => applyCameraPreset(b.dataset.cam));
      });
      leftEl.querySelectorAll(".add-pr").forEach((btn) => {
        btn.addEventListener("click", () => {
          const isRing = btn.dataset.type === "ring";
          currentCfg.props = currentCfg.props || [];
          currentCfg.props.push({
            type: btn.dataset.type,
            pos: [0, isRing ? -0.35 : -1.65, 0],
            scale: isRing ? [10.8, 0.14, 10.8] : [18.5, 2.3, 18.5],
            color: currentCfg.board.frame_color || "#3f3a36",
            accent: currentCfg.board.trim_color || "#f5c542",
          });
          selectedPropIdx = currentCfg.props.length - 1;
          rebuildBoardStage();
        });
      });

      rightEl.querySelector("#btn-map-publish-dlc").addEventListener("click", () => {
        syncSelectedPropTransform();
        studio.publishDLC({
          kind: "ludo",
          defaultId: currentCfg.id || "custom_board",
          defaultTitle: currentCfg.title || currentCfg.id || "Papan Baru",
          defaultDescription: `Papan Ludo 3D ${currentCfg.title || currentCfg.id || ""}`.trim(),
          getPayload: async (slug, title) => {
            syncSelectedPropTransform();
            const out = structuredClone(currentCfg);
            out.id = slug;
            out.title = title;
            return { jsonObj: out };
          },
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
      if (boards.length > 0) {
        loadExistingBoard(boards[0].id);
      } else {
        rebuildBoardStage({ resetCam: true });
      }
    },
    onActivate() {
      if (viewportEl) prevBg = viewportEl.style.background;
      setStageEnvForMap(true);
    },
    onDeactivate() {
      studio.engine.detachGizmo();
      setStageEnvForMap(false);
      studio.engine.resetCamera();
    },
  });
}
