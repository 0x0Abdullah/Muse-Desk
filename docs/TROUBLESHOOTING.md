# Troubleshooting

## Windows

**`Install-Muse-Desk.ps1` says "not recognized / cannot be loaded"**
- Right-click PowerShell → Run as Administrator, then `Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass`, then re-run the script.

**`winget not found`**
- Install Tailscale manually from https://tailscale.com/download/windows, then re-run the installer with `-SkipTailscale`.

**`sshd` won't start / port 22 in use**
- Something else is using 22. Check: `Get-NetTCPConnection -LocalPort 22`. Stop that service or change OpenSSH to another port (then tell Muse the port with `-p`).

**Muse gets `Permission denied (publickey)`**
- The public key on the laptop doesn't match Muse's private key. Ask Muse again for its *current* public key, re-run the installer with that exact line. Check `C:\Users\muse-agent\.ssh\authorized_keys` has one line starting `ssh-ed25519`.

**Muse gets `Connection timed out`**
- Laptop asleep? Tailscale disconnected? Run `Test-Muse-Desk.ps1` as Administrator and `tailscale status`.

## macOS / Linux

**`install.sh: permission denied`**
- `chmod +x scripts/unix/install.sh` first.

**`sshd -t` fails after install**
- The script already backs up / checks config. Run `sudo sshd -t` to see the error, fix `/etc/ssh/sshd_config.d/muse-agent.conf`, then `sudo systemctl reload sshd`.

**macOS: `systemsetup -setremotelogin on` asks for password**
- That's normal — it needs admin. Enter your macOS password.

**Muse gets `Permission denied (publickey)` on Linux**
- Check perms: `ls -ld ~/.ssh ~/.ssh/authorized_keys` for `muse-agent` should be `700` / `600`, owned by `muse-agent`. Fix: `sudo chmod 700 ~muse-agent/.ssh; sudo chmod 600 ~muse-agent/.ssh/authorized_keys; sudo chown -R muse-agent:muse-agent ~muse-agent/.ssh`

## Muse side

**`tailscale-proxy: HTTPS_PROXY is not set`**
- Run from a Muse shell, not a plain terminal. The proxy env is set by the Muse runtime.

**`CONNECT failed` / approval prompt never appears**
- Muse device not approved in Tailscale admin, or you used a different address form (name vs IP). Approve `muse` at https://login.tailscale.com/admin/machines, then retry with the same hostname you used first.

**`ssh: Could not resolve hostname`**
- Use the Tailscale hostname from `tailscale status` on the laptop, or its `100.x` IP. MagicDNS must be on for short names to resolve.

## Still stuck?

Run the diagnostics and paste the output (redact keys/IPs if posting publicly):
- Windows: `.\scripts\windows\Test-Muse-Desk.ps1`
- Linux: `systemctl status ssh; tailscale status; ls -ld ~muse-agent/.ssh`
- Muse: `tailscale status` (from Muse chat)
