# Muse side — SSH over Tailscale

These files run on the Muse VM (or any agent VM that joins your tailnet the same way). They are *not* run on your laptop.

## Files

- `tailscale-proxy.py` — `ProxyCommand` helper. Does `CONNECT <host>:<port>` through the Tailscale tunnel proxy (port `3130`, derived from `HTTPS_PROXY`). Stdlib only.
- `muse-ssh` — `ssh` wrapper using that proxy + `~/.ssh/id_ed25519`
- `muse-scp` / `muse-rsync` — same proxy for file copy

## Setup on Muse

```bash
chmod +x muse-ssh muse-scp muse-rsync tailscale-proxy.py

# Join your tailnet first — Muse will show an approval link.
# Approve the device named `muse` in Tailscale admin.
# Then check:
#   tailscale status

# Test SSH (first connection asks for approval for that address):
./muse-ssh muse-agent@<your-laptop-tailscale-name> echo ok
./muse-ssh muse-agent@<your-laptop-tailscale-name> ls -la ~/muse-workspace
```

## SSH config (optional, cleaner)

Add to `~/.ssh/config` on the Muse VM:

```
Host my-laptop
  HostName my-laptop
  User muse-agent
  IdentityFile ~/.ssh/id_ed25519
  StrictHostKeyChecking accept-new
  ProxyCommand python3 /path/to/muse-side/tailscale-proxy.py %h %p
```

Then just: `ssh my-laptop`

Replace `my-laptop` with your laptop's Tailscale hostname (from `tailscale ip` / `tailscale status` on the laptop) or its `100.x` address. Stick to one address form — a short name, MagicDNS name, IPv4 and IPv6 are treated as separate addresses for approval.

## How Muse gets its key

Muse's VM already has an Ed25519 keypair at `~/.ssh/id_ed25519` (public: `~/.ssh/id_ed25519.pub`). Ask Muse for its public key in chat and paste *that* line into the laptop installer. Never copy the private key out of the VM.

## Troubleshooting

- `HTTPS_PROXY is not set` — you are not in a Muse VM, or the proxy env was lost. Run from a normal Muse shell.
- `CONNECT failed` — the `muse` device is not approved in Tailscale, or the address is not on your tailnet. Check `tailscale status`.
- `Permission denied (publickey)` — the public key on the laptop doesn't match Muse's private key. Re-run the installer with the correct public key from *this* Muse chat.
- `Connection timed out` — laptop is asleep, Tailscale is down on the laptop, or `sshd` is not running. Run `Test-Muse-Desk.ps1` (Windows) or check `systemctl status ssh` (Linux).
