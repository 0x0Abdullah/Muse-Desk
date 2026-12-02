@echo off
REM Muse Bridge — Windows starter. Opens http://127.0.0.1:8765
cd /d "%~dp0"
start "" http://127.0.0.1:8765
python bridge.py
pause
