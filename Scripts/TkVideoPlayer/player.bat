
@echo off
title TkVideoPlayer
cd /d "%~dp0"

echo Starting TkVideoPlayer...
echo.

where python >nul 2>&1
if errorlevel 1 (
    echo ERROR: Python was not found.
    pause
    exit /b 1
)

python -c "import tkinter, vlc" >nul 2>&1
if errorlevel 1 (
    echo Installing Python dependency: python-vlc
    python -m pip install python-vlc
)

python player.py

if errorlevel 1 (
    echo.
    echo TkVideoPlayer encountered an error.
    pause
)
