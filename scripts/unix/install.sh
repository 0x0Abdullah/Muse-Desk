#!/usr/bin/env bash
# Muse-Desk — macOS + Linux installer
# Usage:
#   ./install.sh --public-key "ssh-ed25519 AAAA... muse"
#   ./install.sh --public-key "ssh-ed25519 AAAA..." --mode full
#   ./install.sh --public-key-file ~/.ssh/muse.pub
#
# Default is Scoped: dedicated user `muse-agent`, key-only SSH, workspace
# ~/muse-workspace. See SECURITY.md before --mode full.
set -euo pipefail

PUBLIC_KEY=""
PUBLIC_KEY_FILE=""
MODE="scoped"
WORKSPACE=""

usage() {
  echo "Usage: $0 --public-key \"ssh-ed25519 AAAA...\" [--mode scoped|full] [--workspace PATH]"
  echo "   or: $0 --public-key-file PATH [--mode scoped|full]"
  exit 1
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --public-key) PUBLIC_KEY="$2"; shift 2 ;;
    --public-key-file) PUBLIC_KEY_FILE="$2"; shift 2 ;;
    --mode) MODE="$2"; shift 2 ;;
    --workspace) WORKSPACE="$2"; shift 2 ;;
    -h|--help) usage ;;
    *) echo "Unknown argument: $1" >&2; usage ;;
  esac
done

if [[ -n "$PUBLIC_KEY_FILE" ]]; then
  [[ -f "$PUBLIC_KEY_FILE" ]] || { echo "Public key file not found: $PUBLIC_KEY_FILE" >&2; exit 1; }
  PUBLIC_KEY="$(cat "$PUBLIC_KEY_FILE")"
fi

# Never accept a private key.
if echo "$PUBLIC_KEY" | grep -q "BEGIN.*PRIVATE KEY"; then
  echo "ERROR: That looks like a PRIVATE key. Only paste a PUBLIC key starting with ssh-ed25519 / ssh-rsa." >&2
  exit 1
fi
if ! echo "$PUBLIC_KEY" | grep -Eq '^(ssh-ed25519|ssh-rsa|ecdsa-sha2-nistp256) [A-Za-z0-9+/=]+( .+)?$'; then
  echo "ERROR: Public key does not look like an SSH public key. Expected: ssh-ed25519 AAAA... [comment]" >&2
  exit 1
fi
PUBLIC_KEY="$(echo "$PUBLIC_KEY" | tr -d '\r\n')"

if [[ "$MODE" != "scoped" && "$MODE" != "full" ]]; then
  echo "ERROR: --mode must be scoped or full" >&2; exit 1
fi

OS="$(uname -s)"
echo "==> Muse-Desk installer — OS=$OS Mode=$MODE"

if [[ "$MODE" == "scoped" ]]; then
  USERNAME="muse-agent"
  if [[ -z "$WORKSPACE" ]]; then
    if [[ "$OS" == "Darwin" ]]; then WORKSPACE="/Users/muse-agent/muse-workspace";
    else WORKSPACE="/home/muse-agent/muse-workspace"; fi
  fi
else
  USERNAME="$(whoami)"
  if [[ -z "$WORKSPACE" ]]; then WORKSPACE="$HOME/muse-workspace"; fi
  echo "!! Full mode: Muse will log in as $USERNAME with that user's full permissions. See SECURITY.md."
fi
USER_HOME="$(eval echo "~$USERNAME")"
echo "    User: $USERNAME  Home: $USER_HOME  Workspace: $WORKSPACE"

need_sudo() {
  if [[ "$(id -u)" -ne 0 ]]; then
    if command -v sudo >/dev/null 2>&1; then echo "sudo"; else echo ""; fi
  else echo ""; fi
}
SUDO="$(need_sudo)"
if [[ "$(id -u)" -ne 0 && -z "$SUDO" ]]; then
  echo "ERROR: Run as root or with sudo available." >&2; exit 1
fi

# --- 1. Tailscale ---
echo "==> Checking Tailscale"
if command -v tailscale >/dev/null 2>&1; then
  echo "  OK: Tailscale already installed: $(tailscale version | head -n1)"
else
  echo "  Installing Tailscale..."
  if [[ "$OS" == "Darwin" ]]; then
    if command -v brew >/dev/null 2>&1; then brew install tailscale;
    else echo "  !! Install Tailscale from https://tailscale.com/download/mac then run 'tailscale up'." >&2; fi
  else
    curl -fsSL https://tailscale.com/install.sh | $SUDO sh
  fi
fi

# --- 2. OpenSSH server ---
echo "==> Checking OpenSSH Server"
if [[ "$OS" == "Darwin" ]]; then
  # macOS ships sshd; enable Remote Login
  $SUDO systemsetup -setremotelogin on || true
  echo "  OK: Remote Login (sshd) enabled on macOS."
else
  if command -v apt-get >/dev/null 2>&1; then
    $SUDO apt-get update -qq && $SUDO apt-get install -y -qq openssh-server
  elif command -v dnf >/dev/null 2>&1; then
    $SUDO dnf install -y -q openssh-server
  elif command -v pacman >/dev/null 2>&1; then
    $SUDO pacman -Sy --noconfirm openssh
  else
    echo "  !! Unknown package manager — install openssh-server manually." >&2
  fi
  $SUDO systemctl enable --now ssh 2>/dev/null || $SUDO systemctl enable --now sshd 2>/dev/null || $SUDO service ssh start 2>/dev/null || true
  echo "  OK: OpenSSH Server installed/enabled."
