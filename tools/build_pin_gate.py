#!/usr/bin/env python3
"""Stage Godot HTML5 build into _site/play/ with a PIN gate at _site/index.html."""
import hashlib
import os
import shutil
from pathlib import Path

SALT = "ludo3d-pin-v1:"
PIN_HASH = hashlib.sha256((SALT + "144159").encode("utf-8")).hexdigest()
SESSION_KEY = "ludo3d_pin_unlocked_v1"
SESSION_TOKEN = hashlib.sha256(("ok:" + PIN_HASH).encode("utf-8")).hexdigest()[:24]

SITE_DIR = Path("_site")
WEB_SRC = Path("build/web")
PLAY_DIR = SITE_DIR / "play"

GATE_HTML = f"""<!DOCTYPE html>
<html lang="id">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
  <title>3D Ludo — Kunci PIN</title>
  <style>
    :root {{
      --bg: #070b18;
      --card: rgba(15, 23, 42, 0.92);
      --border: rgba(56, 189, 248, 0.28);
      --accent: #38bdf8;
      --gold: #fbbf24;
      --danger: #f87171;
      --text: #f8fafc;
      --muted: #94a3b8;
    }}
    * {{ box-sizing: border-box; -webkit-tap-highlight-color: transparent; }}
    html, body {{
      margin: 0; height: 100%; width: 100%;
      font-family: system-ui, -apple-system, Segoe UI, Roboto, sans-serif;
      background: radial-gradient(circle at 50% 15%, #162447 0%, var(--bg) 68%);
      color: var(--text);
      overflow: hidden;
    }}
    .wrap {{
      min-height: 100%;
      display: flex;
      flex-direction: column;
      align-items: center;
      justify-content: center;
      padding: 20px;
    }}
    .card {{
      width: 100%;
      max-width: 360px;
      background: var(--card);
      border: 1px solid var(--border);
      border-radius: 24px;
      padding: 28px 22px 24px;
      box-shadow: 0 24px 64px rgba(0, 0, 0, 0.55), 0 0 32px rgba(56, 189, 248, 0.12);
      text-align: center;
      backdrop-filter: blur(12px);
    }}
    .badge {{
      display: inline-block;
      padding: 4px 12px;
      border-radius: 999px;
      font-size: 11px;
      font-weight: 700;
      letter-spacing: 0.12em;
      text-transform: uppercase;
      color: var(--gold);
      background: rgba(251, 191, 36, 0.12);
      border: 1px solid rgba(251, 191, 36, 0.35);
      margin-bottom: 10px;
    }}
    h1 {{
      margin: 0 0 6px;
      font-size: 26px;
      font-weight: 800;
      letter-spacing: 0.02em;
      background: linear-gradient(90deg, #38bdf8, #fbbf24);
      -webkit-background-clip: text;
      -webkit-text-fill-color: transparent;
    }}
    .sub {{
      margin: 0 0 20px;
      font-size: 13px;
      color: var(--muted);
    }}
    .dots {{
      display: flex;
      justify-content: center;
      gap: 12px;
      margin-bottom: 14px;
    }}
    .dot {{
      width: 16px;
      height: 16px;
      border-radius: 50%;
      border: 2px solid rgba(148, 163, 184, 0.5);
      background: transparent;
      transition: transform 0.15s ease, background 0.15s ease, border-color 0.15s ease;
    }}
    .dot.filled {{
      background: var(--accent);
      border-color: var(--accent);
      transform: scale(1.12);
      box-shadow: 0 0 12px rgba(56, 189, 248, 0.65);
    }}
    .msg {{
      min-height: 20px;
      font-size: 13px;
      font-weight: 600;
      color: var(--danger);
      margin-bottom: 14px;
    }}
    .msg.ok {{ color: #4ade80; }}
    .keypad {{
      display: grid;
      grid-template-columns: repeat(3, 1fr);
      gap: 10px;
    }}
    .key {{
      height: 58px;
      border-radius: 16px;
      border: 1px solid rgba(148, 163, 184, 0.22);
      background: rgba(30, 41, 59, 0.82);
      color: var(--text);
      font-size: 22px;
      font-weight: 700;
      cursor: pointer;
      user-select: none;
      transition: transform 0.08s ease, background 0.12s ease, border-color 0.12s ease;
    }}
    .key:active {{
      transform: scale(0.95);
      background: rgba(56, 189, 248, 0.24);
      border-color: var(--accent);
    }}
    .key.alt {{
      font-size: 15px;
      font-weight: 700;
      color: var(--muted);
      background: rgba(15, 23, 42, 0.85);
    }}
    .shake {{
      animation: shake 0.36s ease;
    }}
    @keyframes shake {{
      0%, 100% {{ transform: translateX(0); }}
      20% {{ transform: translateX(-10px); }}
      40% {{ transform: translateX(10px); }}
      60% {{ transform: translateX(-6px); }}
      80% {{ transform: translateX(6px); }}
    }}
    .footer {{
      margin-top: 16px;
      font-size: 12px;
      color: var(--muted);
    }}
    .footer a {{
      color: var(--accent);
      text-decoration: none;
    }}
  </style>
</head>
<body>
  <div class="wrap">
    <div class="card" id="card">
      <div class="badge">HTML5 3D Web</div>
      <h1>3D LUDO</h1>
      <p class="sub">Masukkan 6 digit PIN untuk membuka game</p>
      <div class="dots" id="dots">
        <span class="dot"></span><span class="dot"></span><span class="dot"></span>
        <span class="dot"></span><span class="dot"></span><span class="dot"></span>
      </div>
      <div class="msg" id="msg"></div>
      <div class="keypad">
        <button class="key" data-k="1">1</button>
        <button class="key" data-k="2">2</button>
        <button class="key" data-k="3">3</button>
        <button class="key" data-k="4">4</button>
        <button class="key" data-k="5">5</button>
        <button class="key" data-k="6">6</button>
        <button class="key" data-k="7">7</button>
        <button class="key" data-k="8">8</button>
        <button class="key" data-k="9">9</button>
        <button class="key alt" data-k="clear">HAPUS</button>
        <button class="key" data-k="0">0</button>
        <button class="key alt" data-k="back">⌫</button>
      </div>
      <div class="footer">
        <a href="./web-studio/">3D Ludo Studio</a>
      </div>
    </div>
  </div>
  <script>
    (function () {{
      const SALT = "{SALT}";
      const EXPECTED = "{PIN_HASH}";
      const SESSION_KEY = "{SESSION_KEY}";
      const SESSION_TOKEN = "{SESSION_TOKEN}";

      if (sessionStorage.getItem(SESSION_KEY) === SESSION_TOKEN) {{
        location.replace("./play/");
        return;
      }}

      let pin = "";
      let busy = false;
      const dots = Array.from(document.querySelectorAll(".dot"));
      const msg = document.getElementById("msg");
      const card = document.getElementById("card");

      async function sha256Hex(str) {{
        const buf = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(str));
        return Array.from(new Uint8Array(buf)).map(b => b.toString(16).padStart(2, "0")).join("");
      }}

      function render() {{
        dots.forEach((d, i) => d.classList.toggle("filled", i < pin.length));
      }}

      async function verify() {{
        busy = true;
        const hash = await sha256Hex(SALT + pin);
        if (hash === EXPECTED) {{
          msg.textContent = "PIN benar! Membuka 3D Ludo...";
          msg.className = "msg ok";
          sessionStorage.setItem(SESSION_KEY, SESSION_TOKEN);
          setTimeout(() => location.replace("./play/"), 250);
        }} else {{
          msg.textContent = "PIN salah. Coba lagi.";
          msg.className = "msg";
          card.classList.remove("shake");
          void card.offsetWidth;
          card.classList.add("shake");
          setTimeout(() => {{
            pin = "";
            render();
            busy = false;
          }}, 420);
        }}
      }}

      function pushDigit(d) {{
        if (busy || pin.length >= 6) return;
        msg.textContent = "";
        pin += d;
        render();
        if (pin.length === 6) verify();
      }}

      function handleKey(k) {{
        if (busy) return;
        if (k === "clear") {{
          pin = "";
          msg.textContent = "";
          render();
        }} else if (k === "back") {{
          pin = pin.slice(0, -1);
          msg.textContent = "";
          render();
        }} else if (/^[0-9]$/.test(k)) {{
          pushDigit(k);
        }}
      }}

      document.querySelectorAll(".key").forEach(btn => {{
        btn.addEventListener("click", () => handleKey(btn.dataset.k));
      }});

      window.addEventListener("keydown", (e) => {{
        if (e.key >= "0" && e.key <= "9") handleKey(e.key);
        else if (e.key === "Backspace") handleKey("back");
        else if (e.key === "Escape") handleKey("clear");
      }});
    }})();
  </script>
</body>
</html>
"""

