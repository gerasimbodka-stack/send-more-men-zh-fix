@echo off
title SEND MORE MEN - Simplified Chinese Localization Fix (1-Click Installer)
powershell -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12; $base='https://raw.githubusercontent.com/gerasimbodka-stack/send-more-men-zh-fix/main'; $tmp=Join-Path $env:TEMP 'smm-zh-fix-install'; if(Test-Path $tmp){Remove-Item $tmp -Recurse -Force}; New-Item -ItemType Directory -Force -Path (Join-Path $tmp 'installer') | Out-Null; Write-Host 'Downloading latest Chinese Localization Fix...' -ForegroundColor Cyan; Invoke-WebRequest -Uri \"$base/fixes_zh_CN.json\" -OutFile (Join-Path $tmp 'fixes_zh_CN.json') -UseBasicParsing; Invoke-WebRequest -Uri \"$base/installer/patch_zh_fix.ps1\" -OutFile (Join-Path $tmp 'installer\patch_zh_fix.ps1') -UseBasicParsing; & (Join-Path $tmp 'installer\patch_zh_fix.ps1'); Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue"
echo.
pause
