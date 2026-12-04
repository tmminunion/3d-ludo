const LIVE_DLC_BASE = "https://thecuptip.nufat.id";
const ADMIN_KEY_SESSION_STORAGE = "ludo_studio_dlc_admin_key_v1";

function sanitizeId(raw) {
  return String(raw || "")
    .trim()
    .toLowerCase()
    .replace(/[^a-z0-9_]+/g, "_")
    .replace(/^_+|_+$/g, "");
}

async function computeSha256Hex(arrayBuffer) {
  if (globalThis.crypto?.subtle) {
    const digest = await globalThis.crypto.subtle.digest("SHA-256", arrayBuffer);
    return Array.from(new Uint8Array(digest))
      .map((b) => b.toString(16).padStart(2, "0"))
      .join("");
  }
  return "";
}

async function fetchLiveCatalog(studio) {
  const url = studio.localServer?.ok ? "/api/dlc-list" : `${LIVE_DLC_BASE}/api/dlc?game=ludo3d`;
  try {
    const res = await fetch(url, { cache: "no-store" });
    if (!res.ok) return [];
    const data = await res.json();
    return Array.isArray(data?.packages) ? data.packages : [];
  } catch {
    return [];
  }
}

function injectStyles() {
  if (document.getElementById("dlc-pub-style")) return;
  const st = document.createElement("style");
  st.id = "dlc-pub-style";
  st.textContent = `
    .dlc-modal-backdrop {
      position: fixed;
      inset: 0;
      z-index: 9000;
      background: rgba(5, 9, 18, 0.78);
      backdrop-filter: blur(8px);
      display: grid;
      place-items: center;
      padding: 16px;
    }
    .dlc-modal {
      width: 100%;
      max-width: 460px;
      max-height: 90vh;
      overflow-y: auto;
      background: #10182b;
      border: 1px solid #2a3a5e;
      border-radius: 16px;
      padding: 18px;
      color: #f1f5f9;
      box-shadow: 0 24px 60px rgba(0,0,0,0.65);
      display: flex;
      flex-direction: column;
      gap: 11px;
    }
    .dlc-modal-head {
      display: flex;
      justify-content: space-between;
      align-items: center;
      gap: 8px;
    }
    .dlc-modal-head h3 {
      margin: 0;
      font-size: 16px;
    }
    .dlc-status-banner {
      font-size: 12px;
      padding: 8px 10px;
      border-radius: 10px;
      line-height: 1.4;
      background: #0b1222;
      border: 1px solid #263556;
      color: #cbd5e1;
    }
    .dlc-status-banner.ok {
      border-color: rgba(34, 197, 94, 0.45);
      background: rgba(34, 197, 94, 0.12);
      color: #bbf7d0;
    }
    .dlc-status-banner.warn {
      border-color: rgba(245, 158, 11, 0.45);
      background: rgba(245, 158, 11, 0.12);
      color: #fde68a;
    }
    .dlc-grid-2 {
      display: grid;
      grid-template-columns: 1fr 1fr;
      gap: 8px;
    }
    .dlc-result-box {
      font-size: 12px;
      padding: 10px;
      border-radius: 10px;
      background: #091020;
      border: 1px solid #263556;
      word-break: break-all;
      line-height: 1.45;
    }
    .dlc-result-box.err {
      border-color: rgba(239, 68, 68, 0.5);
      color: #fca5a5;
    }
    .dlc-result-box.ok {
      border-color: rgba(34, 197, 94, 0.5);
      color: #86efac;
    }
  `;
  document.head.appendChild(st);
}

/**
 * Opens the "Publish ke Server DLC" modal for a Ludo board (.json) or 3D Pawn (.glb).
 */
