@echo off
chcp 65001 >nul
setlocal
set "HERE=%~dp0"
where pwsh >nul 2>nul
if %errorlevel%==0 (
  pwsh -NoProfile -ExecutionPolicy Bypass -File "%HERE%rollback.ps1"
) else (
  powershell -NoProfile -ExecutionPolicy Bypass -File "%HERE%rollback.ps1"
)
set "RC=%errorlevel%"
echo.
echo [exit code %RC%]
pause
exit /b %RC%
