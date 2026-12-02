#!/usr/bin/env bash
# Muse-Desk — macOS + Linux uninstaller
# Removes muse-agent user, its key, and SSH config. Leaves Tailscale installed
# unless --remove-tailscale is passed.
set -euo pipefail

REMOVE_TAILSCALE=false
KEEP_WORKSPACE=false
while [[ $# -gt 0 ]]; do
  case "$1" in
    --remove-tailscale) REMOVE_TAILSCALE=true; shift ;;
    --keep-workspace) KEEP_WORKSPACE=true; shift ;;
    *) echo "Unknown argument: $1" >&2; exit 1 ;;
  esac
done

OS="$(uname -s)"
SUDO=""; [[ "$(id -u)" -ne 0 ]] && SUDO="sudo"
echo "==> Removing Muse-Desk ($OS)"

# Remove sshd config
if [[ "$OS" == "Darwin" ]]; then
  # Best-effort: strip the Muse Match block from /etc/ssh/sshd_config
  if $SUDO grep -q "Match User muse-agent" /etc/ssh/sshd_config 2>/dev/null; then
    $SUDO cp /etc/ssh/sshd_config "/etc/ssh/sshd_config.bak-$(date +%Y%m%d-%H%M%S)"
    # macOS ships BSD sed; use a Python one-liner for a safe multi-line strip
    $SUDO python3 -c "
import re
p='/etc/ssh/sshd_config'
t=open(p).read()
t=re.sub(r'\n# Muse-Desk\nMatch User muse-agent\n(?:  .*\n)+', '\n', t)
open(p,'w').write(t)
"
    echo "  OK: Removed Match block from sshd_config"
    $SUDO launchctl kickstart -k system/com.openssh.sshd 2>/dev/null || true
  fi
else
  $SUDO rm -f /etc/ssh/sshd_config.d/muse-agent.conf
  $SUDO sshd -t 2>/dev/null || true
  $SUDO systemctl reload ssh 2>/dev/null || $SUDO systemctl reload sshd 2>/dev/null || true
  echo "  OK: Removed /etc/ssh/sshd_config.d/muse-agent.conf"
fi

# Remove user
if id muse-agent >/dev/null 2>&1; then
  HOME_DIR="$(eval echo "~muse-agent")"
  if [[ "$OS" == "Darwin" ]]; then
    $SUDO dscl . -delete "/Users/muse-agent"
  else
    $SUDO userdel -r muse-agent 2>/dev/null || $SUDO userdel muse-agent
  fi
  echo "  OK: Removed user muse-agent"
  if [[ "$KEEP_WORKSPACE" == false && -d "$HOME_DIR" ]]; then
    $SUDO rm -rf "$HOME_DIR"
    echo "  OK: Removed $HOME_DIR"
  fi
else
  echo "  OK: User muse-agent not found (already removed)"
  echo "  Note: if you used --mode full, remove the key manually from ~/.ssh/authorized_keys"
fi

if [[ "$REMOVE_TAILSCALE" == true ]]; then
  if [[ "$OS" == "Darwin" ]]; then
    brew uninstall tailscale 2>/dev/null || echo "  !! Remove Tailscale manually from Applications."
  else
    $SUDO apt-get remove -y tailscale 2>/dev/null || $SUDO dnf remove -y tailscale 2>/dev/null || echo "  !! Remove Tailscale manually."
  fi
fi

echo ""
echo "Done. Also remove the 'muse' device in https://login.tailscale.com/admin/machines"
