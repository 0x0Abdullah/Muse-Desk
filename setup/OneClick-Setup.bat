@echo off
REM Muse-Desk - One-Click Setup
REM Double-click this file. It will ask for Admin, then do everything.
REM You only have to paste your Muse public key and sign in to Tailscale.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0OneClick-Setup.ps1"
pause
