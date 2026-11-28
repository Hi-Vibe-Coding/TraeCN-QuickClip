@echo off
chcp 65001 >nul
title QuickClip Uninstall

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0uninstall.ps1"
if errorlevel 1 (
    echo.
    echo [FAIL] Uninstall failed. See message above.
    echo.
    pause
    exit /b 1
)

echo.
echo Done. Press any key to exit.
echo.
pause
