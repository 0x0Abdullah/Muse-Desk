#!/usr/bin/env python3
"""
Muse Bridge — companion control panel (v1).

NOT a chat app. Chat stays in Muse (web / WhatsApp).
This app runs on YOUR laptop, on localhost only (127.0.0.1:8765),
and lets you:
  - see if Tailscale + SSH + Muse access are on or off
  - choose which folders Muse may work in (default: ~/muse-workspace)
  - copy the exact installer command for your Muse public key
  - revoke access in one click

It never sends your files anywhere, never opens a port to the internet,
and never runs the privileged installer by itself from the web UI.
Install / uninstall still run as Administrator / sudo, in your terminal,
so you can read the command before you run it.

Requires: Python 3.8+ (standard library only). No pip packages.
Run:  python3 bridge.py   — then open http://127.0.0.1:8765
"""
import json
import os
import platform
import shutil
import subprocess
import sys
from datetime import datetime
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlparse

BASE = Path(__file__).resolve().parent
CONFIG_PATH = BASE / "bridge-config.json"
LOG_PATH = BASE / "bridge.log"
PORT = int(os.environ.get("MUSE_BRIDGE_PORT", "8765"))

DEFAULT_CONFIG = {
    "mode": "scoped",
    "user": "muse-agent",
    "allowed_folders": [],
    "muse_public_key": "",
    "tailscale_name": "",
}

def log(msg):
    line = f"{datetime.now().isoformat(timespec='seconds')} {msg}\n"
    try:
        with open(LOG_PATH, "a", encoding="utf-8") as f:
            f.write(line)
    except OSError:
        pass
    print(line.strip(), flush=True)

def load_config():
    if CONFIG_PATH.exists():
        try:
            data = json.loads(CONFIG_PATH.read_text(encoding="utf-8"))
            return {**DEFAULT_CONFIG, **data}
        except (OSError, ValueError):
            pass
    return dict(DEFAULT_CONFIG)

def save_config(cfg):
    CONFIG_PATH.write_text(json.dumps(cfg, indent=2), encoding="utf-8")

def default_workspace():
    system = platform.system()
    if system == "Windows":
        return r"C:\Users\muse-agent\muse-workspace"
    if system == "Darwin":
        return "/Users/muse-agent/muse-workspace"
    return "/home/muse-agent/muse-workspace"

def run(cmd, timeout=8):
    """Run a command, return (ok, stdout). Never raise."""
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
        return (r.returncode == 0, (r.stdout or "") + (r.stderr or ""))
    except Exception as e:
        return (False, str(e))