export async function openPublishModal(studio, opts) {
  injectStyles();
  const isLocal = Boolean(studio.localServer?.ok);
  const localDlcReady = Boolean(studio.localServer?.dlc_ready);
  const kind = opts.kind === "pawn" ? "pawn" : "ludo";
  const kindLabel = kind === "ludo" ? "Papan 3D Ludo (.json)" : "Pion 3D (.glb)";

  const defaultId = sanitizeId(opts.defaultId || (kind === "ludo" ? "papan_baru" : "pion_baru")) || "dlc_baru";
  const defaultTitle = String(opts.defaultTitle || defaultId.replace(/_/g, " ")).trim();
  const defaultDesc = String(opts.defaultDescription || "").trim();

  const backdrop = document.createElement("div");
  backdrop.className = "dlc-modal-backdrop";

  const savedKey = sessionStorage.getItem(ADMIN_KEY_SESSION_STORAGE) || "";

  backdrop.innerHTML = `
    <div class="dlc-modal" role="dialog" aria-modal="true">
      <div class="dlc-modal-head">
        <h3>Publish ke Server DLC</h3>
        <button id="dlc-close" class="btn btn-secondary btn-sm" type="button">Tutup</button>
      </div>

      <div id="dlc-mode-banner" class="dlc-status-banner ${isLocal && localDlcReady ? "ok" : "warn"}">
        ${
          isLocal && localDlcReady
            ? `✓ <strong>Mode Termux Lokal Aktif</strong> — 1-Klik langsung simpan ke repo, push ke GitHub, dan daftarkan ke server DLC game <strong>3D Ludo</strong>.`
            : isLocal
            ? `⚠ Server Termux aktif, tapi <code>THECUPTIP_ADMIN_KEY</code> belum diset. Masukkan Admin Key di bawah.`
            : `ℹ <strong>Mode GitHub Pages (Statis)</strong> — Download file &amp; hitung SHA-256 otomatis, atau isi URL publik + Admin Key untuk langsung register ke server DLC. Untuk 1-klik otomatis, buka Studio di Termux (<code>http://localhost:8080/web-studio/</code>).`
        }
      </div>

      <div class="dlc-grid-2">
        <div class="field-row">
          <label>Jenis DLC</label>
          <input class="input" value="${kindLabel}" disabled />
        </div>
        <div class="field-row">
          <label>Versi <span id="dlc-ver-hint" style="color:#94a3b8">(memeriksa...)</span></label>
          <input id="dlc-version" class="input" type="number" min="1" step="1" value="1" />
        </div>
      </div>

      <div class="dlc-grid-2">
        <div class="field-row">
          <label>ID Paket (slug)</label>
          <input id="dlc-id" class="input" value="${defaultId}" placeholder="pulau_senja" />
        </div>
        <div class="field-row">
          <label>Judul di Game</label>
          <input id="dlc-title" class="input" value="${defaultTitle}" placeholder="Pulau Senja" />
        </div>
      </div>

      <div class="dlc-grid-2">
        <div class="field-row">
          <label>Mode Unlock</label>
          <select id="dlc-unlock" class="select">
            <option value="free">Gratis (Free)</option>
            <option value="shop">Toko VP (Shop)</option>
            <option value="mission">Hadiah Misi</option>
            <option value="battlepass">Battle Pass</option>
          </select>
        </div>
        <div class="field-row" id="dlc-cost-wrap" style="opacity:0.45">
          <label>Harga VP</label>
          <input id="dlc-cost" class="input" type="number" min="0" step="50" value="0" disabled />
        </div>
      </div>

      <div class="field-row">
        <label>Deskripsi Singkat</label>
        <input id="dlc-desc" class="input" value="${defaultDesc}" placeholder="Opsional — tampil di katalog DLC dalam game" />
      </div>

      <label style="display:flex;align-items:center;gap:8px;font-size:12px;color:#cbd5e1;cursor:pointer">
        <input id="dlc-required" type="checkbox" />
        Wajib unduh otomatis saat game dibuka (required)
      </label>

      ${
        !isLocal
          ? `
        <div class="field-row">
          <label>URL Publik File (raw GitHub / Drive Proxy)</label>
          <input id="dlc-public-url" class="input" placeholder="https://raw.githubusercontent.com/tmminunion/3d-ludo/main/dlc/${kind === "ludo" ? "ludo" : "pawns"}/${defaultId}.${kind === "ludo" ? "json" : "glb"}" />
        </div>
      `
          : ""
      }

      ${
        !isLocal || !localDlcReady
          ? `
        <div class="field-row">
          <label>Admin Key Server DLC (disimpan di sesi browser saja)</label>
          <input id="dlc-admin-key" class="input" type="password" value="${savedKey}" placeholder="Masukkan Admin Key" />
        </div>
      `
          : ""
      }

      <div class="row" style="margin-top:4px">
        ${
          isLocal
            ? `<button id="dlc-btn-publish" class="btn btn-primary btn-block" type="button">Publish ke Game Sekarang</button>`
            : `
              <button id="dlc-btn-download-hash" class="btn btn-secondary" type="button" style="flex:1">Download + SHA-256</button>
              <button id="dlc-btn-remote-upsert" class="btn btn-primary" type="button" style="flex:1">Register ke Server DLC</button>
            `
        }
      </div>

      <div id="dlc-result" class="dlc-result-box hidden"></div>
    </div>
  `;

  document.body.appendChild(backdrop);

  const idInput = backdrop.querySelector("#dlc-id");
  const titleInput = backdrop.querySelector("#dlc-title");
  const verInput = backdrop.querySelector("#dlc-version");
  const verHint = backdrop.querySelector("#dlc-ver-hint");
  const unlockSel = backdrop.querySelector("#dlc-unlock");
  const costWrap = backdrop.querySelector("#dlc-cost-wrap");
  const costInput = backdrop.querySelector("#dlc-cost");
  const descInput = backdrop.querySelector("#dlc-desc");
  const reqCheck = backdrop.querySelector("#dlc-required");
  const resultBox = backdrop.querySelector("#dlc-result");

  let liveCatalog = [];

  function syncVersionHint() {
    const slug = sanitizeId(idInput.value);
    const existing = liveCatalog.find((p) => p.id === slug);
    if (existing) {
      const nextVer = Number(existing.version || 1) + 1;
      verInput.value = String(nextVer);
      verHint.textContent = `(update v${existing.version} → v${nextVer})`;
      verHint.style.color = "#38bdf8";
      if (!descInput.value && existing.description) descInput.value = existing.description;
    } else {
      verHint.textContent = "(DLC baru v1)";
      verHint.style.color = "#86efac";
    }
  }

  fetchLiveCatalog(studio).then((pkgs) => {
    liveCatalog = pkgs;
    syncVersionHint();
  });

  idInput.addEventListener("input", syncVersionHint);

  unlockSel.addEventListener("change", () => {
    const isShop = unlockSel.value === "shop";
    costInput.disabled = !isShop;
    costWrap.style.opacity = isShop ? "1" : "0.45";
    if (isShop && Number(costInput.value) === 0) costInput.value = "250";
  });

  const close = () => backdrop.remove();
  backdrop.querySelector("#dlc-close").addEventListener("click", close);
  backdrop.addEventListener("click", (e) => {
    if (e.target === backdrop) close();
  });

  function showResult(ok, html) {
    resultBox.classList.remove("hidden", "ok", "err");
    resultBox.classList.add(ok ? "ok" : "err");
    resultBox.innerHTML = html;
  }

  // Local Termux 1-click publish
  const pubBtn = backdrop.querySelector("#dlc-btn-publish");
  if (pubBtn) {
    pubBtn.addEventListener("click", async () => {
      const slug = sanitizeId(idInput.value);
      if (!slug || slug.length < 2) {
        return showResult(false, "ID Paket harus minimal 2 karakter (huruf kecil, angka, atau underscore).");
      }
      const title = titleInput.value.trim() || slug;
      const version = Math.max(1, parseInt(verInput.value, 10) || 1);
      const unlock_type = unlockSel.value;
      const cost_vp = unlock_type === "shop" ? Math.max(0, parseInt(costInput.value, 10) || 0) : 0;
      const description = descInput.value.trim();
      const required = reqCheck.checked;
      const adminKeyEl = backdrop.querySelector("#dlc-admin-key");
      const admin_key = adminKeyEl ? adminKeyEl.value.trim() : "";
      if (admin_key) sessionStorage.setItem(ADMIN_KEY_SESSION_STORAGE, admin_key);

      pubBtn.disabled = true;
      pubBtn.textContent = "Menyimpan, Push GitHub & Publish...";
      showResult(true, "Memproses file dan mengirim ke server DLC 3D Ludo...");

      try {
        const payload = await opts.getPayload(slug, title);
        let res;
        if (kind === "ludo") {
          res = await studio.io.saveToRepo("/api/publish-dlc", {
            kind: "ludo",
            id: slug,
            title,
            description,
            version,
            unlock_type,
            cost_vp,
            required,
            active: true,
            admin_key,
            data: payload.jsonObj,
          });
        } else {
          const fd = new FormData();
          fd.append("kind", "pawn");
          fd.append("id", slug);
          fd.append("title", title);
          fd.append("description", description);
          fd.append("version", String(version));
          fd.append("unlock_type", unlock_type);
          fd.append("cost_vp", String(cost_vp));
          fd.append("required", required ? "true" : "false");
          fd.append("active", "true");
          if (admin_key) fd.append("admin_key", admin_key);
          fd.append("file", payload.blob, `${slug}.glb`);
          res = await studio.io.saveToRepo("/api/publish-dlc", fd);
        }

        studio.toast(`DLC "${res.title}" v${res.version} LIVE di game!`);
        showResult(
          true,
          `<strong>✓ Berhasil Publish ke Game!</strong><br>` +
            `ID: <code>${res.id}</code> • Versi: <strong>v${res.version}</strong> • Ukuran: ${res.size_kb} KB<br>` +
            `URL: <a href="${res.url}" target="_blank" style="color:#93c5fd">${res.url}</a><br>` +
            `SHA-256: <code>${res.sha256.slice(0, 16)}…</code><br>` +
            `Buka ulang game <strong>3D Ludo</strong> di HP — update otomatis muncul di katalog DLC.`
        );
      } catch (err) {
        showResult(false, `Gagal publish: ${err.message || err}`);
      } finally {
        pubBtn.disabled = false;
        pubBtn.textContent = "Publish ke Game Sekarang";
      }
    });
  }

  // Static GitHub Pages fallback: Download + SHA-256
  let lastComputed = null;
  const dlHashBtn = backdrop.querySelector("#dlc-btn-download-hash");
  if (dlHashBtn) {
    dlHashBtn.addEventListener("click", async () => {
      const slug = sanitizeId(idInput.value);
      if (!slug || slug.length < 2) return showResult(false, "ID Paket minimal 2 karakter.");
      const title = titleInput.value.trim() || slug;
      try {
        const payload = await opts.getPayload(slug, title);
        let blob;
        let fname;
        if (kind === "ludo") {
          const dataObj = { ...payload.jsonObj, id: slug, title };
          const res = studio.io.exportJSON(dataObj, `${slug}.json`);
          blob = res.blob;
          fname = res.filename;
        } else {
          blob = payload.blob;
          fname = `${slug}.glb`;
          const u = URL.createObjectURL(blob);
          const a = document.createElement("a");
          a.href = u;
          a.download = fname;
          document.body.appendChild(a);
          a.click();
          a.remove();
          setTimeout(() => URL.revokeObjectURL(u), 1500);
        }
        const buf = await blob.arrayBuffer();
        const sha256 = await computeSha256Hex(buf);
        lastComputed = { sha256, size_bytes: buf.byteLength };
        showResult(
          true,
          `✓ File <code>${fname}</code> diunduh (${(buf.byteLength / 1024).toFixed(1)} KB).<br>` +
            `SHA-256: <code>${sha256}</code><br>` +
            `Upload file ke repo/Drive, lalu tempel URL publik di atas &amp; klik <strong>Register ke Server DLC</strong>.`
        );
      } catch (err) {
        showResult(false, `Gagal export: ${err.message || err}`);
      }
    });
  }

  // Static GitHub Pages fallback: Direct upsert to server DLC
  const remoteBtn = backdrop.querySelector("#dlc-btn-remote-upsert");
  if (remoteBtn) {
    remoteBtn.addEventListener("click", async () => {
      const slug = sanitizeId(idInput.value);
      if (!slug || slug.length < 2) return showResult(false, "ID Paket minimal 2 karakter.");
      const title = titleInput.value.trim() || slug;
      const version = Math.max(1, parseInt(verInput.value, 10) || 1);
      const unlock_type = unlockSel.value;
      const cost_vp = unlock_type === "shop" ? Math.max(0, parseInt(costInput.value, 10) || 0) : 0;
      const description = descInput.value.trim();
      const required = reqCheck.checked;
      const publicUrl = (backdrop.querySelector("#dlc-public-url")?.value || "").trim();
      const adminKey = (backdrop.querySelector("#dlc-admin-key")?.value || "").trim();

      if (!publicUrl.startsWith("http")) {
        return showResult(false, "Isi URL Publik file terlebih dahulu (misal raw.githubusercontent.com/...).");
      }
      if (!adminKey) {
        return showResult(false, "Masukkan Admin Key Server DLC terlebih dahulu.");
      }
      sessionStorage.setItem(ADMIN_KEY_SESSION_STORAGE, adminKey);

      remoteBtn.disabled = true;
      remoteBtn.textContent = "Mendaftarkan...";
      try {
        const res = await fetch(`${LIVE_DLC_BASE}/api/dlc`, {
          method: "POST",
          headers: {
            "Content-Type": "application/json",
            "X-Admin-Key": adminKey,
          },
          body: JSON.stringify({
            action: "upsert",
            id: slug,
            title,
            description: description || `DLC ${kind} ${title}`,
            kind,
            version,
            url: publicUrl,
            sha256: lastComputed?.sha256 || undefined,
            size_bytes: lastComputed?.size_bytes || undefined,
            required: required ? 1 : 0,
            active: 1,
            unlock_type,
            cost_vp,
            target_games: "ludo3d",
          }),
        });
        const text = await res.text();
        if (!res.ok) throw new Error(`HTTP ${res.status}: ${text.slice(0, 200)}`);
        studio.toast(`DLC "${title}" v${version} terdaftar di server!`);
        showResult(true, `<strong>✓ Terdaftar di Server DLC!</strong><br>ID: <code>${slug}</code> • Versi: <strong>v${version}</strong>`);
      } catch (err) {
        showResult(false, `Gagal register: ${err.message || err}`);
      } finally {
        remoteBtn.disabled = false;
        remoteBtn.textContent = "Register ke Server DLC";
      }
    });
  }
}
