import * as THREE from "three";
import { OrbitControls } from "three/addons/controls/OrbitControls.js";
import { TransformControls } from "three/addons/controls/TransformControls.js";
import { RoomEnvironment } from "three/addons/environments/RoomEnvironment.js";

const TEAM_COLORS = {
  neutral: { pad: 0x263143, rim: 0x475569, main: null },
  red: { pad: 0x5c262a, rim: 0xdc4c4c, main: 0xef4444 },
  blue: { pad: 0x1e3a5f, rim: 0x3b82d6, main: 0x3b82f6 },
  green: { pad: 0x1e4a36, rim: 0x38a169, main: 0x22c55e },
  yellow: { pad: 0x57441b, rim: 0xd9a426, main: 0xfacc15 },
};

export class SceneEngine {
  constructor(containerEl) {
    this.container = containerEl;
    this._listeners = new Map();
    this.activeRoot = null;
    this.activeMeta = null;
    this.compareGroup = new THREE.Group();
    this.compareGroup.name = "CompareStage";
    this.compareMode = false;
    this.selectedMesh = null;
    this.wireframe = false;
    this.autoRotate = true;
    this.showBBox = false;
    this.activeTeam = "neutral";
    this.bboxHelper = null;

    this._initRenderer();
    this._initScene();
    this._initLighting();
    this._initStage();
    this._initRuler();
    this._initControls();
    this._initRaycaster();
    this._bindResize();
    this._animate();
  }

  on(event, fn) {
    if (!this._listeners.has(event)) this._listeners.set(event, new Set());
    this._listeners.get(event).add(fn);
    return () => this.off(event, fn);
  }

  off(event, fn) {
    this._listeners.get(event)?.delete(fn);
  }

  emit(event, payload) {
    this._listeners.get(event)?.forEach((fn) => {
      try {
        fn(payload);
      } catch (err) {
        console.error(`[SceneEngine] Listener error (${event}):`, err);
      }
    });
  }