fi

# --- 3. User (Scoped only) ---
if [[ "$MODE" == "scoped" ]]; then
  echo "==> Creating user muse-agent"
  if id "$USERNAME" >/dev/null 2>&1; then
    echo "  OK: User muse-agent already exists."
  else
    if [[ "$OS" == "Darwin" ]]; then
      # macOS: create a standard user with a random password, then disable password login via sshd Match block below.
      $SUDO dscl . -create "/Users/$USERNAME"
      $SUDO dscl . -create "/Users/$USERNAME" UserShell /bin/zsh
      $SUDO dscl . -create "/Users/$USERNAME" RealName "Muse Agent"
      $SUDO dscl . -create "/Users/$USERNAME" UniqueID 509
      $SUDO dscl . -create "/Users/$USERNAME" PrimaryGroupID 20
      $SUDO dscl . -create "/Users/$USERNAME" NFSHomeDirectory "/Users/$USERNAME"
      $SUDO dscl . -passwd "/Users/$USERNAME" "$(openssl rand -base64 24)"
      $SUDO createhomedir -c -u "$USERNAME" >/dev/null 2>&1 || true
    else
      $SUDO useradd -m -s /bin/bash -c "Muse Agent" "$USERNAME"
      $SUDO passwd -l "$USERNAME"  # lock password login; key-only via sshd
    fi
    echo "  OK: Created user muse-agent (password locked, key-only)."
  fi
  USER_HOME="$(eval echo "~$USERNAME")"
fi

# --- 4. authorized_keys ---
echo "==> Installing public key for $USERNAME"
$SUDO mkdir -p "$USER_HOME/.ssh"
# Append only if not already present
if $SUDO test -f "$USER_HOME/.ssh/authorized_keys" && $SUDO grep -qxF "$PUBLIC_KEY" "$USER_HOME/.ssh/authorized_keys"; then
  echo "  OK: Public key already present."
else
  echo "$PUBLIC_KEY" | $SUDO tee -a "$USER_HOME/.ssh/authorized_keys" >/dev/null
  echo "  OK: Added public key."
fi
$SUDO chmod 700 "$USER_HOME/.ssh"
$SUDO chmod 600 "$USER_HOME/.ssh/authorized_keys"
$SUDO chown -R "$USERNAME:$(id -gn "$USERNAME")" "$USER_HOME/.ssh" 2>/dev/null || $SUDO chown -R "$USERNAME" "$USER_HOME/.ssh"
echo "  OK: Locked down .ssh permissions (700/600)."

# --- 5. sshd config: key-only for muse-agent ---
echo "==> Configuring sshd (key-only for $USERNAME)"
if [[ "$OS" == "Darwin" ]]; then
  SSHD_CONFIG="/etc/ssh/sshd_config"
  # macOS: append Match block if missing (backup first)
  if ! $SUDO grep -q "Match User $USERNAME" "$SSHD_CONFIG" 2>/dev/null; then
    $SUDO cp "$SSHD_CONFIG" "$SSHD_CONFIG.bak-$(date +%Y%m%d-%H%M%S)"
    printf '\n# Muse-Desk\nMatch User %s\n  PubkeyAuthentication yes\n  PasswordAuthentication no\n' "$USERNAME" | $SUDO tee -a "$SSHD_CONFIG" >/dev/null
  fi
  $SUDO launchctl kickstart -k system/com.openssh.sshd 2>/dev/null || true
else
  CONF_DIR="/etc/ssh/sshd_config.d"
  $SUDO mkdir -p "$CONF_DIR"
  printf 'Match User %s\n  PubkeyAuthentication yes\n  PasswordAuthentication no\n' "$USERNAME" | $SUDO tee "$CONF_DIR/muse-agent.conf" >/dev/null
  $SUDO sshd -t
  $SUDO systemctl reload ssh 2>/dev/null || $SUDO systemctl reload sshd 2>/dev/null || $SUDO service ssh reload 2>/dev/null || true
fi
echo "  OK: sshd configured and reloaded."

# --- 6. Workspace ---
echo "==> Creating workspace $WORKSPACE"
$SUDO mkdir -p "$WORKSPACE"
$SUDO chown "$USERNAME:$(id -gn "$USERNAME")" "$WORKSPACE" 2>/dev/null || $SUDO chown "$USERNAME" "$WORKSPACE"
echo "Muse workspace. Muse works here via SSH as $USERNAME. Files you put here are visible to Muse." | $SUDO tee "$WORKSPACE/README.txt" >/dev/null
$SUDO chown "$USERNAME:$(id -gn "$USERNAME")" "$WORKSPACE/README.txt" 2>/dev/null || true
echo "  OK: Workspace ready."

echo ""
echo "========================================"
echo " Muse-Desk installed ($OS, $MODE)"
echo "========================================"
echo " User:      $USERNAME"
echo " Workspace: $WORKSPACE"
if command -v tailscale >/dev/null 2>&1; then
  tailscale ip 2>/dev/null | sed 's/^/ Tailscale IP: /' || true
fi
echo ""
echo " Next steps:"
echo "  1. tailscale up   (if not already connected, approve in Tailscale admin)"
echo "  2. Tell Muse: your Tailscale hostname/IP + user $USERNAME"
echo "  3. Muse connects with:  muse-ssh $USERNAME@<tailscale-name>"
echo "  4. To revoke: ./uninstall.sh  + remove 'muse' in Tailscale admin"
echo ""
