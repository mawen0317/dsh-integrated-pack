@echo off
setlocal EnableDelayedExpansion
chcp 65001 >nul 2>&1
title DSH Integrated Pack Installer
color 0B

echo.
echo  ============================================
echo   DSH Integrated Pack Installer
echo   DeepSeek Harness Community Pack
echo  ============================================
echo.
echo  This installer will set up DeepSeek Harness
echo  with community plugins and optimized config.
echo.
echo  Requirements:
echo    - Windows 10/11 (64-bit)
echo    - ~500MB disk space
echo    - Internet connection
echo.
echo  ============================================
echo.

:: Check admin privileges for Node.js installation
net session >nul 2>&1
if !errorLevel! neq 0 (
    echo  [INFO] Requesting admin privileges...
    echo.
    powershell -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b
)

:: Set working directory to the script's location
cd /d "%~dp0"

:: Run the main PowerShell installer
echo  [STEP] Launching installer...
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\install.ps1"

if !errorLevel! neq 0 (
    echo.
    echo  ============================================
    echo   [ERROR] Installation failed!
    echo   Check log: %USERPROFILE%\.dsh\install.log
    echo  ============================================
    echo.
) else (
    echo.
    echo  ============================================
    echo   [SUCCESS] Installation complete!
    echo.
    echo   Next steps:
    echo   1. Edit %USERPROFILE%\.dsh\settings.yaml
    echo      to add your API key
    echo   2. Run: dsh web
    echo   3. Open browser: http://127.0.0.1:3080
    echo  ============================================
    echo.
)

pause
