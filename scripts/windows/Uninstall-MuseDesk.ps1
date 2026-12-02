#Requires -RunAsAdministrator
<#
.SYNOPSIS
  Remove Muse-Desk on Windows: removes muse-agent user, its key, and SSH config.
.DESCRIPTION
  By default leaves Tailscale and OpenSSH Server installed. Use -RemoveTailscale
  and -RemoveOpenSSH to remove those too. Also remove the 'muse' device in
  Tailscale admin to fully revoke.
#>
param(
  [switch]$RemoveTailscale,
  [switch]$RemoveOpenSSH,
  [switch]$KeepWorkspace
)
$ErrorActionPreference = "Stop"
Write-Host "`n==> Removing Muse-Desk (Windows)" -ForegroundColor Cyan

# Remove Match block from sshd_config (restore from latest backup if present, else strip block)
$sshdConfig = "C:\ProgramData\ssh\sshd_config"
if (Test-Path $sshdConfig) {
  $text = Get-Content $sshdConfig -Raw
  if ($text -match "Match User muse-agent") {
    # Remove the Muse block: from its comment header to the next blank-line-separated section is hard to parse safely,
    # so strip just the 4 lines of the block.
    $lines = Get-Content $sshdConfig
    $out = @()
    $skip = 0
    foreach ($line in $lines) {
      if ($line -match "Muse-Desk") { $skip = 4; continue }
      if ($skip -gt 0) { $skip--; continue }
      $out += $line
    }
    $stamp = Get-Date -Format "yyyyMMdd-HHmmss"
    Copy-Item $sshdConfig "$sshdConfig.bak-$stamp" -Force
    Set-Content -Path $sshdConfig -Value $out -Encoding ascii
    Write-Host "  OK: Removed Match User muse-agent from sshd_config (backup sshd_config.bak-$stamp)"
    Restart-Service sshd -ErrorAction SilentlyContinue
  } else {
    Write-Host "  OK: No muse-agent block in sshd_config"
  }
}

# Remove user (and home, including workspace unless -KeepWorkspace)
$userExists = Test-Path "C:\Users\muse-agent"
if ($userExists) {
  $homePath = "C:\Users\muse-agent"
  net user "muse-agent" /delete | Out-Null
  Write-Host "  OK: Removed user muse-agent"
  if (-not $KeepWorkspace -and (Test-Path $homePath)) {
    Remove-Item -Recurse -Force $homePath -ErrorAction SilentlyContinue
    Write-Host "  OK: Removed C:\Users\muse-agent"
  } elseif ($KeepWorkspace) {
    Write-Host "  Kept C:\Users\muse-agent (--KeepWorkspace)"
  }
} else {
  Write-Host "  OK: User muse-agent not found (already removed)"
  # Still clean a stray authorized_keys for current user if it contains a muse key? No - don't guess. Tell user.
  Write-Host "  Note: if you used -Mode Full, remove the key manually from $env:USERPROFILE\.ssh\authorized_keys"
}

if ($RemoveOpenSSH) {
  Stop-Service sshd -ErrorAction SilentlyContinue
  dism /online /Remove-Capability /CapabilityName:OpenSSH.Server~~~~0.0.1.0 | Out-Null
  Write-Host "  OK: Removed OpenSSH Server"
}
if ($RemoveTailscale) {
  if (Get-Command winget -ErrorAction SilentlyContinue) {
    winget uninstall --id Tailscale.Tailscale -e --accept-source-agreements | Out-Null
    Write-Host "  OK: Removed Tailscale"
  } else {
    Write-Host "  !! winget not found - uninstall Tailscale manually from Settings > Apps"
  }
}

Write-Host "`nDone. Also remove the 'muse' device in https://login.tailscale.com/admin/machines" -ForegroundColor Green
