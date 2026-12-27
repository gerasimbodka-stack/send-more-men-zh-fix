@echo off
title SEND MORE MEN - Uninstall Chinese Localization Fix
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0installer\patch_zh_fix.ps1" -Uninstall
echo.
pause
