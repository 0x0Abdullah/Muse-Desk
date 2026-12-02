# Using Muse-Desk with VS Code

You don't need a VS Code plug-in for Muse. Muse edits files over SSH; VS Code shows them live on your laptop.

## Option A — open the workspace locally (simplest)

1. Run the installer (Scoped mode).
2. Open VS Code on your laptop.
3. Open folder `C:\Users\muse-agent\muse-workspace` (Windows) or `/home/muse-agent/muse-workspace` (Linux) / `/Users/muse-agent/muse-workspace` (macOS).
   - You may need to run VS Code as Administrator / adjust permissions to open another user's folder on Windows. If that's friction, use Option B.
4. Ask Muse to create/edit a file there. It appears in VS Code instantly. Refresh if needed.

## Option B — Remote-SSH as muse-agent (recommended)

1. In VS Code, install the **Remote - SSH** extension.
2. Add to your SSH config (`~/.ssh/config` on your laptop):
   ```
   Host muse-work
     HostName <your-laptop-tailscale-name>
     User muse-agent
     IdentityFile ~/.ssh/muse-agent-key  # if you made a key for VS Code; or use password-less key auth
   ```
   Note: VS Code on your laptop connects over localhost/Tailscale directly, not via Muse's proxy. It needs its own keypair — generate one with `ssh-keygen -t ed25519 -f ~/.ssh/muse-agent-key` and add its public key to the laptop's `authorized_keys` (same file the installer manages).
3. `Remote-SSH: Connect to Host...` → `muse-work` → open `~/muse-workspace`.
4. Now you and Muse are editing the same folder, in the same VS Code window, live.

## Option C — Full mode, your existing project

Only if you need Muse inside an existing repo in your own home folder:

1. Re-run the installer with `-Mode Full` (Windows) or `--mode full` (Unix).
2. Tell Muse the project path, e.g. `~/projects/my-app`.
3. Open that same project in VS Code locally. Muse's SSH edits show up as file changes; use Git to review them (`git diff`) before committing.

> Tip: keep Muse work in Git. `git status` / `git diff` is the fastest way to review what Muse changed, and `git checkout -- <file>` undoes a bad edit.
