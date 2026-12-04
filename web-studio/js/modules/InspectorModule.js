const QA_STORAGE_KEY = "ludo_studio_qa_flags_v1";

function loadQAFlags() {
  try {
    return JSON.parse(localStorage.getItem(QA_STORAGE_KEY) || "{}");
  } catch {
    return {};
  }
}

function saveQAFlags(flags) {
  localStorage.setItem(QA_STORAGE_KEY, JSON.stringify(flags));
}

export function register(studio) {
  let activePawnId = null;
  let searchText = "";
  let rarityFilter = "ALL";
  let qaFilter = "ALL";
  let compareIds = [];
  let qaFlags = loadQAFlags();

  let leftRoot = null;
  let rightRoot = null;

  async function selectPawn(pawn) {
    activePawnId = pawn.id;
    renderList();
    renderInspectorCard(pawn);
    try {
      const { root, metrics } = await studio.io.loadGLBFromURL(pawn.glb_url, {
        scale: pawn.scale || 1.0,
        rotY: pawn.rot_y || 0.0,
      });
      studio.engine.setActiveRoot(root, {
        id: pawn.id,
        name: pawn.name,
        source: "catalog",
        pawn,
        metrics,
      });
      renderInspectorCard(pawn, metrics);
    } catch (err) {
      studio.toast(`Gagal muat ${pawn.name}: ${err.message || err}`);
    }
  }

  async function toggleCompare(pawnId) {
    if (compareIds.includes(pawnId)) {
      compareIds = compareIds.filter((x) => x !== pawnId);
    } else {
      if (compareIds.length >= 4) {
        studio.toast("Maksimal 4 pion untuk mode Compare");
        return;
      }
      compareIds.push(pawnId);
    }
    renderList();
    renderCompareCard();

    if (compareIds.length >= 2) {
      const pawns = (studio.manifest?.pawns || []).filter((p) => compareIds.includes(p.id));
      const loaded = await Promise.all(
        pawns.map((p) =>
          studio.io.loadGLBFromURL(p.glb_url, { scale: p.scale || 1.0, rotY: p.rot_y || 0.0 })
        )
      );
      studio.engine.setCompareModels(loaded.map((l) => l.root));
      studio.setHUD(
        `Mode Compare (${pawns.length} Pion)`,
        pawns.map((p) => p.name).join(" vs ")
      );
    } else {
      studio.engine.exitCompareMode();
      const current = (studio.manifest?.pawns || []).find((p) => p.id === activePawnId);
      if (current) {
        studio.setHUD(current.name, `${current.rarity} • ${current.size_kb} KB • ${current.triangles} tris`);
      }
    }
  }

  function getFilteredPawns() {
    const all = studio.manifest?.pawns || [];
    return all.filter((p) => {
      if (rarityFilter !== "ALL" && p.rarity !== rarityFilter) return false;
      if (qaFilter === "FLAGGED" && !qaFlags[p.id]) return false;
      if ((qaFilter === "OK" || qaFilter === "WARN") && p.qa_status !== qaFilter) return false;
      if (searchText) {
        const q = searchText.toLowerCase();
        if (!p.name.toLowerCase().includes(q) && !p.id.toLowerCase().includes(q)) return false;
      }
      return true;
    });
  }

  function renderList() {
    if (!leftRoot) return;
    const listEl = leftRoot.querySelector("#pawn-list");
    const countEl = leftRoot.querySelector("#pawn-count");
    if (!listEl) return;

    const filtered = getFilteredPawns();
    if (countEl) countEl.textContent = `${filtered.length} / ${(studio.manifest?.pawns || []).length} pion`;

    listEl.innerHTML = "";
    filtered.forEach((p) => {
      const item = document.createElement("div");
      item.className = `pawn-item${p.id === activePawnId ? " active" : ""}`;
      const isPinned = compareIds.includes(p.id);
      const flag = qaFlags[p.id];
      item.innerHTML = `
        <img class="pawn-thumb" src="${p.thumb_url}" alt="${p.name}" loading="lazy" />
        <div style="min-width:0">
          <div class="pawn-name">${p.name} ${flag ? "⚑" : ""}</div>
          <div class="pawn-sub">${p.size_kb} KB • ${p.triangles} tris • H=${p.bbox_effective.h}</div>
        </div>
        <div style="display:flex;flex-direction:column;align-items:flex-end;gap:4px">
          <span class="badge badge-${p.rarity}">${p.rarity}</span>
          <button class="btn btn-secondary btn-sm cmp-btn" type="button" title="Bandingkan">${isPinned ? "✓ Cmp" : "+ Cmp"}</button>
        </div>
      `;
      item.addEventListener("click", (e) => {
        if (e.target.closest(".cmp-btn")) {
          e.stopPropagation();
          toggleCompare(p.id);
          return;
        }
        selectPawn(p);
      });
      listEl.appendChild(item);
    });
  }

  function renderCompareCard() {
    if (!rightRoot) return;
    const box = rightRoot.querySelector("#compare-box");
    if (!box) return;
    if (compareIds.length === 0) {
      box.innerHTML = `<div class="pawn-sub">Klik <strong>+ Cmp</strong> di daftar kiri untuk bandingkan 2–4 pion berdampingan.</div>`;
      return;
    }
    const names = compareIds
      .map((id) => (studio.manifest?.pawns || []).find((p) => p.id === id)?.name || id)
      .join(", ");
    box.innerHTML = `
      <div class="pawn-sub">Terpilih (${compareIds.length}/4): <strong>${names}</strong></div>
      <button id="btn-clear-cmp" class="btn btn-secondary btn-sm" type="button">Keluar Mode Compare</button>
    `;
    box.querySelector("#btn-clear-cmp").addEventListener("click", () => {
      compareIds = [];
      studio.engine.exitCompareMode();
      renderList();
      renderCompareCard();
    });
  }

  function renderInspectorCard(pawn, liveMetrics = null) {
    if (!rightRoot) return;
    const detailEl = rightRoot.querySelector("#pawn-detail");
    if (!detailEl) return;
    if (!pawn) {
      detailEl.innerHTML = `<div class="pawn-sub">Pilih pion dari katalog kiri untuk melihat detail QA.</div>`;
      return;
    }

    const b = liveMetrics?.bbox || pawn.bbox_effective;
    const tris = liveMetrics?.triangles ?? pawn.triangles;
    const flag = qaFlags[pawn.id] || { status: "", note: "" };

    detailEl.innerHTML = `
      <div class="row-between">
        <strong>${pawn.name}</strong>
        <span class="badge badge-${pawn.qa_status}">${pawn.qa_status}</span>
      </div>
      <div class="pawn-sub">${pawn.desc || "-"}</div>
      <div class="metric-grid">
        <div class="metric-box"><div class="metric-label">Tinggi (Target 1.35)</div><div class="metric-val">${b.h}</div></div>
        <div class="metric-box"><div class="metric-label">Pivot Ymin</div><div class="metric-val">${b.ymin}</div></div>
        <div class="metric-box"><div class="metric-label">Lebar × Dalam</div><div class="metric-val">${b.w} × ${b.d}</div></div>
        <div class="metric-box"><div class="metric-label">Ukuran / Tris</div><div class="metric-val">${pawn.size_kb} KB / ${tris}</div></div>
      </div>
      ${
        pawn.qa_notes?.length
          ? `<div class="pawn-sub" style="color:var(--warn)">⚠ ${pawn.qa_notes.join(" • ")}</div>`
          : `<div class="pawn-sub" style="color:var(--ok)">✓ Proporsi &amp; pivot sesuai standar</div>`
      }
      <div class="field-row">
        <label>Status Review QA</label>
        <select id="qa-status-sel" class="select">
          <option value="" ${flag.status === "" ? "selected" : ""}>Belum ditandai</option>
          <option value="APPROVED" ${flag.status === "APPROVED" ? "selected" : ""}>✓ Approved</option>
          <option value="REVISE" ${flag.status === "REVISE" ? "selected" : ""}>✎ Perlu Revisi</option>
          <option value="DELETE" ${flag.status === "DELETE" ? "selected" : ""}>✕ Kandidat Hapus</option>
        </select>
      </div>
      <div class="field-row">
        <label>Catatan QA</label>
        <textarea id="qa-note-txt" rows="2" placeholder="Contoh: proporsi kepala terlalu kecil...">${flag.note || ""}</textarea>
      </div>
      <div class="row">
        <button id="btn-save-qa" class="btn btn-primary btn-sm" type="button" style="flex:1">Simpan Catatan</button>
        <button id="btn-export-qa" class="btn btn-secondary btn-sm" type="button">Export QA JSON</button>
      </div>
    `;

    detailEl.querySelector("#btn-save-qa").addEventListener("click", () => {
      const st = detailEl.querySelector("#qa-status-sel").value;
      const nt = detailEl.querySelector("#qa-note-txt").value.trim();
      if (!st && !nt) {
        delete qaFlags[pawn.id];
      } else {
        qaFlags[pawn.id] = { status: st || "REVISE", note: nt, updated_at: new Date().toISOString() };
      }
      saveQAFlags(qaFlags);
      renderList();
      studio.toast(`Catatan QA untuk ${pawn.name} disimpan`);
    });

    detailEl.querySelector("#btn-export-qa").addEventListener("click", () => {
      studio.io.exportJSON(
        { exported_at: new Date().toISOString(), flags: qaFlags },
        "3d-ludo-qa-review.json"
      );
      studio.toast("Daftar QA diekspor ke JSON");
    });
  }

  studio.registerTab({
    id: "inspector",
    label: "Pion 3D",
    mount(leftEl, rightEl) {
      leftRoot = leftEl;
      rightRoot = rightEl;

      leftEl.innerHTML = `
        <div class="card">
          <div class="row-between">
            <h3>Katalog Pion</h3>
            <span id="pawn-count" class="pawn-sub">0 pion</span>
          </div>
          <input id="pawn-search" class="input" type="search" placeholder="Cari nama atau id pion..." />
          <div class="row">
            <select id="rarity-filter" class="select">
              <option value="ALL">Semua Rarity</option>
              <option value="LEGEND">LEGEND</option>
              <option value="EPIC">EPIC</option>
              <option value="RARE">RARE</option>
              <option value="COMMON">COMMON</option>
            </select>
            <select id="qa-filter" class="select">
              <option value="ALL">Semua QA</option>
              <option value="OK">OK</option>
              <option value="WARN">WARN</option>
              <option value="FLAGGED">Ditandai ⚑</option>
            </select>
          </div>
        </div>
        <div id="pawn-list" class="pawn-list"></div>
      `;

      rightEl.innerHTML = `
        <div class="card">
          <h3>Inspeksi Teknis &amp; QA</h3>
          <div id="pawn-detail"></div>
        </div>
        <div class="card">
          <h3>Compare Side-by-Side</h3>
          <div id="compare-box"></div>
        </div>
      `;

      leftEl.querySelector("#pawn-search").addEventListener("input", (e) => {
        searchText = e.target.value.trim();
        renderList();
      });
      leftEl.querySelector("#rarity-filter").addEventListener("change", (e) => {
        rarityFilter = e.target.value;
        renderList();
      });
      leftEl.querySelector("#qa-filter").addEventListener("change", (e) => {
        qaFilter = e.target.value;
        renderList();
      });

      renderList();
      renderCompareCard();
      const first = studio.manifest?.pawns?.[0];
      if (first && !activePawnId) {
        selectPawn(first);
      } else {
        const cur = (studio.manifest?.pawns || []).find((p) => p.id === activePawnId);
        renderInspectorCard(cur || null);
      }
    },
  });
}
