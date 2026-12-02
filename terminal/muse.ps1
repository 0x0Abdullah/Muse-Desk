# Muse Terminal Chat - PowerShell version, no Python needed.
# Paste muse.ps1 + muse.bat into C:\Users\YourName
# Open cmd, type: muse
# Press Enter. Chat with Muse in your terminal.
#
# Prompts are automatic:
#   Me:   <you type here>
#   Muse: <answer appears here>
#
# How it talks to Muse:
#   This terminal writes your messages to a hidden file
#   .muse-chat.txt in this same folder. Muse in the cloud
#   checks that file over Tailscale + SSH every ~5 seconds
#   and writes its answer back to the same file.
#   This app watches that file locally every 1 second and
#   prints the answer. You never open the file yourself.
#   Answers take ~5-10 seconds. Laptop must be on,
#   Tailscale connected, SSH up.

$chatFile = Join-Path $PSScriptRoot ".muse-chat.txt"

Write-Host ""
Write-Host "  __  __ _   _ ____  _____" -ForegroundColor Cyan
Write-Host " |  \/  | | | / ___|| ____|" -ForegroundColor Cyan
Write-Host " | |\/| | | | \___ \|  _|" -ForegroundColor Cyan
Write-Host " | |  | | |_| |___) | |___" -ForegroundColor Cyan
Write-Host " |_|  |_|\___/|____/|_____|" -ForegroundColor Cyan
Write-Host ""
Write-Host "  Muse Terminal Chat  -  type, press Enter, Muse answers" -ForegroundColor Cyan
Write-Host ""
Write-Host "Connected via Tailscale + SSH  |  Type /exit to quit  |  /clear to start fresh" -ForegroundColor DarkGray
Write-Host ("-" * 60) -ForegroundColor DarkGray

if (-not (Test-Path $chatFile)) {
    "Muse: Hi, I am Muse. Ask me anything in this terminal." | Out-File -FilePath $chatFile -Encoding utf8
}

function Show-Chat {
    if (Test-Path $chatFile) {
        Get-Content $chatFile | ForEach-Object {
            if ($_ -match "^Muse:") {
                Write-Host "Muse: " -ForegroundColor Cyan -NoNewline
                Write-Host $_.Substring(5).Trim()
            } elseif ($_ -match "^Me:") {
                Write-Host "Me: " -ForegroundColor Green -NoNewline
                Write-Host $_.Substring(3).Trim()
            }
        }
    }
}
Show-Chat
Write-Host ("-" * 60) -ForegroundColor DarkGray

function Get-LastMuseAnswer {
    if (-not (Test-Path $chatFile)) { return $null }
    $lines = Get-Content $chatFile
    $mePos = -1
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match "^Me:") { $mePos = $i }
    }
    if ($mePos -lt 0) { return $null }
    for ($i = $mePos + 1; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match "^Muse:") { return $lines[$i] }
    }
    return $null
}

while ($true) {
    Write-Host "Me: " -ForegroundColor Green -NoNewline
    $q = Read-Host
    $q = $q.Trim()
    if (-not $q) { continue }
    if ($q -in "/exit", "exit", "quit") {
        Write-Host "Muse: " -ForegroundColor Cyan -NoNewline
        Write-Host "Bye for now."
        break
    }
    if ($q -eq "/clear") {
        "Muse: Hi, I am Muse. Ask me anything in this terminal." | Out-File -FilePath $chatFile -Encoding utf8
        Write-Host "Muse: " -ForegroundColor Cyan -NoNewline
        Write-Host "Hi, I am Muse. Ask me anything in this terminal."
        continue
    }
    Add-Content -Path $chatFile -Value "Me: $q" -Encoding utf8
    Write-Host "Muse is thinking..." -ForegroundColor DarkGray
    $waited = 0
    $answered = $false
    while ($waited -lt 120) {
        Start-Sleep -Seconds 1
        $waited++
        $ans = Get-LastMuseAnswer
        if ($ans) {
            Write-Host "Muse: " -ForegroundColor Cyan -NoNewline
            Write-Host $ans.Substring(5).Trim()
            $answered = $true
            break
        }
        if ($waited -eq 30) {
            Write-Host "... still waiting, Muse should answer soon ..." -ForegroundColor DarkGray
        }
    }
    if (-not $answered) {
        Write-Host "Muse: (no answer yet - check Tailscale / SSH, and that Muse is watching)" -ForegroundColor Yellow
    }
}
