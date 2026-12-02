# Muse-Desk - One-Click Setup (Windows)
# Double-click OneClick-Setup.bat. It will ask for Admin (UAC), then do everything.
# Steps: Tailscale, OpenSSH, muse-agent user, key, sshd_config, firewall, workspace, Bridge.
# You only have to: paste your Muse public key, sign in to Tailscale when it opens.
# ASCII only, UTF-8 with BOM, CRLF - PowerShell 5.1 safe.

# --- Self-elevate to Admin ---
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "Requesting Administrator rights..." -ForegroundColor Yellow
    Start-Process powershell -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"" -Verb RunAs
    exit
}
$ErrorActionPreference = "Stop"
function Ok($m) { Write-Host "[OK] $m" -ForegroundColor Green }
function Step($m) { Write-Host "`n=== $m ===" -ForegroundColor Cyan }
function Warn($m) { Write-Host "[!] $m" -ForegroundColor Yellow }

Step "1. Muse public key"
Write-Host "Ask Muse in chat: What is your SSH public key?"
Write-Host "Paste the line starting with ssh-ed25519, then press Enter."
$PublicKey = Read-Host "Muse public key"
$PublicKey = $PublicKey.Trim()
if (-not $PublicKey.StartsWith("ssh-ed25519 ")) {
    Write-Host "That does not look like a Muse public key. It must start with ssh-ed25519." -ForegroundColor Red
    Read-Host "Press Enter to close"
    exit 1
}
if ($PublicKey -match "PRIVATE KEY") {
    Write-Host "That is a private key. Never paste a private key." -ForegroundColor Red
    Read-Host "Press Enter to close"
    exit 1
}
Ok "Key looks good."

Step "2. Tailscale"
$tailscale = Get-Command tailscale -ErrorAction SilentlyContinue
if (-not $tailscale) {
    $winget = Get-Command winget -ErrorAction SilentlyContinue
    if ($winget) {
        Write-Host "Installing Tailscale with winget, this takes a minute..." -ForegroundColor Yellow
        winget install Tailscale.Tailscale --accept-source-agreements --accept-package-agreements
        $env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")
    } else {
        Warn "winget not found. Opening Tailscale download page - install it, then run this setup again."
        Start-Process "https://tailscale.com/download/windows"
        Read-Host "Press Enter after you install Tailscale, then run this setup again to continue"
        exit 0
    }
}
Ok "Tailscale found."
Write-Host "Opening Tailscale - sign in with your Tailscale account when it asks." -ForegroundColor Yellow
Start-Process "tailscale" -ArgumentList "up" -ErrorAction SilentlyContinue
Write-Host "If Tailscale asks you to sign in, do that now, then come back here." -ForegroundColor Yellow
Read-Host "Press Enter after you signed in to Tailscale (or if you were already signed in)"

Step "3. OpenSSH Server"
Write-Host "Installing OpenSSH Server, this takes a minute..." -ForegroundColor Yellow
dism /Online /Add-Capability /CapabilityName:OpenSSH.Server~~~~0.0.1.0 | Out-Null
Set-Service sshd -StartupType Automatic -ErrorAction SilentlyContinue
Start-Service sshd -ErrorAction SilentlyContinue
Ok "OpenSSH Server installed, sshd running."

Step "4. muse-agent user and key"
$UserName = "muse-agent"
$UserHome = "C:\Users\$UserName"
if (-not (Test-Path "C:\Users\$UserName")) {
    $guid = [guid]::NewGuid().ToString("N")
    $pwd = ($guid.Substring(0,20) -replace "[^a-zA-Z0-9]", "x") + "A1!"
    $oldEAP = $ErrorActionPreference; $ErrorActionPreference = "Continue"
    net user $UserName $pwd /add /passwordchg:no 2>$null | Out-Null
    $ErrorActionPreference = $oldEAP
    Ok "Created user muse-agent."
} else {
    Ok "User muse-agent already exists."
}
$sshDir = Join-Path $UserHome ".ssh"
if (-not (Test-Path $sshDir)) { New-Item -ItemType Directory -Path $sshDir -Force | Out-Null }
$authKeys = Join-Path $sshDir "authorized_keys"
Set-Content -Path $authKeys -Value $PublicKey -Encoding ascii
icacls $sshDir /inheritance:r /grant:r "SYSTEM:(OI)(CI)F" "Administrators:(OI)(CI)F" "${UserName}:(OI)(CI)F" | Out-Null
icacls $authKeys /inheritance:r /grant:r "SYSTEM:F" "Administrators:F" "${UserName}:F" | Out-Null
$pdKeys = "C:\ProgramData\ssh\${UserName}_authorized_keys"
Set-Content -Path $pdKeys -Value $PublicKey -Encoding ascii
icacls $pdKeys /inheritance:r /grant:r "SYSTEM:F" "Administrators:F" "${UserName}:R" | Out-Null
Ok "Key installed in home and in ProgramData (profile-independent)."

Step "5. sshd_config and firewall"
$sshdConfig = "C:\ProgramData\ssh\sshd_config"
$stamp = Get-Date -Format "yyyyMMdd-HHmmss"
Copy-Item $sshdConfig "$sshdConfig.bak-$stamp" -Force
$config = Get-Content $sshdConfig -Raw
if ($config -notmatch "StrictModes no") {
    $config = $config -replace "Match Group administrators", "StrictModes no`r`n`r`nMatch Group administrators"
    Set-Content -Path $sshdConfig -Value $config -Encoding ascii
}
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
    Ok "Added Match User block."
}
Restart-Service sshd
Ok "sshd restarted."
$rule = Get-NetFirewallRule -DisplayName "Muse-Desk - SSH via Tailscale" -ErrorAction SilentlyContinue
if (-not $rule) {
    New-NetFirewallRule -DisplayName "Muse-Desk - SSH via Tailscale" -Direction Inbound -Protocol TCP -LocalPort 22 -RemoteAddress "100.64.0.0/10" -Action Allow | Out-Null
}
Ok "Firewall: port 22 open only for Tailscale (100.64.0.0/10)."

Step "6. Workspace"
$Workspace = "C:\Users\muse-agent\muse-workspace"
if (-not (Test-Path $Workspace)) { New-Item -ItemType Directory -Path $Workspace -Force | Out-Null }
icacls $Workspace /grant:r "${UserName}:(OI)(CI)F" | Out-Null
Ok "Workspace ready: $Workspace"

Step "Done"
$ip = ""
try { $ip = (tailscale ip -4).Trim() } catch {}
Write-Host ""
Write-Host "Muse-Desk installed!" -ForegroundColor Green
Write-Host "Tailscale IP: $ip" -ForegroundColor Green
Write-Host "Device: $env:COMPUTERNAME" -ForegroundColor Green
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Cyan
Write-Host "1. In Tailscale admin (https://login.tailscale.com/admin/machines), approve the device named muse if it asks."
Write-Host "2. Tell Muse in chat: My Tailscale IP is $ip"
Write-Host "3. Muse will test the connection. If it works, you are done."
Write-Host "4. To chat in cmd, copy terminal\muse.ps1 + muse.bat to C:\Users\$env:USERNAME, then type muse in cmd."
Write-Host ""
Write-Host "Opening Bridge control panel..." -ForegroundColor Cyan
Start-Process "http://127.0.0.1:8765" -ErrorAction SilentlyContinue
Write-Host "If Bridge is not running yet, double-click bridge\start.bat first."
Read-Host "Press Enter to close"
