# Muse Bridge — companion control panel

**Chat stays in Muse. This is not a chat app.**

Bridge is a small local dashboard that runs on your laptop and controls
Muse's access to that laptop. You open it in a browser at
`http://127.0.0.1:8765` — localhost only, never the internet.

## What it does

- Shows status: Tailscale connected? SSH running? `muse-agent` user exists? Key installed?
- Saves your Muse public key and shows the exact installer command to copy and run as Administrator / sudo. Bridge never runs the installer itself.
- Lets you choose which folders Muse may work in. Default: the scoped `muse-workspace`.
- One-click Revoke: runs the uninstaller in this repo, removes the user and key.

## What it does NOT do

- It does not chat with Muse, log you in with Muse, or send your files anywhere.
- It does not open any port to the internet. It listens on `127.0.0.1` only.
- It does not store a private key. It only stores the public key you paste.

## Run it

Python 3.8+ required, standard library only, no pip packages.

**Windows:**
```
double-click start.bat
```
or in PowerShell:
```
python bridge.py
```

**macOS / Linux:**
```bash
chmod +x start.sh
./start.sh
# or: python3 bridge.py
```

Then open http://127.0.0.1:8765

## Flow

1. Ask Muse in chat: "What is your SSH public key?"
2. Paste it in Bridge, save, copy the installer command.
3. Run that command in a terminal as Administrator / sudo. Read it first.
4. In Tailscale admin, approve the device named `muse`.
5. Bridge status should turn to Access ON. Tell Muse your Tailscale name and workspace.
6. To stop: click Revoke in Bridge, and remove `muse` in Tailscale admin.

## Files

- `bridge.py` — localhost server + status checks + API (stdlib only)
- `index.html` — dashboard UI, no external CDN, works offline
- `bridge-config.json` — your saved key, Tailscale name, allowed folders (created on first run)
- `bridge.log` — local log, created on first run
- `start.bat` / `start.sh` — one-click starters

## Security notes

- The dashboard is localhost-only. Do not expose port 8765, do not run it with `--host 0.0.0.0`.
- Revoke needs admin/sudo. If Bridge can't run the uninstaller as admin, it shows you the manual command instead of failing silently.
- The Windows firewall rule installed by the kit is scoped to the Tailscale range `100.64.0.0/10` only, so port 22 does not answer on a shared LAN.
