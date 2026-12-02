# Security

Read this before you run the installer — especially before Full mode.

## Threat model

This kit protects against:

- **Internet scanning / brute force:** SSH is not exposed to the public internet. It is reachable only via your Tailscale tailnet (WireGuard, `100.64.0.0/10`). No port forwarding, no public IP.
- **Password guessing:** `muse-agent` has no password login. Only the Ed25519 public key you install can log in. Password auth is disabled for that user.
- **Accidental broad access:** default Scoped mode uses a dedicated, unprivileged user with its own home and a single workspace folder.

This kit does **not** protect against:

- **Muse itself doing something you didn't want, inside its allowed scope.** If you give Muse write access to a folder, it can write, delete, and overwrite files in that folder. Review changes (`git diff`, file history) before you trust them.
- **Your Tailscale account being compromised.** Anyone who can approve devices on your tailnet can join it. Use 2FA on Tailscale, and remove devices you don't recognise.
- **Your laptop being compromised by other means.** This kit adds an SSH service. Keep your OS updated, and don't install a public key you didn't get directly from your own Muse chat.
- **Full mode scope creep.** In Full mode Muse logs in as *you*. It can read your documents, browser profiles, SSH keys, and anything else that user can read, and run anything that user can run. Only use Full mode if you understand and accept that.

## Rules

1. **Never share a private key.** The installer takes a *public* key (`ssh-ed25519 AAAA...`). If anyone asks you for a private key (`id_ed25519` without `.pub`, or text starting `-----BEGIN OPENSSH PRIVATE KEY-----`), stop. Muse's private key stays in its VM.
2. **Verify the public key.** Get it from your own Muse chat, in a conversation you started. Don't paste a key from a forwarded message, screenshot, or third party.
3. **One key, one purpose.** Use a dedicated keypair for Muse access. Don't reuse a key that also unlocks GitHub, servers, or other machines.
4. **Default to Scoped.** Use Full mode only for a specific project, and switch back to Scoped when you're done.
5. **Revoke when done.** If you stop using Muse on a laptop, run the uninstaller and remove the `muse` device from Tailscale. Don't leave dormant access.

## What the installer changes

Windows (`Install-Muse-Desk.ps1`):
- Installs Tailscale (via winget, if missing) and OpenSSH Server (Windows Capability, if missing)
- Creates local user `muse-agent` (Scoped) or uses your account (Full)
- Creates `C:\Users\muse-agent\.ssh\authorized_keys` with your key, `600`-equivalent ACLs
- Backs up `C:\ProgramData\ssh\sshd_config` to `sshd_config.bak-<date>` before editing
- Adds a `Match User muse-agent` block: `PubkeyAuthentication yes`, `PasswordAuthentication no`
- Creates firewall rule for TCP 22 inbound
- Starts `sshd` and sets it to Automatic
- Creates `C:\Users\muse-agent\muse-workspace`

macOS / Linux (`install.sh`):
- Installs Tailscale and OpenSSH Server via your package manager, if missing
- Creates user `muse-agent` with disabled password, `~muse-agent/.ssh/authorized_keys` (`700` / `600`)
- Writes `/etc/ssh/sshd_config.d/muse-agent.conf` with the same Match block, does not overwrite your main `sshd_config`
- Creates `~muse-agent/muse-workspace`
- Restarts/enables `sshd`

No script sends anything to the internet except the package manager / Tailscale install. No telemetry. Read any script before running it — they are short and commented.

## Revocation checklist

- [ ] Run the uninstaller on the laptop
- [ ] Remove the `muse` device at https://login.tailscale.com/admin/machines
- [ ] In Muse, ask it to run `tailscale down`
- [ ] Check `authorized_keys` is gone: the uninstaller does this, verify with `Test-Muse-Desk.ps1` / `ls ~/.ssh/`

## Reporting a vulnerability

Open a GitHub issue titled `[security]` with steps to reproduce, or email the repo owner. Do not post a working exploit against someone else's laptop. If you find a flaw in the default Scoped setup that lets Muse escape the workspace on Linux/macOS, that is in scope — Windows scoped separation is documented as account-level, not a jail, and is not a vulnerability report by itself.
