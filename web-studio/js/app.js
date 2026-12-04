import { initPinGate } from "./core/PinGate.js";
import { SceneEngine } from "./core/SceneEngine.js";
import * as GLBImporter from "./io/GLBImporter.js";
import * as GLBExporter from "./io/GLBExporter.js";
import { openPublishModal } from "./io/DlcPublisher.js";
import { register as registerInspector } from "./modules/InspectorModule.js";
import { register as registerMaterial } from "./modules/MaterialManagerModule.js";
import { register as registerDLC } from "./modules/DLCViewerModule.js";

const tabBarEl = document.getElementById("tab-bar");
const leftPanelEl = document.getElementById("left-panel");
const rightPanelEl = document.getElementById("right-panel");
const statusPillEl = document.getElementById("studio-status");
const hudTitleEl = document.getElementById("active-model-title");
const hudSubEl = document.getElementById("active-model-meta");
const toastEl = document.getElementById("toast");

const engine = new SceneEngine(document.getElementById("viewport-canvas"));
const tabs = new Map();
let activeTabId = null;
let toastTimer = null;

function toast(msg) {
  toastEl.textContent = msg;
  toastEl.classList.remove("hidden");
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => toastEl.classList.add("hidden"), 2600);
}

function setHUD(title, sub) {
  hudTitleEl.textContent = title;
  hudSubEl.textContent = sub;
}

function activateTab(tabId) {
  if (!tabs.has(tabId)) return;
  if (activeTabId && tabs.has(activeTabId)) {
    tabs.get(activeTabId).onDeactivate?.(studio);
  }
  activeTabId = tabId;
  tabBarEl.querySelectorAll(".tab-btn").forEach((b) => {
    b.classList.toggle("active", b.dataset.tab === tabId);
  });

  leftPanelEl.innerHTML = "";
  rightPanelEl.innerHTML = "";
  const mod = tabs.get(tabId);
  mod.mount(leftPanelEl, rightPanelEl, studio);
  mod.onActivate?.(studio);
  engine.emit("tab:changed", { tabId });
}

function registerTab(def) {
  tabs.set(def.id, def);
  const btn = document.createElement("button");
  btn.type = "button";
  btn.className = "tab-btn";
  btn.dataset.tab = def.id;
  btn.textContent = def.label;
  btn.addEventListener("click", () => activateTab(def.id));
  tabBarEl.appendChild(btn);
}

const studio = {
  manifest: null,
  localServer: null,
  engine,
  io: {
    loadGLBFromURL: GLBImporter.loadGLBFromURL,
    importFromFile: GLBImporter.importFromFile,
    autoNormalize: GLBImporter.autoNormalize,
    computeMetrics: GLBImporter.computeMetrics,
    buildGLBBlob: GLBExporter.buildGLBBlob,
    exportGLB: GLBExporter.exportGLB,
    exportJSON: GLBExporter.exportJSON,
    saveToRepo: GLBExporter.saveToRepo,
  },
  publishDLC(opts) {
    return openPublishModal(studio, opts);
  },
  registerTab,
  activateTab,
  setHUD,
  toast,
};

window.LudoStudio = studio;

engine.on("model:loaded", ({ meta }) => {
  const m = meta?.metrics;
  const sub = m
    ? `H=${m.bbox.h} • W=${m.bbox.w} • Ymin=${m.bbox.ymin} • ${m.triangles} tris`
    : meta?.source || "";
  setHUD(meta?.name || "Model 3D", sub);
});

// Wire viewport HUD controls
function wireToggle(id, initial, onChange) {
  const el = document.getElementById(id);
  let state = initial;
  el.classList.toggle("active", state);
  el.addEventListener("click", () => {
    state = !state;
    el.classList.toggle("active", state);
    onChange(state);
  });
}

wireToggle("toggle-ruler", true, (v) => engine.setRulerVisible(v));
wireToggle("toggle-bbox", false, (v) => engine.setBBoxVisible(v));
wireToggle("toggle-wire", false, (v) => engine.setWireframe(v));
wireToggle("toggle-rotate", true, (v) => engine.setAutoRotate(v));
document.getElementById("btn-reset-cam").addEventListener("click", () => engine.resetCamera());