def check_status():
    cfg = load_config()
    system = platform.system()
    folders = cfg.get("allowed_folders") or [default_workspace()]

    tailscale = shutil.which("tailscale") is not None
    tailscale_ip = ""
    tailscale_connected = False
    muse_device_seen = False
    if tailscale:
        ok, out = run(["tailscale", "ip", "-4"], timeout=5)
        if ok and out.strip():
            tailscale_ip = out.strip().splitlines()[0].strip()
            tailscale_connected = True
        ok2, out2 = run(["tailscale", "status"], timeout=5)
        if ok2 and "muse" in out2.lower():
            muse_device_seen = True

    # SSH / user checks — best effort, OS-specific paths
    if system == "Windows":
        home = Path(r"C:\Users\muse-agent")
        sshd_ok, _ = run(["powershell", "-NoProfile", "-Command",
                          "(Get-Service sshd -ErrorAction SilentlyContinue).Status"], timeout=5)
        # run() returns ok based on exit code, not status text; re-check text
        _, sshd_out = run(["powershell", "-NoProfile", "-Command",
                           "(Get-Service sshd -ErrorAction SilentlyContinue).Status"], timeout=5)
        sshd_running = "Running" in sshd_out
        user_exists = home.exists()
        key_path = home / ".ssh" / "authorized_keys"
    else:
        home = Path("/home/muse-agent") if system != "Darwin" else Path("/Users/muse-agent")
        if system == "Darwin":
            _, sshd_out = run(["launchctl", "list"], timeout=5)
            sshd_running = "com.openssh.sshd" in sshd_out
        else:
            ok, _ = run(["systemctl", "is-active", "--quiet", "ssh"], timeout=5)
            if not ok:
                ok, _ = run(["systemctl", "is-active", "--quiet", "sshd"], timeout=5)
            sshd_running = ok
        user_exists = home.exists()
        key_path = home / ".ssh" / "authorized_keys"

    key_installed = key_path.exists() and key_path.stat().st_size > 10 if key_path.exists() else False
    workspace = Path(folders[0]) if folders else Path(default_workspace())
    # Only check the default workspace existence, not arbitrary user folders
    # that may not exist yet on this machine.
    workspace_exists = workspace.exists()

    return {
        "os": system,
        "os_version": platform.version(),
        "mode": cfg.get("mode", "scoped"),
        "user": cfg.get("user", "muse-agent"),
        "tailscale_installed": tailscale,
        "tailscale_connected": tailscale_connected,
        "tailscale_ip": tailscale_ip,
        "muse_device_seen": muse_device_seen,
        "sshd_running": sshd_running,
        "muse_user_exists": user_exists,
        "key_installed": key_installed,
        "workspace": str(workspace),
        "workspace_exists": workspace_exists,
        "allowed_folders": folders,
        "has_public_key_saved": bool(cfg.get("muse_public_key")),
        "tailscale_name": cfg.get("tailscale_name", ""),
        "bridge_port": PORT,
        "access_on": bool(tailscale_connected and sshd_running and user_exists and key_installed),
    }

def installer_command(cfg):
    key = (cfg.get("muse_public_key") or "").strip()
    system = platform.system()
    if not key:
        return {"ok": False, "error": "Save your Muse public key first (paste the ssh-ed25519 ... line)."}
    if "PRIVATE KEY" in key or key.startswith("-----"):
        return {"ok": False, "error": "That looks like a private key. Only paste a public key."}
    if system == "Windows":
        cmd = f'.\\scripts\\windows\\Install-Muse-Desk.ps1 -PublicKey "{key}"'
        note = "Run in PowerShell as Administrator, from the Muse-Desk folder."
    else:
        cmd = f'./scripts/unix/install.sh --public-key "{key}"'
        note = "Run in Terminal with sudo, from the Muse-Desk folder."
    return {"ok": True, "command": cmd, "note": note}

