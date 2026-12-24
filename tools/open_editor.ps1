#Requires -Version 5.1
# 467 / 468: open a content editor without starting the game.
#   codex (and later events / items): standalone app = web page in its own Edge app window,
#     backed by a hidden headless Godot (tools/editor_app/server.gd) that reads / writes / validates / syncs.
#   -Legacy (or an editor without a web app yet): the old Godot window editor.
# Closing the editor window always stops the hidden Godot (author 12-07): the page says bye when it closes,
# this script waits for the window and then says bye / stops it, and the backend quits by itself without heartbeats.
# Usage: tools\open_editor.ps1 -Editor codex|items|events|maps|trial [-Godot C:\path\Godot.exe] [-Legacy]
# The double-click launchers in the project root call this (hidden window).
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][ValidateSet('codex', 'items', 'events', 'maps', 'trial')][string]$Editor,
    [string]$Godot = $env:GODOT,
    [switch]$Legacy
)
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$scenes = @{
    'codex' = 'res://ui/help_editor/help_editor.tscn'
    'items' = 'res://ui/editor/content_editor.tscn'
    'events' = 'res://ui/event_editor/event_editor.tscn'
    'maps' = 'res://ui/map_editor/map_editor.tscn'
    'trial' = 'res://ui/trial/trial_bench.tscn'
}
# Editors that already have the standalone (web) version
$webPages = @{ 'codex' = 'codex.html'; 'events' = 'events.html'; 'items' = 'items.html' }
$lockFile = Join-Path $projectRoot '.godot\editor_app.json'
$logFile = Join-Path $projectRoot '.godot\editor_app.log'
$profileDir = Join-Path $env:LOCALAPPDATA 'PackSdcEditor\edge-profile'

function Say([string]$escaped) {
    $text = [regex]::Unescape($escaped)
    try {
        Add-Type -AssemblyName System.Windows.Forms
        [System.Windows.Forms.MessageBox]::Show($text, 'Editor') | Out-Null
    } catch { Write-Host $text -ForegroundColor Red }
}

function Resolve-Godot([switch]$Console) {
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
    foreach ($legacyPath in @('E:\Godot\Godot_v4.7.1-stable_win64.exe', 'E:\Godot\Godot_v4.7.1-stable_win64_console.exe')) {
        if (Test-Path -LiteralPath $legacyPath) { return $legacyPath }
    }
    return $null
}

# Local requests never go through a proxy
function Invoke-Backend($info, [string]$route) {
    try {
        $req = [System.Net.HttpWebRequest]::Create("http://127.0.0.1:$($info.port)/api/$route")
        $req.Proxy = $null
        $req.Timeout = 2000
        $req.Headers.Add('X-Token', [string]$info.token)
        if ($route -eq 'bye') { $req.Method = 'POST'; $req.ContentLength = 0 }
        $res = $req.GetResponse()
        $ok = [int]$res.StatusCode -eq 200
        $res.Close()
        return $ok
    } catch { return $false }
}

function Read-Lock {
    if (-not (Test-Path -LiteralPath $lockFile)) { return $null }
    try { return (Get-Content -LiteralPath $lockFile -Raw | ConvertFrom-Json) } catch { return $null }
}

function Start-Backend([string]$exe) {
    $info = Read-Lock
    if ($info -and (Invoke-Backend $info 'ping')) { return $info }     # already running: reuse it
    Remove-Item -LiteralPath $lockFile -ErrorAction SilentlyContinue
    $token = [guid]::NewGuid().ToString('N')
    $arguments = @('--headless', '--path', ('"' + $projectRoot + '"'), '--log-file', ('"' + $logFile + '"'),
        '--script', 'res://tools/editor_app/server.gd', '--', '--port', '47800', '--token', $token)
    Start-Process -FilePath $exe -ArgumentList $arguments -WorkingDirectory $projectRoot -WindowStyle Hidden | Out-Null
    # First start after a pull may rebuild the class cache and restart itself: give it time
    for ($i = 0; $i -lt 360; $i++) {
        Start-Sleep -Milliseconds 250
        $info = Read-Lock
        if ($info -and $info.token -eq $token -and (Invoke-Backend $info 'ping')) { return $info }
    }
    return $null
}