GUARD_SNIPPET = f"""<script>
if (sessionStorage.getItem("{SESSION_KEY}") !== "{SESSION_TOKEN}") {{
  location.replace("../");
}}
</script>
"""


def main() -> None:
    if not (WEB_SRC / "index.html").is_file():
        raise SystemExit(f"Missing Godot web export at {WEB_SRC / 'index.html'}")

    SITE_DIR.mkdir(parents=True, exist_ok=True)
    if PLAY_DIR.exists():
        shutil.rmtree(PLAY_DIR)
    shutil.copytree(WEB_SRC, PLAY_DIR)

    # Inject PIN session guard right after <head> in play/index.html
    play_index = PLAY_DIR / "index.html"
    html = play_index.read_text(encoding="utf-8")
    if "<head>" in html:
        html = html.replace("<head>", "<head>\n" + GUARD_SNIPPET, 1)
    else:
        html = GUARD_SNIPPET + html
    play_index.write_text(html, encoding="utf-8")

    # Write PIN lock screen at _site/index.html
    (SITE_DIR / "index.html").write_text(GATE_HTML, encoding="utf-8")
    (SITE_DIR / ".nojekyll").touch()
    print(f"Staged PIN-protected 3D Ludo HTML5 in {SITE_DIR} (play/ + index.html)")


if __name__ == "__main__":
    main()
