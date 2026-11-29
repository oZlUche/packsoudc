@echo off
setlocal
chcp 65001 >nul
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0export_windows.ps1" %*
set "EXPORT_EXIT=%ERRORLEVEL%"
echo.
if not defined EXPORT_NO_PAUSE pause
exit /b %EXPORT_EXIT%
