// PIN Gate dinonaktifkan: langsung buka 3D Ludo Studio tanpa meminta PIN.
export function initPinGate(onUnlocked) {
  const gateEl = document.getElementById("pin-gate");
  const topbarEl = document.getElementById("studio-topbar");
  const workspaceEl = document.getElementById("studio-workspace");
  const lockBtn = document.getElementById("btn-lock-studio");

  if (lockBtn) lockBtn.style.display = "none";
  gateEl?.classList.add("hidden");
  topbarEl?.classList.remove("hidden");
  workspaceEl?.classList.remove("hidden");
  window.dispatchEvent(new Event("resize"));
  onUnlocked();
}
