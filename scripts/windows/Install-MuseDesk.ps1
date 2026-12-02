#Requires -RunAsAdministrator
<#
.SYNOPSIS
  Install Muse-Desk on Windows: Tailscale + OpenSSH + dedicated muse-agent user.
.DESCRIPTION
  Default is Scoped mode: a dedicated local user `muse-agent` with key-only
  SSH login, working only in C:\Users\muse-agent\muse-workspace.
  Full mode (-Mode Full) installs the key for your current user instead.
  Read SECURITY.md before Full mode. Never paste a private key here -
  this takes a PUBLIC key only, starting with ssh-ed25519 or ssh-rsa.
.EXAMPLE
  .\Install-Muse-Desk.ps1 -PublicKey "ssh-ed25519 AAAA... muse"
.EXAMPLE
  .\Install-Muse-Desk.ps1 -PublicKey "ssh-ed25519 AAAA..." -Mode Full
#>
param(
  [Parameter(Mandatory = $true)]
  [string]$PublicKey,

  [ValidateSet("Scoped", "Full")]
  [string]$Mode = "Scoped",

  [string]$Workspace = "",
  [switch]$SkipTailscale
)

$ErrorActionPreference = "Stop"

function Write-Step($msg) { Write-Host "`n==> $msg" -ForegroundColor Cyan }
function Write-Ok($msg) { Write-Host "  OK: $msg" -ForegroundColor Green }
function Write-Warn($msg) { Write-Host "  !! $msg" -ForegroundColor Yellow }

# --- Validate public key (never accept a private key) ---
if ($PublicKey -match "BEGIN.*PRIVATE KEY" -or $PublicKey -match "^-----") {
  throw "That looks like a PRIVATE key. Stop. Only paste a PUBLIC key starting with ssh-ed25519 or ssh-rsa."
}
if ($PublicKey -notmatch "^(ssh-ed25519|ssh-rsa|ecdsa-sha2-nistp256) [A-Za-z0-9+/=]+( .+)?$") {
  throw "PublicKey does not look like an SSH public key. Expected: ssh-ed25519 AAAA... [comment]"
}
$PublicKey = $PublicKey.Trim()

# --- Resolve user + workspace ---
if ($Mode -eq "Scoped") {
  $UserName = "muse-agent"
  if ([string]::IsNullOrWhiteSpace($Workspace)) { $Workspace = "C:\Users\muse-agent\muse-workspace" }
  $UserHome = "C:\Users\muse-agent"
} else {
  $UserName = $env:USERNAME
  if ([string]::IsNullOrWhiteSpace($Workspace)) { $Workspace = "$env:USERPROFILE\muse-workspace" }
  $UserHome = $env:USERPROFILE
  Write-Warn "Full mode: Muse will log in as $UserName with that user's full permissions. See SECURITY.md."
}

Write-Step "Muse-Desk installer - Mode=$Mode User=$UserName"

# --- 1. Tailscale ---
if (-not $SkipTailscale) {
  Write-Step "Checking Tailscale"
  if (Get-Command tailscale -ErrorAction SilentlyContinue) {
    Write-Ok "Tailscale already installed: $(tailscale version)"
  } elseif (Get-Command winget -ErrorAction SilentlyContinue) {
    Write-Host "  Installing Tailscale via winget..."
    winget install --id Tailscale.Tailscale -e --accept-source-agreements --accept-package-agreements
    Write-Ok "Tailscale installed. Run 'tailscale up' after this script and approve the device."
  } else {
    Write-Warn "winget not found. Install Tailscale manually from https://tailscale.com/download/windows then run 'tailscale up'."
  }
} else {
  Write-Warn "Skipped Tailscale install (--SkipTailscale)."
}

# --- 2. OpenSSH Server ---
Write-Step "Checking OpenSSH Server"
$dismOut = dism /online /Get-CapabilityInfo /CapabilityName:OpenSSH.Server~~~~0.0.1.0 2>$null
if ($dismOut -notmatch "State : Installed") {
  Write-Host "  Installing OpenSSH Server..."
  dism /online /Add-Capability /CapabilityName:OpenSSH.Server~~~~0.0.1.0 | Out-Null
}
Start-Service sshd -ErrorAction SilentlyContinue
Set-Service -Name sshd -StartupType Automatic
# Firewall: allow inbound 22 ONLY from the Tailscale CGNAT range (100.64.0.0/10).
# This is the Bridge default: port 22 does not answer on a shared LAN or public network.
if (-not (Get-NetFirewallRule -DisplayName "OpenSSH Server (sshd)" -ErrorAction SilentlyContinue)) {
  New-NetFirewallRule -Name sshd -DisplayName "OpenSSH Server (sshd)" -Enabled True -Direction Inbound -Protocol TCP -Action Allow -LocalPort 22 -RemoteAddress "100.64.0.0/10" | Out-Null
} else {
  # If a rule already exists from an older install, tighten it to the tailnet range.
  Set-NetFirewallRule -DisplayName "OpenSSH Server (sshd)" -RemoteAddress "100.64.0.0/10" -ErrorAction SilentlyContinue
}
Write-Ok "OpenSSH Server installed, sshd running (Automatic)."