function Find-Browser {
    $candidates = @(
        (Join-Path ${env:ProgramFiles(x86)} 'Microsoft\Edge\Application\msedge.exe'),
        (Join-Path $env:ProgramFiles 'Microsoft\Edge\Application\msedge.exe'),
        (Join-Path $env:LOCALAPPDATA 'Microsoft\Edge\Application\msedge.exe'),
        (Join-Path $env:ProgramFiles 'Google\Chrome\Application\chrome.exe'),
        (Join-Path ${env:ProgramFiles(x86)} 'Google\Chrome\Application\chrome.exe'),
        (Join-Path $env:LOCALAPPDATA 'Google\Chrome\Application\chrome.exe')
    )
    foreach ($c in $candidates) { if ($c -and (Test-Path -LiteralPath $c)) { return $c } }
    return $null
}

# Browser processes that belong to the editor's own profile (= editor windows still open)
function Get-EditorWindows {
    $needle = $profileDir.ToLower()
    @(Get-CimInstance Win32_Process -Filter "Name='msedge.exe' OR Name='chrome.exe'" -ErrorAction SilentlyContinue |
        Where-Object { $_.CommandLine -and $_.CommandLine.ToLower().Contains($needle) })
}

function Open-WebEditor([string]$exe) {
    $info = Start-Backend $exe
    if (-not $info) { Say '\u7f16\u8f91\u5668\u540e\u53f0\u6ca1\u6709\u8d77\u6765\u3002\u8bf7\u628a .godot\editor_app.log \u53d1\u7ed9 Claude\u3002'; exit 1 }
    $url = "http://127.0.0.1:$($info.port)/$($webPages[$Editor])?t=$($info.token)"
    $browser = Find-Browser
    if (-not $browser) {
        Start-Process $url     # default browser: the page heartbeat / bye still stops the backend
        exit 0
    }
    New-Item -ItemType Directory -Force -Path $profileDir | Out-Null
    $arguments = @(('--app=' + $url), ('--user-data-dir="' + $profileDir + '"'), '--no-first-run',
        '--no-default-browser-check', '--disable-features=Translate', '--window-size=1600,1000')
    Start-Process -FilePath $browser -ArgumentList $arguments | Out-Null
    Start-Sleep -Seconds 3
    while ((Get-EditorWindows).Count -gt 0) {
        Start-Sleep -Seconds 2
        # The backend already quit by itself (the page said bye, or no heartbeat): nothing left to stop
        if (-not (Get-Process -Id ([int]$info.pid) -ErrorAction SilentlyContinue)) { exit 0 }
    }
    # All editor windows closed: tell the backend to quit; if it is still there after a while, stop it
    Invoke-Backend $info 'bye' | Out-Null
    Start-Sleep -Seconds 20
    if ((Get-EditorWindows).Count -eq 0) {
        $proc = Get-Process -Id ([int]$info.pid) -ErrorAction SilentlyContinue
        if ($proc -and $proc.ProcessName -like 'godot*') { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue }
    }
}

try {
    $exe = Resolve-Godot
    if (-not $exe) { Say '\u627e\u4e0d\u5230 Godot\u3002\u8bf7\u8bbe\u7f6e\u73af\u5883\u53d8\u91cf GODOT\uff0c\u6216\u7528 -Godot \u6307\u5b9a Godot.exe \u7684\u8def\u5f84\u3002'; exit 1 }
    if (-not $Legacy -and $webPages.ContainsKey($Editor)) {
        Open-WebEditor $exe
        exit 0
    }
    # Old Godot window editor: the scene opens directly (not the game). Missing class cache / new art are fixed by DevNav on start.
    Start-Process -FilePath $exe -ArgumentList @('--path', ('"' + $projectRoot + '"'), $scenes[$Editor]) -WorkingDirectory $projectRoot | Out-Null
    exit 0
} catch {
    Say ($_.Exception.Message -replace '\\', '\\')
    exit 1
}
