@echo off
chcp 65001 >nul
title JONAT SUPER CLEAN GUI

net session >nul 2>&1
if %errorlevel% neq 0 (
    echo Requesting Administrator permission...
    powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b
)

cd /d "%~dp0"

if not exist "%~dp0JONAT-SUPER-CLEAN-GUI.ps1" (
    echo ERROR: Cannot find JONAT-SUPER-CLEAN-GUI.ps1
    echo Put this BAT file in the same folder as JONAT-SUPER-CLEAN-GUI.ps1
    pause
    exit /b
)

powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File "%~dp0JONAT-SUPER-CLEAN-GUI.ps1"

echo.
echo Finished.
pause