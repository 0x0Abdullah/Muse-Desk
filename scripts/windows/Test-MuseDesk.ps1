#Requires -RunAsAdministrator
<#
.SYNOPSIS
  Diagnose Muse-Desk on Windows without changing anything.
#>
$ErrorActionPreference = "Continue"
Write-Host "`n== Muse-Desk diagnostics (Windows) ==" -ForegroundColor Cyan
Write-Host "Tailscale: $(if (Get-Command tailscale -ErrorAction SilentlyContinue) { tailscale version } else { 'NOT INSTALLED' })"
try { Write-Host "Tailscale IP: $(tailscale ip -4 2>$null)"; Write-Host "Tailscale status:"; tailscale status 2>$null | Select-Object -First 5 } catch { Write-Host "Tailscale status: not connected / error" }
Write-Host "sshd service: $((Get-Service sshd -ErrorAction SilentlyContinue).Status)"
Write-Host "sshd firewall: $(if (Get-NetFirewallRule -DisplayName 'OpenSSH Server (sshd)' -ErrorAction SilentlyContinue) { 'present' } else { 'MISSING' })"
$userExists = Test-Path "C:\Users\muse-agent"
Write-Host "User muse-agent: $(if ($userExists) { 'exists' } else { 'not found' })"
$ak = "C:\Users\muse-agent\.ssh\authorized_keys"
Write-Host "authorized_keys: $(if (Test-Path $ak) { "$(@(Get-Content $ak).Count) key(s)" } else { 'missing' })"
Write-Host "Workspace: $(if (Test-Path 'C:\Users\muse-agent\muse-workspace') { 'exists' } else { 'missing' })"
$cfg = Get-Content "C:\ProgramData\ssh\sshd_config" -Raw -ErrorAction SilentlyContinue
Write-Host "Match User muse-agent in sshd_config: $(if ($cfg -match 'Match User muse-agent') { 'yes' } else { 'no' })"
Write-Host "`nIf all lines say OK/exists/yes, Muse should be able to connect once its device is approved in Tailscale."
