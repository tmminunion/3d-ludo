// Salted SHA-256 PIN Gate — plain PIN is never stored in source
const PIN_SALT = "ludo3d-studio-v1:";
const EXPECTED_HASH = "32944d7173b22dd8f3ba3aaf7c2fbf7bb5bd90c3e938dca3fe24389aef283a55";
const SESSION_KEY = "ludo_studio_unlocked_v1";

function sha256Fallback(ascii) {
  function rightRotate(v, amount) { return (v >>> amount) | (v << (32 - amount)); }
  const maxWord = Math.pow(2, 32);
  const words = [];
  const asciiBitLength = ascii.length * 8;
  const hash = [];
  const k = [];
  let primeCounter = 0;
  const isComposite = {};
  for (let candidate = 2; primeCounter < 64; candidate++) {
    if (!isComposite[candidate]) {
      for (let i = 0; i < 313; i += candidate) isComposite[i] = candidate;
      hash[primeCounter] = (Math.pow(candidate, 0.5) * maxWord) | 0;
      k[primeCounter++] = (Math.pow(candidate, 1 / 3) * maxWord) | 0;
    }
  }
  ascii += "\x80";
  while ((ascii.length % 64) - 56) ascii += "\x00";
  for (let i = 0; i < ascii.length; i++) {
    const j = ascii.charCodeAt(i);
    words[i >> 2] |= j << (((3 - i) % 4) * 8);
  }
  words[words.length] = (asciiBitLength / maxWord) | 0;
  words[words.length] = asciiBitLength;
  for (let j = 0; j < words.length; ) {
    const w = words.slice(j, (j += 16));
    const oldHash = hash.slice(0);
    for (let i = 0; i < 64; i++) {
      const w15 = w[i - 15], w2 = w[i - 2];
      const a = hash[0], e = hash[4];
      const temp1 =
        hash[7] +
        (rightRotate(e, 6) ^ rightRotate(e, 11) ^ rightRotate(e, 25)) +
        ((e & hash[5]) ^ (~e & hash[6])) +
        k[i] +
        (w[i] = i < 16 ? w[i] : (w[i - 16] + (rightRotate(w15, 7) ^ rightRotate(w15, 18) ^ (w15 >>> 3)) + w[i - 7] + (rightRotate(w2, 17) ^ rightRotate(w2, 19) ^ (w2 >>> 10))) | 0);
      const temp2 = (rightRotate(a, 2) ^ rightRotate(a, 13) ^ rightRotate(a, 22)) + ((a & hash[1]) ^ (a & hash[2]) ^ (hash[1] & hash[2]));
      hash.unshift((temp1 + temp2) | 0);
      hash[4] = (hash[4] + temp1) | 0;
      hash.pop();
    }
    for (let i = 0; i < 8; i++) hash[i] = (hash[i] + oldHash[i]) | 0;
  }
  let result = "";
  for (let i = 0; i < 8; i++) {
    for (let j = 3; j + 1; j--) {
      const b = (hash[i] >> (j * 8)) & 255;
      result += (b < 16 ? "0" : "") + b.toString(16);
    }
  }
  return result;
}

async function hashPin(pin) {
  const payload = PIN_SALT + pin;
  if (window.crypto?.subtle) {
    const buf = await window.crypto.subtle.digest("SHA-256", new TextEncoder().encode(payload));
    return Array.from(new Uint8Array(buf)).map((b) => b.toString(16).padStart(2, "0")).join("");
  }
  return sha256Fallback(payload);
}

export function initPinGate(onUnlocked) {
  const gateEl = document.getElementById("pin-gate");
  const formEl = document.getElementById("pin-form");
  const inputEl = document.getElementById("pin-input");
  const errEl = document.getElementById("pin-error");
  const topbarEl = document.getElementById("studio-topbar");
  const workspaceEl = document.getElementById("studio-workspace");
  const lockBtn = document.getElementById("btn-lock-studio");

  let booted = false;

  function revealStudio() {
    gateEl?.classList.add("hidden");
    topbarEl?.classList.remove("hidden");
    workspaceEl?.classList.remove("hidden");
    window.dispatchEvent(new Event("resize"));
    if (!booted) {
      booted = true;
      onUnlocked();
    }
  }

  lockBtn?.addEventListener("click", () => {
    sessionStorage.removeItem(SESSION_KEY);
    topbarEl?.classList.add("hidden");
    workspaceEl?.classList.add("hidden");
    gateEl?.classList.remove("hidden");
    if (inputEl) {
      inputEl.value = "";
      inputEl.focus();
    }
  });

  if (sessionStorage.getItem(SESSION_KEY) === EXPECTED_HASH) {
    revealStudio();
    return;
  }

  formEl?.addEventListener("submit", async (e) => {
    e.preventDefault();
    const val = (inputEl?.value || "").trim();
    const digest = await hashPin(val);
    if (digest === EXPECTED_HASH) {
      errEl?.classList.add("hidden");
      sessionStorage.setItem(SESSION_KEY, EXPECTED_HASH);
      revealStudio();
    } else {
      errEl?.classList.remove("hidden");
      formEl.classList.remove("pin-shake");
      void formEl.offsetWidth;
      formEl.classList.add("pin-shake");
      if (inputEl) {
        inputEl.value = "";
        inputEl.focus();
      }
    }
  });
}
