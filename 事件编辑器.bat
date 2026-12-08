@echo off
chcp 65001 >nul
rem 468: start the editor hidden; errors show in a message box. Closing the editor window also stops its hidden Godot.
start "" "%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "%~dp0tools\open_editor.ps1" -Editor events %*
