const LIVE_DLC_API = "https://thecuptip.nufat.id/api/dlc?game=ludo3d";

export function register(studio) {
  studio.registerTab({
    id: "dlc",
    label: "DLC & Audit",
    mount(leftEl, rightEl) {
      const manifest = studio.manifest || { summary: {}, dlc: [], avatars: [], pawns: [] };
      const s = manifest.summary || {};
      const dlcs = manifest.dlc || [];
      const avatars = manifest.avatars || [];

      leftEl.innerHTML = `
        <div class="card">
          <div class="row-between">
            <h3 style="margin:0">DLC Live Server (ludo3d)</h3>
            <button id="btn-dlc-refresh" class="btn btn-secondary btn-sm" type="button">Refresh</button>
          </div>
          <div id="live-dlc-list" class="pawn-list">
            <div class="pawn-sub">Memuat katalog DLC live...</div>
          </div>
        </div>
        <div class="card">
          <h3>Papan Built-in &amp; Lokal (${dlcs.length})</h3>
          <div id="dlc-list" class="pawn-list"></div>
        </div>
        <div class="card">
          <h3>Galeri Avatar (${avatars.length})</h3>
          <div id="avatar-grid" class="avatar-grid"></div>
        </div>
      `;

      const liveList = leftEl.querySelector("#live-dlc-list");

      function loadLiveDlc() {
        liveList.innerHTML = `<div class="pawn-sub">Memuat katalog DLC live...</div>`;
        const endpoint = studio.localServer?.ok ? "/api/dlc-list" : LIVE_DLC_API;
        fetch(endpoint, { cache: "no-store" })
          .then((r) => (r.ok ? r.json() : Promise.reject(new Error(`HTTP ${r.status}`))))
          .then((data) => {
            const pkgs = Array.isArray(data?.packages) ? data.packages : [];
            liveList.innerHTML = "";
            if (pkgs.length === 0) {
              liveList.innerHTML = `<div class="pawn-sub">Belum ada paket DLC live aktif untuk ludo3d.</div>`;
              return;
            }
            pkgs.forEach((pkg) => {
              const row = document.createElement("div");
              row.className = "pawn-item";
              row.style.gridTemplateColumns = "44px 1fr auto";
              const kb = pkg.size_bytes ? `${(pkg.size_bytes / 1024).toFixed(1)} KB` : "-";
              const ver = `v${pkg.version || 1}`;
              const thumb = pkg.thumb_url
                ? `<img class="pawn-thumb" src="${pkg.thumb_url}" alt="${pkg.title}" loading="lazy" />`
                : `<div class="pawn-thumb" style="display:grid;place-items:center;font-size:10px;color:var(--muted)">${pkg.kind}</div>`;
              row.innerHTML = `
                ${thumb}
                <div>
                  <div class="pawn-name">${pkg.title || pkg.id}</div>
                  <div class="pawn-sub">${pkg.kind} • ${ver} • ${kb} • ${pkg.unlock_type || "free"}</div>
                </div>
                <span class="badge ${pkg.kind === "pawn" ? "badge-EPIC" : "badge-RARE"}">${String(pkg.kind || "dlc").toUpperCase()}</span>
              `;
              if (pkg.kind === "pawn" && pkg.url) {
                row.style.cursor = "pointer";
                row.title = "Klik untuk preview pion 3D (.glb)";
                row.addEventListener("click", async () => {
                  try {
                    studio.toast(`Memuat DLC ${pkg.title}...`);
                    const { root, metrics } = await studio.io.loadGLBFromURL(pkg.url);
                    studio.engine.setActiveRoot(root, { id: pkg.id, name: pkg.title || pkg.id, source: "dlc_live", metrics });
                  } catch (err) {
                    studio.toast(`Gagal preview DLC: ${err.message || err}`);
                  }
                });
              }
              liveList.appendChild(row);
            });
          })
          .catch(() => {
            liveList.innerHTML = `<div class="pawn-sub">Tidak dapat memuat katalog DLC live (offline/CORS).</div>`;
          });
      }

      leftEl.querySelector("#btn-dlc-refresh").addEventListener("click", loadLiveDlc);
      loadLiveDlc();

      const dlcList = leftEl.querySelector("#dlc-list");
      if (dlcs.length === 0) {
        dlcList.innerHTML = `<div class="pawn-sub">Belum ada manifest board lokal.</div>`;
      } else {
        dlcs.forEach((d) => {
          const row = document.createElement("div");
          row.className = "pawn-item";
          row.style.gridTemplateColumns = "1fr auto";
          row.innerHTML = `
            <div>
              <div class="pawn-name">${d.name}</div>
              <div class="pawn-sub">${d.category} • ${d.source_file}</div>
            </div>
            <span class="badge badge-RARE">${d.status}</span>
          `;
          if (d.glb_url) {
            row.addEventListener("click", async () => {
              try {
                const { root, metrics } = await studio.io.loadGLBFromURL(d.glb_url);
                studio.engine.setActiveRoot(root, { id: d.id, name: d.name, source: "dlc", metrics });
              } catch (err) {
                studio.toast(`Gagal preview DLC: ${err.message || err}`);
              }
            });
          }
          dlcList.appendChild(row);
        });
      }

      const avGrid = leftEl.querySelector("#avatar-grid");
      avatars.forEach((av) => {
        const tile = document.createElement("div");
        tile.className = "avatar-tile";
        tile.title = av.used_by.length ? `Dipakai oleh: ${av.used_by.join(", ")}` : "Belum dipakai pion";
        tile.innerHTML = `
          <img src="${av.url}" alt="${av.filename}" loading="lazy" />
          <span>${av.filename.replace(".png", "")} (${av.used_by.length})</span>
        `;
        avGrid.appendChild(tile);
      });

      const unreg = s.unregistered_glbs || [];
      rightEl.innerHTML = `
        <div class="card">
          <h3>Dashboard Kesehatan Aset</h3>
          <div class="metric-grid">
            <div class="metric-box"><div class="metric-label">Total Pion</div><div class="metric-val">${s.total_pawns ?? 0}</div></div>
            <div class="metric-box"><div class="metric-label">Total .GLB Disk</div><div class="metric-val">${s.total_glbs_on_disk ?? 0}</div></div>
            <div class="metric-box"><div class="metric-label">Ukuran Total</div><div class="metric-val">${s.total_glb_mb ?? 0} MB</div></div>
            <div class="metric-box"><div class="metric-label">Status QA</div><div class="metric-val">${s.qa_ok ?? 0} OK / ${s.qa_warn ?? 0} WARN</div></div>
            <div class="metric-box"><div class="metric-label">Pion Teringan</div><div class="metric-val">${s.lightest_pawn || "-"}</div></div>
            <div class="metric-box"><div class="metric-label">Pion Terberat</div><div class="metric-val">${s.heaviest_pawn || "-"}</div></div>
          </div>
          ${
            unreg.length
              ? `<div class="pawn-sub" style="color:var(--warn)">⚠ ${unreg.length} file .glb belum terdaftar di PawnCatalog.gd:<br>${unreg.join("<br>")}</div>`
              : `<div class="pawn-sub" style="color:var(--ok)">✓ Semua file .glb sinkron dengan PawnCatalog.gd</div>`
          }
        </div>
      `;
    },
  });
}