const workspaceEl = document.querySelector(".workspace");
document.querySelectorAll("#mobile-pane-bar .pane-btn").forEach((btn) => {
  btn.addEventListener("click", () => {
    document.querySelectorAll("#mobile-pane-bar .pane-btn").forEach((b) => b.classList.remove("active"));
    btn.classList.add("active");
    if (workspaceEl) workspaceEl.dataset.mobilePane = btn.dataset.pane;
  });
});

document.querySelectorAll(".swatch").forEach((sw) => {
  sw.addEventListener("click", () => {
    document.querySelectorAll(".swatch").forEach((s) => s.classList.remove("active"));
    sw.classList.add("active");
    engine.setTeamTint(sw.dataset.team);
  });
});

// Blender .glb import (file button + drag-and-drop)
async function handleGLBFile(file) {
  if (!file) return;
  try {
    const { root, metrics, fileInfo } = await GLBImporter.importFromFile(file);
    engine.setActiveRoot(root, {
      id: file.name.replace(/\.(glb|gltf)$/i, ""),
      name: `${file.name} (Blender Import)`,
      source: "import",
      metrics,
      fileInfo,
    });
    toast(`Berhasil import ${file.name} (${fileInfo.size_kb} KB)`);
    activateTab("material");
  } catch (err) {
    toast(`Gagal import ${file.name}: ${err.message || err}`);
  }
}

document.getElementById("glb-file-input").addEventListener("change", (e) => {
  handleGLBFile(e.target.files?.[0]);
  e.target.value = "";
});

const dropZone = document.getElementById("drop-zone");
const dropOverlay = document.getElementById("drop-overlay");
["dragenter", "dragover"].forEach((ev) => {
  dropZone.addEventListener(ev, (e) => {
    e.preventDefault();
    dropOverlay.classList.remove("hidden");
  });
});
["dragleave", "drop"].forEach((ev) => {
  dropZone.addEventListener(ev, (e) => {
    e.preventDefault();
    dropOverlay.classList.add("hidden");
  });
});
dropZone.addEventListener("drop", (e) => {
  const file = e.dataTransfer?.files?.[0];
  if (file) handleGLBFile(file);
});

// Export .glb button
document.getElementById("btn-export-glb").addEventListener("click", async () => {
  const root = engine.getActiveRoot();
  if (!root) return toast("Belum ada model aktif untuk di-export");
  const name = `${engine.activeMeta?.id || "custom_pawn"}.glb`;
  try {
    const res = await GLBExporter.exportGLB(root, name);
    toast(`Export berhasil: ${res.filename} (${res.size_kb} KB)`);
  } catch (err) {
    toast(`Export gagal: ${err.message || err}`);
  }
});

// Load optional Fase 4-5 plugin modules seamlessly if present
async function loadOptionalExtensions() {
  const optionalModules = [
    "./modules/AccessoryEditorModule.js",
    "./modules/MapEditorModule.js",
  ];
  for (const path of optionalModules) {
    try {
      const mod = await import(path);
      if (typeof mod.register === "function") {
        mod.register(studio);
      }
    } catch {
      // Module belum dibuat oleh agen Fase 4-5; abaikan dengan aman
    }
  }
}

async function boot() {
  try {
    const res = await fetch("data/manifest.json", { cache: "no-store" });
    if (res.ok) {
      studio.manifest = await res.json();
      const s = studio.manifest.summary || {};
      statusPillEl.textContent = `${s.total_pawns ?? 0} Pion • ${s.total_glb_mb ?? 0} MB`;
    } else {
      throw new Error("manifest.json belum tersedia");
    }
  } catch {
    studio.manifest = { summary: {}, pawns: [], dlc: [], avatars: [] };
    statusPillEl.textContent = "Mode Import (jalankan export_studio_manifest.py)";
  }

  studio.localServer = await GLBExporter.checkLocalServer();
  if (studio.localServer?.ok) {
    statusPillEl.textContent += studio.localServer.dlc_ready ? " • Local & DLC API ON" : " • Local Save API ON";
  }

  registerInspector(studio);
  registerMaterial(studio);
  registerDLC(studio);
  await loadOptionalExtensions();

  activateTab("inspector");
}

initPinGate(boot);
