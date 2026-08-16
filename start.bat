@echo off
setlocal EnableDelayedExpansion
chcp 65001 >nul 2>&1
title DSH - DeepSeek Harness
color 0B

echo.
echo   Starting DeepSeek Harness...
echo.

:: Check API key
set "HAS_KEY=0"
if defined DEEPSEEK_API_KEY set HAS_KEY=1
if defined XIAOMI_API_KEY set HAS_KEY=1

if "!HAS_KEY!"=="0" (
    echo   [WARNING] No API key environment variable detected!
    echo.
    echo   Please set at least one:
    echo     set DEEPSEEK_API_KEY=sk-xxxxxxxx
    echo     set XIAOMI_API_KEY=xxxxxxxx
    echo.
    echo   Or edit: %USERPROFILE%\.dsh\settings.yaml
    echo   to add your apiKey directly.
    echo.
)

:: Try DSH from PATH first
where dsh >nul 2>&1
if !errorLevel! equ 0 (
    echo   Launching via PATH...
    dsh web
    goto :end
)

:: Try DSH from WorkBuddy
set "DSH_JS=%USERPROFILE%\.workbuddy\binaries\node\versions\22.22.2\node_modules\@deepseek-ai\dsh\lib\bin.js"
if exist "!DSH_JS!" (
    set "NODE_EXE=%USERPROFILE%\.workbuddy\binaries\node\versions\22.22.2\node.exe"
    if exist "!NODE_EXE!" (
        echo   Launching via WorkBuddy...
        "!NODE_EXE!" "!DSH_JS!" web
        goto :end
    )
)

:: Try npx
echo   Launching via npx...
npx --yes @deepseek-ai/dsh web

:end
echo.
echo   DSH has stopped.
pause