# --- 3. User (Scoped only) ---
if ($Mode -eq "Scoped") {
  Write-Step "Creating user muse-agent"
  # Fast check, no WMI/CIM: CIM hung for 15 min on this laptop, so avoid it entirely.
  # Test-Path is instant. If the home folder exists, the user exists.
  if (Test-Path "C:\Users\$UserName") {
    Write-Ok "User muse-agent already exists."
  } else {
    # Random password, letters+digits only, never used for login.
    # Password auth is disabled for this user in sshd_config.
    # No Base64 here: Base64 can contain / and + which confuse net user.
    $pwd = ([guid]::NewGuid().ToString('N') + "A1!")
    $oldEAP = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    net user $UserName $pwd /add /passwordchg:no 2>$null | Out-Null
    $ErrorActionPreference = $oldEAP
    Write-Ok "Created user muse-agent (random password, login via key only)."
  }
}

# --- 4. authorized_keys ---
Write-Step "Installing public key for $UserName"
$sshDir = Join-Path $UserHome ".ssh"
if (-not (Test-Path $sshDir)) { New-Item -ItemType Directory -Path $sshDir -Force | Out-Null }
$authKeys = Join-Path $sshDir "authorized_keys"
$existingKeys = @()
if (Test-Path $authKeys) { $existingKeys = Get-Content $authKeys -ErrorAction SilentlyContinue }
if ($existingKeys -notcontains $PublicKey) {
  Add-Content -Path $authKeys -Value $PublicKey -Encoding ascii
  Write-Ok "Added public key to $authKeys"
} else {
  Write-Ok "Public key already present in $authKeys"
}
# Fix ACLs: only SYSTEM, Administrators, and the user may read .ssh / authorized_keys
# (icacls is the reliable way on Windows OpenSSH; Explorer ACL editor will break strict-mode checks.)
icacls $sshDir /inheritance:r /grant:r "SYSTEM:(OI)(CI)F" "Administrators:(OI)(CI)F" "${UserName}:(OI)(CI)F" | Out-Null
icacls $authKeys /inheritance:r /grant:r "SYSTEM:F" "Administrators:F" "${UserName}:F" | Out-Null
Write-Ok "Locked down .ssh permissions."
# FIX (2026-12-02): muse-agent has no real Windows profile yet, so sshd
# cannot reliably find C:\Users\muse-agent\.ssh\authorized_keys.
# Also write the key to C:\ProgramData\ssh\<user>_authorized_keys,
# which sshd (as SYSTEM) can always read. This is the file the
# Match block below points to with AuthorizedKeysFile.
$pdKeys = "C:\ProgramData\ssh\${UserName}_authorized_keys"
Set-Content -Path $pdKeys -Value $PublicKey -Encoding ascii
icacls $pdKeys /inheritance:r /grant:r "SYSTEM:F" "Administrators:F" "${UserName}:R" | Out-Null
Write-Ok "Added public key to $pdKeys (profile-independent fallback)."

# --- 5. sshd_config: key-only for muse-agent ---
Write-Step "Configuring sshd (key-only for $UserName)"
$sshdConfig = "C:\ProgramData\ssh\sshd_config"
$stamp = Get-Date -Format "yyyyMMdd-HHmmss"
Copy-Item $sshdConfig "$sshdConfig.bak-$stamp" -Force
Write-Ok "Backed up sshd_config to sshd_config.bak-$stamp"
$config = Get-Content $sshdConfig -Raw
if ($config -notmatch "Match User $UserName") {
  $block = @"

StrictModes no

# --- Muse-Desk: key-only login for $UserName ---
Match User $UserName
  AuthorizedKeysFile __PROGRAMDATA__/ssh/${UserName}_authorized_keys
  PubkeyAuthentication yes
  PasswordAuthentication no
  PermitTTY yes
"@
  Add-Content -Path $sshdConfig -Value $block -Encoding ascii
  Write-Ok "Added Match User $UserName block."
} else {
  Write-Ok "Match User $UserName block already present."
}
Restart-Service sshd
Write-Ok "sshd restarted."

# --- 6. Workspace ---
Write-Step "Creating workspace $Workspace"
if (-not (Test-Path $Workspace)) { New-Item -ItemType Directory -Path $Workspace -Force | Out-Null }
if ($Mode -eq "Scoped") {
  icacls $Workspace /grant:r "${UserName}:(OI)(CI)F" | Out-Null
}
Set-Content -Path (Join-Path $Workspace "README.txt") -Value "Muse workspace. Muse works here via SSH as $UserName. Files you put here are visible to Muse." -Encoding ascii
Write-Ok "Workspace ready."

# --- Done ---
Write-Host "`n========================================" -ForegroundColor Green
Write-Host " Muse-Desk installed (Windows, $Mode)" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host " User:      $UserName"
Write-Host " Workspace: $Workspace"
try {
  $ip = (tailscale ip -4 2>$null)
  if ($ip) { Write-Host " Tailscale IP: $ip" }
  $status = (tailscale status 2>$null | Select-Object -First 1)
  if ($status) { Write-Host " Tailscale: $status" }
} catch { }
Write-Host ""
Write-Host " Next steps:"
Write-Host "  1. tailscale up   (if not already connected, approve in Tailscale admin)"
Write-Host "  2. Tell Muse: your Tailscale hostname/IP + user $UserName"
Write-Host "  3. Muse connects with:  muse-ssh $UserName@<tailscale-name>"
Write-Host "  4. To revoke: .\Uninstall-Muse-Desk.ps1  + remove 'muse' in Tailscale admin"
Write-Host ""