  _initRenderer() {
    this.renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true });
    this.renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
    this.renderer.setSize(this.container.clientWidth || 800, this.container.clientHeight || 500);
    this.renderer.toneMapping = THREE.ACESFilmicToneMapping;
    this.renderer.toneMappingExposure = 1.05;
    this.renderer.shadowMap.enabled = true;
    this.renderer.shadowMap.type = THREE.PCFSoftShadowMap;
    this.container.appendChild(this.renderer.domElement);
  }

  _initScene() {
    this.scene = new THREE.Scene();
    const pmrem = new THREE.PMREMGenerator(this.renderer);
    this.scene.environment = pmrem.fromScene(new RoomEnvironment(), 0.04).texture;
    pmrem.dispose();

    const w = this.container.clientWidth || 800;
    const h = this.container.clientHeight || 500;
    this.camera = new THREE.PerspectiveCamera(40, w / h, 0.05, 100);
    this.camera.position.set(1.9, 1.65, 2.6);
    this.scene.add(this.compareGroup);
  }

  _initLighting() {
    // Soft-matte studio lighting matching Ludo basecamp
    const hemi = new THREE.HemisphereLight(0xf1f5f9, 0x1e293b, 0.85);
    this.scene.add(hemi);

    const key = new THREE.DirectionalLight(0xffffff, 1.35);
    key.position.set(3.2, 5.2, 3.6);
    key.castShadow = true;
    key.shadow.mapSize.set(1024, 1024);
    key.shadow.camera.near = 0.5;
    key.shadow.camera.far = 16;
    key.shadow.bias = -0.0005;
    this.scene.add(key);

    const fill = new THREE.DirectionalLight(0x93c5fd, 0.45);
    fill.position.set(-3.0, 2.0, -2.5);
    this.scene.add(fill);
  }

  _initStage() {
    this.grid = new THREE.GridHelper(8, 16, 0x334155, 0x1e293b);
    this.grid.position.y = -0.002;
    this.scene.add(this.grid);

    // Soft-matte circular basecamp pad
    const padGeo = new THREE.CylinderGeometry(0.95, 1.02, 0.06, 48);
    this.padMat = new THREE.MeshStandardMaterial({
      color: TEAM_COLORS.neutral.pad,
      roughness: 0.86,
      metalness: 0.0,
    });
    this.padMesh = new THREE.Mesh(padGeo, this.padMat);
    this.padMesh.position.y = -0.032;
    this.padMesh.receiveShadow = true;
    this.scene.add(this.padMesh);

    const rimGeo = new THREE.TorusGeometry(0.97, 0.025, 16, 64);
    this.rimMat = new THREE.MeshStandardMaterial({
      color: TEAM_COLORS.neutral.rim,
      roughness: 0.72,
      metalness: 0.05,
      emissive: TEAM_COLORS.neutral.rim,
      emissiveIntensity: 0.22,
    });
    this.rimMesh = new THREE.Mesh(rimGeo, this.rimMat);
    this.rimMesh.rotation.x = Math.PI / 2;
    this.rimMesh.position.y = -0.002;
    this.scene.add(this.rimMesh);
  }

  _initRuler() {
    this.rulerGroup = new THREE.Group();
    this.rulerGroup.name = "HeightRuler_1_35";

    const lineMat = new THREE.LineBasicMaterial({ color: 0x38bdf8 });
    const postGeo = new THREE.BufferGeometry().setFromPoints([
      new THREE.Vector3(-0.78, 0, 0),
      new THREE.Vector3(-0.78, 1.35, 0),
    ]);
    this.rulerGroup.add(new THREE.Line(postGeo, lineMat));

    for (const h of [0, 0.5, 1.0, 1.35]) {
      const tickLen = h === 1.35 ? 0.22 : 0.1;
      const tickGeo = new THREE.BufferGeometry().setFromPoints([
        new THREE.Vector3(-0.78, h, 0),
        new THREE.Vector3(-0.78 + tickLen, h, 0),
      ]);
      const mat = new THREE.LineBasicMaterial({ color: h === 1.35 ? 0x34d399 : 0x38bdf8 });
      this.rulerGroup.add(new THREE.Line(tickGeo, mat));
    }

    // Horizontal top reference bar at H = 1.35
    const topGeo = new THREE.BufferGeometry().setFromPoints([
      new THREE.Vector3(-0.78, 1.35, 0),
      new THREE.Vector3(0.78, 1.35, 0),
    ]);
    const topMat = new THREE.LineDashedMaterial({ color: 0x34d399, dashSize: 0.06, gapSize: 0.04 });
    const topLine = new THREE.Line(topGeo, topMat);
    topLine.computeLineDistances();
    this.rulerGroup.add(topLine);

    this.scene.add(this.rulerGroup);
  }

  _initControls() {
    this.controls = new OrbitControls(this.camera, this.renderer.domElement);
    this.controls.enableDamping = true;
    this.controls.dampingFactor = 0.07;
    this.controls.target.set(0, 0.68, 0);
    this.controls.minDistance = 0.7;
    this.controls.maxDistance = 12;
    this.controls.update();

    this.gizmo = new TransformControls(this.camera, this.renderer.domElement);
    this.gizmo.addEventListener("dragging-changed", (ev) => {
      this.controls.enabled = !ev.value;
    });
    const gizmoHelper = typeof this.gizmo.getHelper === "function" ? this.gizmo.getHelper() : this.gizmo;
    this.scene.add(gizmoHelper);
  }

  _initRaycaster() {
    this.raycaster = new THREE.Raycaster();
    this.pointer = new THREE.Vector2();
    let downX = 0;
    let downY = 0;

    this.renderer.domElement.addEventListener("pointerdown", (e) => {
      downX = e.clientX;
      downY = e.clientY;
    });

    this.renderer.domElement.addEventListener("pointerup", (e) => {
      if (Math.hypot(e.clientX - downX, e.clientY - downY) > 6) return;
      if (!this.activeRoot || this.compareMode) return;
      const rect = this.renderer.domElement.getBoundingClientRect();
      this.pointer.x = ((e.clientX - rect.left) / rect.width) * 2 - 1;
      this.pointer.y = -((e.clientY - rect.top) / rect.height) * 2 + 1;
      this.raycaster.setFromCamera(this.pointer, this.camera);
      const hits = this.raycaster.intersectObject(this.activeRoot, true);
      if (hits.length > 0 && hits[0].object.isMesh) {
        this.selectMesh(hits[0].object);
      }
    });
  }

  _bindResize() {
    const onResize = () => {
      const w = this.container.clientWidth || 800;
      const h = this.container.clientHeight || 500;
      this.camera.aspect = w / h;
      this.camera.updateProjectionMatrix();
      this.renderer.setSize(w, h);
    };
    window.addEventListener("resize", onResize);
    if (typeof ResizeObserver !== "undefined") {
      new ResizeObserver(onResize).observe(this.container);
    }
  }

  _animate() {
    requestAnimationFrame(() => this._animate());
    if (this.autoRotate && this.activeRoot && !this.compareMode && !this.gizmo.object) {
      this.activeRoot.rotation.y += 0.0075;
    }
    this.controls.update();
    this.renderer.render(this.scene, this.camera);
  }

  getActiveRoot() {
    return this.activeRoot;
  }

  setActiveRoot(rootObj, meta = {}) {
    this.exitCompareMode();
    if (this.activeRoot) {
      this.scene.remove(this.activeRoot);
    }
    this.detachGizmo();
    this.selectedMesh = null;

    this.activeRoot = rootObj;
    this.activeMeta = meta;
    if (rootObj) {
      rootObj.traverse((node) => {
        if (node.isMesh) {
          node.castShadow = true;
          node.receiveShadow = true;
          if (node.material) {
            const mats = Array.isArray(node.material) ? node.material : [node.material];
            mats.forEach((m) => (m.wireframe = this.wireframe));
          }
        }
      });
      this.scene.add(rootObj);
      this._applyTeamToModel(rootObj, this.activeTeam);
    }
    this.refreshBBox();
    this.emit("model:loaded", { root: rootObj, meta });
  }

  setCompareModels(roots) {
    this.compareMode = true;
    if (this.activeRoot) this.activeRoot.visible = false;
    this.clearCompareStage();
    const count = roots.length;
    const spacing = 1.25;
    const startX = -((count - 1) * spacing) / 2;
    roots.forEach((root, idx) => {
      root.position.x = startX + idx * spacing;
      this.compareGroup.add(root);
    });
    this.camera.position.set(0, 1.85, Math.max(3.2, count * 1.15));
    this.controls.target.set(0, 0.68, 0);
    this.controls.update();
    this.emit("compare:updated", { count });
  }

  exitCompareMode() {
    this.compareMode = false;
    this.clearCompareStage();
    if (this.activeRoot) this.activeRoot.visible = true;
  }

  clearCompareStage() {
    while (this.compareGroup.children.length > 0) {
      this.compareGroup.remove(this.compareGroup.children[0]);
    }
  }

  selectMesh(mesh) {
    this.selectedMesh = mesh;
    this.emit("mesh:selected", { mesh });
  }

  attachGizmo(object3D, mode = "translate") {
    if (!object3D) return;
    this.gizmo.setMode(mode);
    this.gizmo.attach(object3D);
  }

  detachGizmo() {
    this.gizmo.detach();
  }

  setGizmoMode(mode) {
    this.gizmo.setMode(mode);
  }

  _applyTeamToModel(rootObj, teamKey) {
    if (!rootObj) return;
    const cfg = TEAM_COLORS[teamKey] || TEAM_COLORS.neutral;
    const base = cfg.main !== null ? new THREE.Color(cfg.main) : null;
    const accent = base ? base.clone().multiplyScalar(0.68) : null;
    const glow = base ? base.clone().lerp(new THREE.Color(0xffffff), 0.35) : null;
    const soft = base ? base.clone().lerp(new THREE.Color(0xf2f9ff), 0.52) : null;

    const accentNames = new Set(["teamaccent", "team_accent", "deepred", "deep_red", "rosemask", "rose_mask", "emerald", "lavaorange", "lava_orange"]);
    const glowNames = new Set(["teamglow", "team_glow", "neoncyan", "neon_cyan", "neonmagenta", "neon_magenta"]);
    const softNames = new Set(["iceblue", "ice_blue", "crystal"]);

    rootObj.traverse((node) => {
      if (!node.isMesh || !node.material) return;
      const mats = Array.isArray(node.material) ? node.material : [node.material];
      mats.forEach((mat) => {
        if (!mat || !mat.color) return;
        const mname = (mat.name || "").trim().toLowerCase();
        if (!mat.userData.__origColor) {
          mat.userData.__origColor = mat.color.clone();
          mat.userData.__origEmissive = mat.emissive ? mat.emissive.clone() : null;
          mat.userData.__origEmissiveInt = mat.emissiveIntensity ?? 1.0;
        }
        if (!base) {
          mat.color.copy(mat.userData.__origColor);
          if (mat.emissive && mat.userData.__origEmissive) {
            mat.emissive.copy(mat.userData.__origEmissive);
            mat.emissiveIntensity = mat.userData.__origEmissiveInt;
          }
          return;
        }
        if (mname === "teamprimary" || mname === "team_primary") {
          mat.color.copy(base);
        } else if (accentNames.has(mname)) {
          mat.color.copy(accent);
        } else if (glowNames.has(mname)) {
          mat.color.copy(glow);
          if (mat.emissive) {
            mat.emissive.copy(glow);
            mat.emissiveIntensity = 1.1;
          }
        } else if (softNames.has(mname)) {
          mat.color.copy(soft);
          if (mat.emissive) {
            mat.emissive.copy(soft);
            mat.emissiveIntensity = 0.3;
          }
        }
      });
    });
  }

  setTeamTint(teamKey) {
    this.activeTeam = teamKey || "neutral";
    const cfg = TEAM_COLORS[this.activeTeam] || TEAM_COLORS.neutral;
    this.padMat.color.setHex(cfg.pad);
    this.rimMat.color.setHex(cfg.rim);
    this.rimMat.emissive.setHex(cfg.rim);
    this._applyTeamToModel(this.activeRoot, this.activeTeam);
  }

  setRulerVisible(v) {
    this.rulerGroup.visible = v;
  }

  setBBoxVisible(v) {
    this.showBBox = v;
    this.refreshBBox();
  }

  refreshBBox() {
    if (this.bboxHelper) {
      this.scene.remove(this.bboxHelper);
      this.bboxHelper = null;
    }
    if (this.showBBox && this.activeRoot) {
      this.bboxHelper = new THREE.BoxHelper(this.activeRoot, 0xfbbf24);
      this.scene.add(this.bboxHelper);
    }
  }

  setWireframe(v) {
    this.wireframe = v;
    const apply = (obj) => {
      obj?.traverse((n) => {
        if (n.isMesh && n.material) {
          const mats = Array.isArray(n.material) ? n.material : [n.material];
          mats.forEach((m) => (m.wireframe = v));
        }
      });
    };
    apply(this.activeRoot);
    apply(this.compareGroup);
  }

  setAutoRotate(v) {
    this.autoRotate = v;
  }

  resetCamera() {
    this.camera.position.set(1.9, 1.65, 2.6);
    this.controls.target.set(0, 0.68, 0);
    this.controls.update();
  }
}
