#Requires -Version 5.1
# 467: open one content editor (codex / items) as its own window, without starting the game.
# Usage: tools\open_editor.ps1 -Editor codex|items|events [-Godot C:\path\Godot.exe]
# The double-click launchers in the project root call this.
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][ValidateSet('codex', 'items', 'events')][string]$Editor,
    [string]$Godot = $env:GODOT
)
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$scenes = @{
    'codex' = 'res://ui/help_editor/help_editor.tscn'
    'items' = 'res://ui/editor/content_editor.tscn'
    'events' = 'res://ui/event_editor/event_editor.tscn'
}

function Resolve-Godot {
    if ($Godot) {
        $command = Get-Command $Godot -CommandType Application -ErrorAction SilentlyContinue
        if (-not $command) { throw "Godot executable not found: $Godot" }
        return $command.Source
    }
    # The engine last used for this project; prefer the window build (no console) for an editor window.
    $metadata = Join-Path $projectRoot '.godot/editor/project_metadata.cfg'
    if (Test-Path -LiteralPath $metadata) {
        $match = [regex]::Match([IO.File]::ReadAllText($metadata), '(?m)^executable_path="([^"]+)"')
        if ($match.Success) {
            $found = $match.Groups[1].Value
            $window = $found -replace '_console\.exe$', '.exe'
            foreach ($candidate in @($window, $found)) {
                if (Test-Path -LiteralPath $candidate -PathType Leaf) { return $candidate }
            }
        }
    }
    foreach ($name in @('godot', 'godot4')) {
        $command = Get-Command $name -CommandType Application -ErrorAction SilentlyContinue
        if ($command) { return $command.Source }
    }
    foreach ($legacy in @('E:\Godot\Godot_v4.7.1-stable_win64.exe', 'E:\Godot\Godot_v4.7.1-stable_win64_console.exe')) {
        if (Test-Path -LiteralPath $legacy) { return $legacy }
    }
    throw 'Godot not found. Set GODOT or pass -Godot C:\path\Godot.exe.'
}

try {
    $exe = Resolve-Godot
    # The scene opens directly (not the game). Missing class cache / new art are fixed by DevNav on start.
    Start-Process -FilePath $exe -ArgumentList @('--path', ('"' + $projectRoot + '"'), $scenes[$Editor]) -WorkingDirectory $projectRoot | Out-Null
    exit 0
} catch {
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
}
