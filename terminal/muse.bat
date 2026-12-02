@echo off
REM Muse Terminal Chat — no Python needed, uses PowerShell (built into Windows)
REM Paste muse.ps1 + this muse.bat into C:\Users\YourName
REM Open cmd, type: muse
REM Press Enter. Chat starts.
REM Works from C:\Users\YourName because cmd starts there.
REM To make "muse" work from ANY folder, run once:
REM   setx PATH "%PATH%;C:\Users\YourName"
REM Then close and reopen cmd.
powershell -ExecutionPolicy Bypass -File "%~dp0muse.ps1"
