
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

set "VLC_DIR="

if exist "%ProgramFiles%\VideoLAN\VLC\libvlc.dll" (
    set "VLC_DIR=%ProgramFiles%\VideoLAN\VLC"
)

if not defined VLC_DIR if exist "%ProgramFiles(x86)%\VideoLAN\VLC\libvlc.dll" (
    set "VLC_DIR=%ProgramFiles(x86)%\VideoLAN\VLC"
)

if not defined VLC_DIR if exist "%LOCALAPPDATA%\Programs\VideoLAN\VLC\libvlc.dll" (
    set "VLC_DIR=%LOCALAPPDATA%\Programs\VideoLAN\VLC"
)

if not defined VLC_DIR (
    echo ERROR: VLC Media Player was not found.
    echo Install the desktop VLC application first.
    echo https://www.videolan.org/vlc/
    pause
    exit /b 1
)

if not exist "%VLC_DIR%\plugins" (
    echo ERROR: VLC plugins folder is missing.
    pause
    exit /b 1
)

echo Found VLC: "%VLC_DIR%"
echo.

python -c "import tkinter, vlc" >nul 2>&1
if errorlevel 1 (
    echo Installing python-vlc...
    python -m pip install python-vlc
)

set "PATH=%VLC_DIR%;%PATH%"
set "PYTHON_VLC_LIB_PATH=%VLC_DIR%\libvlc.dll"
set "PYTHON_VLC_MODULE_PATH=%VLC_DIR%\plugins"

python player.py

if errorlevel 1 (
    echo.
    echo TkVideoPlayer encountered an error.
    pause
)