class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def _json(self, data, status=200):
        body = json.dumps(data).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def _send_file(self, path, ctype):
        data = path.read_bytes()
        self.send_response(200)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        p = urlparse(self.path).path
        if p in ("/", "/index.html"):
            return self._send_file(BASE / "index.html", "text/html; charset=utf-8")
        if p == "/setup":
            return self._send_file(BASE / "setup.html", "text/html; charset=utf-8")
        if p == "/api/status":
            return self._json(check_status())
        if p == "/api/log":
            text = LOG_PATH.read_text(encoding="utf-8") if LOG_PATH.exists() else ""
            return self._json({"log": text[-8000:]})
        if p == "/api/config":
            return self._json(load_config())
        self._json({"error": "not found"}, status=404)

    def do_POST(self):
        p = urlparse(self.path).path
        length = int(self.headers.get("Content-Length") or 0)
        raw = self.rfile.read(length) if length else b"{}"
        try:
            body = json.loads(raw.decode() or "{}")
        except ValueError:
            body = {}
        cfg = load_config()

        if p == "/api/config":
            # Only allow safe fields. Never accept a private key.
            key = str(body.get("muse_public_key", "")).strip()
            if "PRIVATE KEY" in key or key.startswith("-----"):
                return self._json({"ok": False, "error": "That is a private key. Only paste a public key."}, status=400)
            if key and not key.startswith(("ssh-ed25519 ", "ssh-rsa ", "ecdsa-sha2-nistp256 ")):
                return self._json({"ok": False, "error": "Public key must start with ssh-ed25519, ssh-rsa or ecdsa-sha2."}, status=400)
            cfg["muse_public_key"] = key
            cfg["tailscale_name"] = str(body.get("tailscale_name", ""))[:120]
            if body.get("mode") in ("scoped", "full"):
                cfg["mode"] = body["mode"]
            save_config(cfg)
            log("Config saved.")
            return self._json({"ok": True, "config": cfg})

        if p == "/api/installer-command":
            return self._json(installer_command(cfg))

        if p == "/api/folders/add":
            folder = str(body.get("folder", "")).strip()
            if not folder:
                return self._json({"ok": False, "error": "Folder path is empty."}, status=400)
            if folder not in cfg["allowed_folders"]:
                cfg["allowed_folders"].append(folder)
                save_config(cfg)
                log(f"Allowed folder added: {folder}")
            return self._json({"ok": True, "allowed_folders": cfg["allowed_folders"]})

        if p == "/api/folders/remove":
            folder = str(body.get("folder", "")).strip()
            cfg["allowed_folders"] = [f for f in cfg["allowed_folders"] if f != folder]
            save_config(cfg)
            log(f"Allowed folder removed: {folder}")
            return self._json({"ok": True, "allowed_folders": cfg["allowed_folders"]})

        if p == "/api/scope":
            # Scope = mode + allowed folders, in one place.
            # Presets: workspace-only, workspace-desktop, workspace-projects, full
            preset = str(body.get("preset", "")).strip()
            mode = str(body.get("mode", "")).strip()
            folders = body.get("allowed_folders")
            cfg = load_config()
            ws = default_workspace()
            presets = {
                "workspace-only": ("scoped", [ws]),
                "workspace-desktop": ("scoped", [ws, r"E:\Desktop"] if platform.system() == "Windows" else [ws]),
                "workspace-projects": ("scoped", [ws, r"E:\Projects"] if platform.system() == "Windows" else [ws]),
                "full": ("full", cfg.get("allowed_folders") or [ws]),
            }
            if preset in presets:
                mode, folders = presets[preset]
            if mode in ("scoped", "full"):
                cfg["mode"] = mode
                cfg["user"] = "muse-agent" if mode == "scoped" else os.environ.get("USERNAME", "")
            if isinstance(folders, list) and folders:
                cfg["allowed_folders"] = [str(f).strip() for f in folders if str(f).strip()]
            save_config(cfg)
            log(f"Scope set: mode={cfg['mode']}, folders={cfg['allowed_folders']}")
            return self._json({"ok": True, "mode": cfg["mode"], "allowed_folders": cfg["allowed_folders"],
                               "summary": f"{cfg['mode'].title()} mode — Muse can read/write: {', '.join(cfg['allowed_folders'])}. Everything else: {'no access' if cfg['mode']=='scoped' else 'full access as your user'}. "})

        if p == "/api/open-folder":
            folder = str(body.get("folder", "")).strip()
            if not folder:
                return self._json({"ok": False, "error": "Folder path is empty."}, status=400)
            fp = Path(folder)
            if not fp.exists():
                return self._json({"ok": False, "error": f"Folder does not exist: {folder}"}, status=404)
            system = platform.system()
            try:
                if system == "Windows":
                    os.startfile(str(fp))
                elif system == "Darwin":
                    subprocess.run(["open", str(fp)], timeout=5)
                else:
                    subprocess.run(["xdg-open", str(fp)], timeout=5)
                log(f"Opened folder: {folder}")
                return self._json({"ok": True})
            except Exception as e:
                return self._json({"ok": False, "error": str(e)}, status=500)

        if p == "/api/log/clear":
            try:
                LOG_PATH.write_text("", encoding="utf-8")
            except OSError:
                pass
            log("Log cleared.")
            return self._json({"ok": True})

        if p == "/api/terminal-chat":
            # Show last lines of the terminal chat file, if it exists.
            # Chat file lives in ~/.muse-chat.txt in the user home, or
            # in the Bridge folder. Check both.
            candidates = []
            if platform.system() == "Windows":
                candidates = [Path.home() / ".muse-chat.txt", BASE / ".muse-chat.txt"]
            else:
                candidates = [Path.home() / ".muse-chat.txt", BASE / ".muse-chat.txt"]
            for cand in candidates:
                if cand.exists():
                    try:
                        lines = cand.read_text(encoding="utf-8", errors="ignore").splitlines()[-10:]
                        return self._json({"ok": True, "path": str(cand), "lines": lines})
                    except OSError:
                        pass
            return self._json({"ok": False, "error": "Chat file not found yet. Run 'muse' in cmd first."})

        if p == "/api/restart-ssh":
            system = platform.system()
            if system == "Windows":
                ok, out = run(["powershell", "-NoProfile", "-Command", "Restart-Service sshd"], timeout=15)
                manual = "Restart-Service sshd  (as Administrator)"
            else:
                ok, out = run(["sudo", "systemctl", "restart", "ssh"], timeout=15)
                manual = "sudo systemctl restart ssh"
            log(f"Restart SSH attempted, ok={ok}")
            if ok:
                return self._json({"ok": True, "output": out[-1000:]})
            return self._json({"ok": False, "error": "Restart needs Administrator / sudo.", "manual_command": manual, "output": out[-1000:]})

        if p == "/api/mode":
            mode = str(body.get("mode", "")).strip()
            if mode not in ("scoped", "full"):
                return self._json({"ok": False, "error": "Mode must be scoped or full."}, status=400)
            cfg["mode"] = mode
            cfg["user"] = "muse-agent" if mode == "scoped" else os.environ.get("USERNAME", "")
            save_config(cfg)
            log(f"Mode set to {mode}.")
            return self._json({"ok": True, "mode": mode, "note": "Run the installer again with the new mode to apply it."})

        if p == "/api/revoke":
            # Revoke = remove the key file entry by running the uninstaller.
            # This is the one privileged action, and it only runs a script
            # already in this repo. It still needs admin/sudo, so on failure
            # we return the exact manual command instead of failing silently.
            system = platform.system()
            kit = BASE.parent
            if system == "Windows":
                script = kit / "scripts" / "windows" / "Uninstall-Muse-Desk.ps1"
                cmd = ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass",
                       "-File", str(script)]
                manual = r".\scripts\windows\Uninstall-Muse-Desk.ps1"
            else:
                script = kit / "scripts" / "unix" / "uninstall.sh"
                cmd = ["bash", str(script)]
                manual = "./scripts/unix/uninstall.sh"
            if not script.exists():
                return self._json({"ok": False, "error": f"Uninstaller not found at {script}. Run manually: {manual}"}, status=404)
            ok, out = run(cmd, timeout=60)
            log(f"Revoke attempted, ok={ok}")
            if ok:
                cfg["muse_public_key"] = ""
                save_config(cfg)
                return self._json({"ok": True, "output": out[-2000:],
                                   "note": "Also remove the 'muse' device in Tailscale admin."})
            return self._json({"ok": False, "error": "Revoke needs Administrator / sudo. Run manually in a terminal:",
                               "manual_command": manual, "output": out[-2000:]})

        self._json({"error": "not found"}, status=404)

def main():
    if not (BASE / "index.html").exists():
        print("index.html missing next to bridge.py", file=sys.stderr)
        sys.exit(1)
    # First run: seed config with default workspace if empty
    cfg = load_config()
    if not cfg.get("allowed_folders"):
        cfg["allowed_folders"] = [default_workspace()]
        save_config(cfg)
    server = ThreadingHTTPServer(("127.0.0.1", PORT), Handler)
    print(f"Muse Bridge running at http://127.0.0.1:{PORT}  (localhost only)")
    print("Press Ctrl+C to stop. Chat stays in Muse — this is the control panel.")
    log(f"Bridge started on 127.0.0.1:{PORT}")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nStopped.")

if __name__ == "__main__":
    main()
