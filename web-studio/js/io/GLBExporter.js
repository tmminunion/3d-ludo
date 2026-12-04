import { GLTFExporter } from "three/addons/exporters/GLTFExporter.js";

const exporter = new GLTFExporter();

function triggerDownload(blob, filename) {
  const url = URL.createObjectURL(blob);
  const a = document.createElement("a");
  a.href = url;
  a.download = filename;
  document.body.appendChild(a);
  a.click();
  a.remove();
  setTimeout(() => URL.revokeObjectURL(url), 1500);
}

export function buildGLBBlob(rootObj, filename = "custom_pawn.glb") {
  return new Promise((resolve, reject) => {
    if (!rootObj) {
      reject(new Error("Tidak ada model aktif untuk di-export."));
      return;
    }
    const prevRotY = rootObj.rotation.y;
    rootObj.rotation.y = 0;
    rootObj.updateMatrixWorld(true);

    exporter.parse(
      rootObj,
      (result) => {
        rootObj.rotation.y = prevRotY;
        const blob = new Blob([result], { type: "model/gltf-binary" });
        const safeName = filename.endsWith(".glb") ? filename : `${filename}.glb`;
        resolve({ filename: safeName, size_kb: Number((blob.size / 1024).toFixed(1)), blob });
      },
      (err) => {
        rootObj.rotation.y = prevRotY;
        reject(err);
      },
      { binary: true }
    );
  });
}

export async function exportGLB(rootObj, filename = "custom_pawn.glb") {
  const res = await buildGLBBlob(rootObj, filename);
  triggerDownload(res.blob, res.filename);
  return res;
}

export function exportJSON(dataObj, filename = "export.json") {
  const blob = new Blob([JSON.stringify(dataObj, null, 2)], { type: "application/json" });
  const safeName = filename.endsWith(".json") ? filename : `${filename}.json`;
  triggerDownload(blob, safeName);
  return { filename: safeName, blob };
}

/**
 * Optional local Termux Save & DLC Publish API hook (tools/studio_server.py).
 * Returns null if running in static/GitHub Pages mode.
 */
export async function checkLocalServer() {
  const host = typeof location !== "undefined" ? location.hostname : "";
  if (host !== "localhost" && host !== "127.0.0.1" && host !== "::1") {
    return null;
  }
  try {
    const res = await fetch("/api/health", { method: "GET" });
    if (!res.ok) return null;
    return await res.json();
  } catch {
    return null;
  }
}

export async function saveToRepo(endpoint, payload) {
  const isFormData = payload instanceof FormData;
  const res = await fetch(endpoint, {
    method: "POST",
    headers: isFormData ? undefined : { "Content-Type": "application/json" },
    body: isFormData ? payload : JSON.stringify(payload),
  });
  let data = null;
  try {
    data = await res.json();
  } catch {
    // ignore
  }
  if (!res.ok) {
    throw new Error(data?.error || `Save API gagal (${res.status})`);
  }
  return data;
}
