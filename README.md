# 👾 Muse-Desk — Connect Muse AI to Your PC | Remote Access for Muse via Tailscale & SSH

### Give Muse AI secure, revocable remote access to your Windows, Linux, or macOS computer — no open ports, no public IP, no passwords.

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Windows](https://img.shields.io/badge/Windows-10%20%7C%2011-blue.svg)](#-windows)
[![Linux](https://img.shields.io/badge/Linux-Ubuntu%20%7C%20Debian%20%7C%20Fedora-orange.svg)](#-linux)
[![macOS](https://img.shields.io/badge/macOS-13%2B-lightgrey.svg)](#-macos)
[![Tailscale](https://img.shields.io/badge/Tailscale-Private%20Network-24278E.svg)](#)
[![SSH](https://img.shields.io/badge/SSH-Key--Only-green.svg)](#)

**Muse-Desk** is a free, open-source tool to connect **Muse AI** to your laptop or desktop. It gives Muse remote access to your PC over a private Tailscale network, using key-only SSH. Muse can create folders, edit files, run commands, chat in your terminal, and work in VS Code — on your computer, under your control.

If you searched for *how to connect Muse to my laptop*, *Muse remote access*, *Muse SSH access*, *give Muse access to my PC*, or *Muse Tailscale setup* — this is the tool for that.

---

## 📑 Contents

- [✨ Features](#-features)
- [✅ Requirements](#-requirements)
- [🪟 Windows](#-windows)
- [🐧 Linux](#-linux)
- [🍎 macOS](#-macos)
- [🎛️ Bridge Control Panel](#bridge-control-panel)
- [⌨️ Terminal Chat](#terminal-chat)
- [🔒 Modes and Scope](#-modes-and-scope)
- [↩️ Revoke Access](#revoke-access)
- [🔑 Where do I get the Muse public key?](#-where-do-i-get-the-muse-public-key)
- [🔐 Security](#-security)
- [📁 Repository Structure](#-repository-structure)
- [❓ Frequently Asked Questions](#-frequently-asked-questions)

---

## ✨ Features

- **🔒 Private by design** — Tailscale only. No port forwarding, no public IP.
- **🔑 Key-only SSH** — No passwords. Ed25519 keys only.
- **👤 Scoped by default** — Dedicated `muse-agent` user, workspace only.
- **⚡ One-Click Setup** — Double-click, paste a key, sign in to Tailscale.
- **🎛️ Bridge** — Local control panel with status, Scope, themes, and revoke.
- **⌨️ Terminal Chat** — Type `muse` in cmd, chat in your terminal.
- **↩️ Revocable** — Remove the key, user, or Tailscale device to stop access.

---

## ✅ Requirements

### 💻 Your computer

| Requirement | Details |
|-------------|---------|
| **Operating system** | Windows 10 / 11, macOS 13+, or Linux (Ubuntu, Debian, Fedora, Arch) |
| **Processor / RAM** | Any modern laptop or desktop. No special hardware needed. |
| **Disk space** | 100 MB free for the kit, plus space for your workspace files |
| **Admin rights** | Administrator on Windows, `sudo` on Linux / macOS — needed to install Tailscale and OpenSSH |
| **Internet** | Online during setup, to download Tailscale and join the tailnet |

### 🧰 Software you need

- **Tailscale** — Free personal plan is enough. Installed by One-Click Setup on Windows, or manually on Linux / macOS. Get it at https://tailscale.com/download
- **OpenSSH Server** — Installed by the kit. On Windows via DISM, on Linux via your package manager, on macOS via Remote Login.
- **PowerShell 5.1+** — Built into Windows 10/11. Needed for the installer and Terminal Chat.
- **Git** — Optional. Needed only if you install with `git clone`. Not needed if you download the ZIP.
- **Python** — Optional. Needed only for `terminal/muse.py`. Not needed for the PowerShell version.
- **VS Code** — Optional. Recommended if you want to see Muse's edits live.

### 👤 Accounts you need

- **Tailscale account** — Free. Same account on your computer and in Muse, so both join the same tailnet.
- **GitHub account** — Only to download this repository. No GitHub account is needed to run the kit after download.
- **Muse** — A Muse VM with:
  - Tailscale client installed
  - Ed25519 SSH keypair at `~/.ssh/id_ed25519`
  - Ask Muse in chat: *"What is your SSH public key?"* to get the public key

### 🌐 Network

- Computer and Muse both online
- No router changes, no port forwarding, no public IP
- SSH port 22 is opened only for the Tailscale range `100.64.0.0/10`, never for the internet

---

## 🔑 Where do I get the Muse public key?

You need Muse's **public** key before setup. You get it from Muse itself, in chat. You do not need to create a key, find a file, or use a terminal.

### Step by step

1. Open Muse, in the app or on the web, and start a chat with Muse.
2. Type this exact message:
   ```
   What is your SSH public key?
   ```
3. Muse will reply with one line, starting with `ssh-ed25519`, for example:
   ```
   ssh-ed25519 AAAA... hatch
   ```
4. Copy that **whole line**, from `ssh-ed25519` to the end. Paste it into the installer when it asks for the public key.

### What is a public key, and what is not?

- **Public key — safe to share.** This is the line above. It is the only key you ever paste into the installer. It lets your computer recognise Muse, it does not let anyone log in as you.
- **Private key — never share.** Muse will never show you its private key, and you should never ask for it. If anyone asks you for a private key, do not share it.
- **Your key is different from other people's keys.** Each Muse VM has its own key. Use the key from *your* Muse chat, not a key from a guide, a screenshot, or another person.

### Which folder do I use? — read this first

| Folder | Who is it for? | What do I do with it? |
|--------|---------------|----------------------|
| `setup/` | **Windows only** | Double-click `OneClick-Setup.bat`. Do not use on Linux or macOS. |
| `scripts/windows/` | **Windows only** | Run `Install-Muse-Desk.ps1` in PowerShell as Administrator. |
| `scripts/unix/` | **Linux and macOS only** | Run `install.sh` in Terminal with `sudo`. Do not use on Windows. |
| `muse-side/` | **Muse only — ignore it** | These are the files Muse uses in its own VM to connect back to you. Do not run, install, or open anything in this folder on your computer. |
| `bridge/` | **Your computer** | Double-click `start.bat` (Windows) or run `start.sh` (Linux / macOS) to open the control panel. |
| `terminal/` | **Windows only** | Copy `muse.ps1` + `muse.bat` to your user folder, type `muse` in cmd. |

- If you are on **Linux or macOS, ignore `setup/` and `scripts/windows/` completely.**
- If you are on **Windows, ignore `scripts/unix/` completely.**
- **Everyone ignores `muse-side/`.** That folder is not an installer.

---

## 🪟 Windows

### 1. Install from GitHub

**Option A — Download ZIP (simplest)**
- Go to the repository page on GitHub
- Click **Code → Download ZIP**
- Extract it to your user folder, for example: `C:\Users\YourName\Muse-Desk`
- Do not extract it to `C:\` root. Admin is required there.

**Option B — Git Clone (PowerShell)**
```powershell
git clone https://github.com/0x0Abdullah/Muse-Desk.git
cd Muse-Desk
```

**Option C — Git Clone (Command Prompt)**
```cmd
git clone https://github.com/0x0Abdullah/Muse-Desk.git
cd Muse-Desk
```

> Repository owner: `0x0Abdullah`.

### 2. Set up

**Option A — One-Click Setup (recommended)**

1. Double-click `setup\OneClick-Setup.bat`
2. Click **Yes** when Windows asks for Administrator rights
3. Paste your Muse public key when asked
   - Get the key first: see [Where do I get the Muse public key?](#-where-do-i-get-the-muse-public-key)
   - Ask Muse in chat: *"What is your SSH public key?"*
   - Copy the full line starting with `ssh-ed25519`
   - Never paste a private key
4. Sign in to Tailscale when it opens
5. Press Enter in the setup window to continue
6. Note the Tailscale IP shown at the end

**What One-Click Setup installs and configures:**
- Tailscale, if missing (via winget, if available)
- OpenSSH Server, via DISM
- User `muse-agent`, with a random password and key-only login
- Your Muse public key, in two places:
  - `C:\Users\muse-agent\.ssh\authorized_keys`
  - `C:\ProgramData\ssh\muse-agent_authorized_keys`
- `sshd_config` with a key-only `Match User muse-agent` block
- Firewall rule: port 22 open only from Tailscale (`100.64.0.0/10`)
- Workspace: `C:\Users\muse-agent\muse-workspace`

**Option B — Manual Setup (PowerShell as Administrator)**

1. Open PowerShell **as Administrator**
2. Allow scripts for this window only:
   ```powershell
   Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
   ```
   Press **A** when asked.
3. Run the installer:
   ```powershell
   .\scripts\windows\Install-Muse-Desk.ps1 -PublicKey "ssh-ed25519 AAAA... your-key-here"
   ```
4. Join Tailscale:
   ```powershell
   tailscale up
   tailscale ip
   ```
5. Approve the device named `muse` in [Tailscale Admin](https://login.tailscale.com/admin/machines)

#### ❗ Common errors — Windows

- **"File is not digitally signed / cannot be loaded"**
  - Cause: Execution policy was not set in this PowerShell window.
  - Fix: Run `Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass` first, in the same window, then run the installer again.

- **"Installer ran, but nothing changed / old errors came back"**
  - Cause: An old copy from a previous extraction is being run.
  - Fix: Check the file size: `(Get-Item .\scripts\windows\Install-Muse-Desk.ps1).Length`
  - It should be **9002 bytes** in this version. If it is not, delete the old folder and extract the ZIP fresh, in one folder only.

- **"Access denied" when extracting to `C:\`**
  - Cause: `C:\` root requires Administrator rights.
  - Fix: Extract to your user folder, for example `C:\Users\YourName\Muse-Desk`.

- **"tailscale is not recognized" after installing Tailscale**
  - Cause: PATH does not refresh in an open PowerShell window.
  - Fix: Close PowerShell, open a new Administrator PowerShell, then try again. Or use the full path: `& "C:\Program Files\Tailscale\tailscale.exe" ip`

- **"Permission denied (publickey)" for `muse-agent`**
  - Cause: In older versions, SSH could not find the key because `muse-agent` has no real Windows profile yet.
  - Fix: This version also writes the key to `C:\ProgramData\ssh\muse-agent_authorized_keys`, and the `sshd_config` Match block points there. Run the new installer again, then restart SSH: `Restart-Service sshd`
  - Test with: `.\scripts\windows\Test-Muse-Desk.ps1`

- **"sshd will not start after editing sshd_config"**
  - Cause: A broken line in `sshd_config`, for example `StrictModes nonnMatch Group administrators`.
  - Fix: Open Notepad as Administrator: `notepad C:\ProgramData\ssh\sshd_config`
  - Split that line into two lines:
    ```
    StrictModes no
    Match Group administrators
    ```
  - Save, then run: `Restart-Service sshd`

- **"`muse` in cmd does nothing / Python is not installed"**
  - Cause: The Python version of Terminal Chat needs Python.
  - Fix: You do not need Python. Use the PowerShell version. Copy `terminal\muse.ps1` + `terminal\muse.bat` to `C:\Users\YourName`, open cmd, type `muse`.

- **"My Desktop is not in `C:\Users\...\Desktop`"**
  - Cause: Desktop may be moved to another drive.
  - Fix: Tell Muse the actual Desktop path. Muse will use the path you give it.

- **Still stuck?**
  - Run `.\scripts\windows\Test-Muse-Desk.ps1`
  - Paste the full output when reporting an issue. It shows Tailscale, SSH, user, key, workspace, and Match status in one go.

### 3. Start and use it

**Test the connection**
```powershell
.\scripts\windows\Test-Muse-Desk.ps1
```
- Expected: Tailscale installed, IP shown, sshd Running, firewall present, User exists, authorized_keys: 1 key, Workspace exists, Match User: yes

**Connect from Muse**
```bash
./muse-ssh muse-agent@<your-laptop-tailscale-name> ls -la ~/muse-workspace
./muse-scp file.txt muse-agent@<your-laptop-tailscale-name>:~/muse-workspace/
```

**Use Bridge**
```cmd
# Double-click:
bridge\start.bat
# Then open:
http://127.0.0.1:8765
```

**Use Terminal Chat**
```cmd
# Copy terminal\muse.ps1 + terminal\muse.bat to C:\Users\YourName
# Then in cmd, type:
muse
```

**Use VS Code**
- Open VS Code → Remote-SSH → `muse-agent@<your-laptop-tailscale-name>`
- Or open `C:\Users\muse-agent\muse-workspace` locally. Muse edits files there via SSH.

---

## 🐧 Linux

### 1. Install from GitHub

**Option A — Git Clone (Terminal)**
```bash
git clone https://github.com/0x0Abdullah/Muse-Desk.git
cd Muse-Desk
```

**Option B — Download ZIP**
- Go to the repository page on GitHub
- Click **Code → Download ZIP**
- Extract it to your home folder, for example: `~/Muse-Desk`
- Then: `cd ~/Muse-Desk`

> Repository owner: `0x0Abdullah`.

### 2. Set up

**Manual Setup (Terminal with sudo)**

> Do not use `setup/` on Linux or macOS. That folder is Windows only. Use `scripts/unix/install.sh` below.

1. Make the installer executable — **this step is required:**
   ```bash
   chmod +x scripts/unix/install.sh
   ```
   GitHub clone does not keep the executable permission, so without this step you will get `command not found`.
2. Run the installer with your Muse public key:
   ```bash
   sudo ./scripts/unix/install.sh --public-key "ssh-ed25519 AAAA... your-key-here"
   ```
   If you still get `command not found`, run it with bash instead — this works even without executable permission:
   ```bash
   sudo bash scripts/unix/install.sh --public-key "ssh-ed25519 AAAA... your-key-here"
   ```
   - Get the key first: see [Where do I get the Muse public key?](#-where-do-i-get-the-muse-public-key)
   - Ask Muse in chat: *"What is your SSH public key?"*
   - Copy the full line starting with `ssh-ed25519`
   - Never paste a private key
3. Join Tailscale:
   ```bash
   sudo tailscale up
   tailscale ip
   ```
4. Approve the device named `muse` in [Tailscale Admin](https://login.tailscale.com/admin/machines)

**What the installer configures:**
- Tailscale, if missing
- OpenSSH Server, if missing
- User `muse-agent`, with key-only login
- Your Muse public key in `~muse-agent/.ssh/authorized_keys`
- `sshd_config` with a key-only `Match User muse-agent` block
- Workspace: `/home/muse-agent/muse-workspace`

#### ❗ Common errors — Linux

- **"sudo: ./install.sh: command not found" / "sudo: ./scripts/unix/install.sh: command not found"**
  - Cause: The file is there, but it is not executable. GitHub clone loses the executable permission.
  - Fix: Run `chmod +x scripts/unix/install.sh` first, then run the installer again. Or run it with bash, which does not need executable permission:
    ```bash
    sudo bash scripts/unix/install.sh --public-key "ssh-ed25519 AAAA... your-key-here"
    ```

- **"Permission denied" when running `install.sh`**
  - Cause: The script is not executable, or sudo was not used.
  - Fix: Run `chmod +x scripts/unix/install.sh`, then run it with `sudo` if asked.

- **"tailscale: command not found"**
  - Cause: Tailscale is not installed, or not in PATH in this shell.
  - Fix: Install Tailscale for your distribution from https://tailscale.com/download/linux, then open a new Terminal and try again.

- **"Permission denied (publickey)" for `muse-agent`**
  - Cause: Key file permissions or ownership are wrong.
  - Fix: Check ownership and permissions:
    ```bash
    sudo ls -l /home/muse-agent/.ssh/authorized_keys
    sudo chown -R muse-agent:muse-agent /home/muse-agent/.ssh
    sudo chmod 700 /home/muse-agent/.ssh
    sudo chmod 600 /home/muse-agent/.ssh/authorized_keys
    sudo systemctl restart ssh
    ```

- **"sshd will not start after editing sshd_config"**
  - Cause: A syntax error in `/etc/ssh/sshd_config`.
  - Fix: Test the config before restarting:
    ```bash
    sudo sshd -t
    sudo systemctl restart ssh
    ```
  - If `sshd -t` reports an error, fix that line and test again.

- **"Connection refused / timed out"**
  - Cause: SSH is not running, or Tailscale is not connected.
  - Fix: Check both:
    ```bash
    sudo systemctl status ssh
    tailscale status
    tailscale ip
    ```

### 3. Start and use it

**Test the connection**
```bash
sudo systemctl status ssh
tailscale status
```

**Connect from Muse**
```bash
./muse-ssh muse-agent@<your-laptop-tailscale-name> ls -la ~/muse-workspace
./muse-scp file.txt muse-agent@<your-laptop-tailscale-name>:~/muse-workspace/
```

**Use Bridge**
```bash
./bridge/start.sh
# Then open:
# http://127.0.0.1:8765
```

**Use VS Code**
- Open VS Code → Remote-SSH → `muse-agent@<your-laptop-tailscale-name>`
- Or open `/home/muse-agent/muse-workspace` locally.

---

### 🐉 Kali Linux — tested, works

Tested on Kali rolling, 2026-12-03. Install works end-to-end, SSH as `muse-agent` works.

**Install on Kali:**
```bash
git clone https://github.com/0x0Abdullah/Muse-Desk.git
cd Muse-Desk
chmod +x scripts/unix/install.sh
sudo ./scripts/unix/install.sh --public-key "ssh-ed25519 AAAA... your-key-here"
sudo tailscale up
tailscale ip
```

**Kali notes:**
- **"command not found" for `install.sh`:** GitHub clone loses executable permission. Run `chmod +x scripts/unix/install.sh` first. Or run `sudo bash scripts/unix/install.sh --public-key "..."`.
- **Tailscale repo:** The installer detects Debian bullseye on Kali rolling. It installs Tailscale 1.104.7 and works. Ignore the bullseye name.
- **OpenSSH messages:** You may see `ssh.service is a disabled or a static unit not running, not starting it`. The installer still enables SSH. Check with `sudo systemctl status ssh`.
- **Bridge:** No double-click way on Kali yet. Run `cd ~/Muse-Desk/bridge && chmod +x start.sh && ./start.sh`, then open http://127.0.0.1:8765 in your browser.
- **Terminal Chat:** Run `python3 muse.py` from the `terminal/` folder to open it. In Scoped mode, Muse can only read files in `/home/muse-agent/muse-workspace/`, not in your home folder. To chat in the terminal on Kali, copy `muse.py` to the workspace and run it there as `muse-agent`:
  ```bash
  sudo cp ~/Muse-Desk/terminal/muse.py /home/muse-agent/muse-workspace/
  sudo chown muse-agent:muse-agent /home/muse-agent/muse-workspace/muse.py
  sudo -u muse-agent python3 /home/muse-agent/muse-workspace/muse.py
  ```

---

## 🍎 macOS

### 1. Install from GitHub

**Option A — Git Clone (Terminal)**
```bash
git clone https://github.com/0x0Abdullah/Muse-Desk.git
cd Muse-Desk
```

**Option B — Download ZIP**
- Go to the repository page on GitHub
- Click **Code → Download ZIP**
- Extract it to your home folder, for example: `~/Muse-Desk`
- Then: `cd ~/Muse-Desk`

> Repository owner: `0x0Abdullah`.

### 2. Set up

**Manual Setup (Terminal with sudo)**

> Do not use `setup/` on Linux or macOS. That folder is Windows only. Use `scripts/unix/install.sh` below.

1. Make the installer executable — **this step is required:**
   ```bash
   chmod +x scripts/unix/install.sh
   ```
   GitHub clone does not keep the executable permission, so without this step you will get `command not found`.
2. Run the installer with your Muse public key:
   ```bash
   sudo ./scripts/unix/install.sh --public-key "ssh-ed25519 AAAA... your-key-here"
   ```
   If you still get `command not found`, run it with bash instead — this works even without executable permission:
   ```bash
   sudo bash scripts/unix/install.sh --public-key "ssh-ed25519 AAAA... your-key-here"
   ```
   - Get the key first: see [Where do I get the Muse public key?](#-where-do-i-get-the-muse-public-key)
   - Ask Muse in chat: *"What is your SSH public key?"*
   - Copy the full line starting with `ssh-ed25519`
   - Never paste a private key
3. Join Tailscale:
   ```bash
   sudo tailscale up
   tailscale ip
   ```
   - If Tailscale was installed from the App Store, open the Tailscale app and sign in there instead.
4. Approve the device named `muse` in [Tailscale Admin](https://login.tailscale.com/admin/machines)

**What the installer configures:**
- Tailscale, if missing
- OpenSSH Server, via macOS Remote Login if needed
- User `muse-agent`, with key-only login
- Your Muse public key in `~muse-agent/.ssh/authorized_keys`
- `sshd_config` with a key-only `Match User muse-agent` block
- Workspace: `/Users/muse-agent/muse-workspace`

#### ❗ Common errors — macOS

- **"sudo: ./install.sh: command not found" / "sudo: ./scripts/unix/install.sh: command not found"**
  - Cause: The file is there, but it is not executable. GitHub clone loses the executable permission.
  - Fix: Run `chmod +x scripts/unix/install.sh` first, then run the installer again. Or run it with bash, which does not need executable permission:
    ```bash
    sudo bash scripts/unix/install.sh --public-key "ssh-ed25519 AAAA... your-key-here"
    ```

- **"Permission denied" when running `install.sh`**
  - Cause: The script is not executable, or sudo was not used.
  - Fix: Run `chmod +x scripts/unix/install.sh`, then run it with `sudo` if asked.

- **"tailscale: command not found"**
  - Cause: Tailscale was installed from the App Store, which does not add the CLI to PATH.
  - Fix: Use the Tailscale app to sign in, or install the CLI version from https://tailscale.com/download/macos, then open a new Terminal.

- **"Permission denied (publickey)" for `muse-agent`**
  - Cause: Key file permissions or ownership are wrong.
  - Fix: Check ownership and permissions:
    ```bash
    sudo ls -l /Users/muse-agent/.ssh/authorized_keys
    sudo chown -R muse-agent:staff /Users/muse-agent/.ssh
    sudo chmod 700 /Users/muse-agent/.ssh
    sudo chmod 600 /Users/muse-agent/.ssh/authorized_keys
    ```

- **"Remote Login is off / Connection refused"**
  - Cause: macOS Remote Login (SSH) is not enabled.
  - Fix: Go to **System Settings → General → Sharing → Remote Login**, turn it on. Or run:
    ```bash
    sudo systemsetup -setremotelogin on
    ```

- **"sshd will not start after editing sshd_config"**
  - Cause: A syntax error in `/etc/ssh/sshd_config`.
  - Fix: Test the config, then restart Remote Login:
    ```bash
    sudo /usr/sbin/sshd -t
    sudo systemsetup -setremotelogin off
    sudo systemsetup -setremotelogin on
    ```

### 3. Start and use it

**Test the connection**
```bash
tailscale status
tailscale ip
```

**Connect from Muse**
```bash
./muse-ssh muse-agent@<your-laptop-tailscale-name> ls -la ~/muse-workspace
./muse-scp file.txt muse-agent@<your-laptop-tailscale-name>:~/muse-workspace/
```

**Use Bridge**
```bash
./bridge/start.sh
# Then open:
# http://127.0.0.1:8765
```

**Use VS Code**
- Open VS Code → Remote-SSH → `muse-agent@<your-laptop-tailscale-name>`
- Or open `/Users/muse-agent/muse-workspace` locally.

---

## 🎛️ Bridge Control Panel

- **Location:** `http://127.0.0.1:8765` — localhost only, never on the internet
- **Start:** Windows: double-click `bridge\start.bat` — Linux / macOS: `./bridge/start.sh`

**What is inside Bridge:**
- **Status** — Tailscale, SSH, Muse device, workspace
- **Scope** — Workspace only, Workspace + Desktop, Workspace + Projects, Full access
- **Quick actions** — Open workspace, Restart SSH, Test Terminal Chat
- **Terminal Chat** — Last terminal messages
- **Themes** — Dark, Light Clean, Neon Cyber, Sunset Glass, Playful Bento
- **Key** — Save, copy, or clear your Muse public key
- **Folders** — Add, remove, or open folders Muse may touch
- **Setup Wizard** — 6 steps, at `/setup`
- **Revoke** — One click to remove access
- **Log** — Reload or clear

Bridge never runs the installer itself, and never sends files anywhere.

---

## ⌨️ Terminal Chat

- **Windows:** Copy `terminal\muse.ps1` + `terminal\muse.bat` to `C:\Users\YourName`, open cmd, type `muse`
- **Prompts:** `Me:` in green, `Muse:` in cyan
- **Use:** Type a question, press Enter. Muse answers in ~5–10 seconds. Type `/exit` to quit.
- **Python version:** `terminal/muse.py` — same chat, needs Python installed.

---

## 🔒 Modes and Scope

| Mode | Who Muse logs in as | Use for |
|------|---------------------|---------|
| **Scoped — default** | `muse-agent` | Daily work, workspace only |
| **Full — opt-in** | Your own user account | Existing projects, only when needed |

- Scoped means only the folders in Scope, read + write. Everything else: no access.
- Full means everything your user account can do. Use Full only when you need it.
- See [`SECURITY.md`](SECURITY.md) before Full mode.

---

## ↩️ Revoke Access

**Windows, as Administrator:**
```powershell
.\scripts\windows\Uninstall-Muse-Desk.ps1
```

**Linux / macOS:**
```bash
./scripts/unix/uninstall.sh
```

Then, in [Tailscale Admin](https://login.tailscale.com/admin/machines), remove the device named `muse`.

---

## 🔐 Security

- Key-only SSH, no passwords
- No ports open to the internet, SSH listens on Tailscale only
- Private key never leaves Muse
- Firewall: port 22 open only from Tailscale (`100.64.0.0/10`)
- See [`SECURITY.md`](SECURITY.md) for the full threat model

---

## 📁 Repository Structure

```
.
├── README.md
├── SECURITY.md
├── LICENSE
├── setup/                     # Windows only — One-Click Setup, ignore on Linux / macOS
│   ├── OneClick-Setup.bat
│   └── OneClick-Setup.ps1
├── scripts/
│   ├── windows/
│   └── unix/
├── bridge/
├── terminal/
├── muse-side/                 # Muse only — ignore it on your computer, do not run anything here
└── docs/
```

---

## ❓ Frequently Asked Questions

**How do I connect Muse to my laptop?**
- Download Muse-Desk, run One-Click Setup on Windows, paste your Muse public key, sign in to Tailscale, and approve the `muse` device. See [Windows](#-windows).

**How do I give Muse access to my PC?**
- Muse-Desk creates a dedicated `muse-agent` user with key-only SSH, over your private Tailscale network. No passwords, no open ports. See [Modes and Scope](#-modes-and-scope).

**Does Muse-Desk work on Windows, Linux, and macOS?**
- Yes. Windows 10/11, Ubuntu / Debian / Fedora / Arch, and macOS 13+. Each OS has its own install, setup, and troubleshooting steps above.

**Is it safe to give Muse SSH access?**
- Yes, when set up as described. Key-only SSH, Tailscale-only, scoped user by default, revocable in 1 minute. Read [Security](#-security) and [`SECURITY.md`](SECURITY.md).

**Can I use Muse-Desk with VS Code?**
- Yes. Open VS Code → Remote-SSH → `muse-agent@<your-laptop-tailscale-name>`, or open the workspace folder locally.

**How do I revoke Muse access?**
- Run the uninstaller, or remove the `muse` device in Tailscale Admin. See [Revoke Access](#-revoke-access).

**Do I need to open ports or use a public IP?**
- No. Muse-Desk uses Tailscale only. No port forwarding, no public IP, no router changes.

## 🙏 Thank you

Thank you for using Muse-Desk. If you liked it, please ⭐ **star this repo on GitHub** — it helps other people find it.

If you tried it, please share your experience in Issues — what worked, what did not, and what you would improve. Your testing and reviews help make this better for everyone.
