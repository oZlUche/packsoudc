#Requires -Version 5.1
[CmdletBinding()]
param(
    [ValidateSet('Player', 'Dev', 'All')][string]$Variant = 'Player',
    [string]$Godot = $env:GODOT,
    [string]$OutputDirectory = 'build',
    [ValidateRange(1, 120)][int]$TimeoutMinutes = 60
)
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot

function Resolve-Godot {
    if ($Godot) {
        $command = Get-Command $Godot -CommandType Application -ErrorAction SilentlyContinue
        if (-not $command) { throw "Godot executable not found: $Godot" }
        return $command.Source
    }
    # Follow the engine last used for this project, preferring a console sibling.
    $metadata = Join-Path $projectRoot '.godot/editor/project_metadata.cfg'
    if (Test-Path -LiteralPath $metadata) {
        $match = [regex]::Match([IO.File]::ReadAllText($metadata), '(?m)^executable_path="([^"]+)"')
        if ($match.Success) {
            $editor = $match.Groups[1].Value
            $console = $editor -replace '(?<!_console)\.exe$', '_console.exe'
            foreach ($candidate in @($console, $editor)) {
                if (Test-Path -LiteralPath $candidate -PathType Leaf) { return $candidate }
            }
        }
    }
    foreach ($name in @('godot', 'godot4')) {
        $command = Get-Command $name -CommandType Application -ErrorAction SilentlyContinue
        if ($command) { return $command.Source }
    }
    $legacy = 'E:\Godot\Godot_v4.7.1-stable_win64_console.exe'
    if (Test-Path -LiteralPath $legacy) { return $legacy }
    throw 'Godot not found. Set GODOT or pass -Godot C:\path\Godot.exe.'
}

function Invoke-Godot([string[]]$GodotArguments, [string]$LogPath) {
    Write-Host "Log: $LogPath"
    $arguments = @($GodotArguments | ForEach-Object {
        if ($_ -match '["\r\n]') { throw 'Quotes and newlines are not supported in arguments.' }
        '"' + $_ + '"'
    }) -join ' '
    # Wait for both console and GUI-subsystem engines; never open an editor window.
    $process = Start-Process -FilePath $script:godotExe -ArgumentList $arguments `
        -WorkingDirectory $projectRoot -WindowStyle Hidden -PassThru `
        -RedirectStandardOutput "$LogPath.stdout.txt" -RedirectStandardError "$LogPath.stderr.txt"
    # Windows PowerShell 5.1 otherwise loses ExitCode after asynchronous exit.
    $processHandle = $process.Handle
    if (-not $process.WaitForExit($TimeoutMinutes * 60000)) {
        $process.Kill()
        $process.WaitForExit()
        throw "Godot timed out after $TimeoutMinutes minutes. See $LogPath"
    }
    $process.WaitForExit()
    if ($process.ExitCode -ne 0) { throw "Godot failed (exit $($process.ExitCode)). See $LogPath" }
    if (-not (Test-Path -LiteralPath $LogPath)) { throw "Missing Godot log: $LogPath" }
    # Some script errors are logged even when Godot returns zero.
    if (Select-String -LiteralPath @($LogPath, "$LogPath.stdout.txt", "$LogPath.stderr.txt") -Pattern '^\s*(SCRIPT ERROR:|ERROR:)' -Quiet) {
        throw "Godot reported errors. See $LogPath"
    }
}

try {
    $script:godotExe = Resolve-Godot
    if (-not [IO.Path]::IsPathRooted($OutputDirectory)) { $OutputDirectory = Join-Path $projectRoot $OutputDirectory }
    $OutputDirectory = [IO.Path]::GetFullPath($OutputDirectory)
    # Limit in-project outputs to ignored build/ and export/ trees.
    $projectPrefix = $projectRoot.TrimEnd('\', '/') + '\'
    if ($OutputDirectory -eq $projectRoot -or
        $projectRoot.StartsWith($OutputDirectory.TrimEnd('\', '/') + '\', [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Choose a dedicated output directory, not the project or an ancestor.'
    }
    if ($OutputDirectory.StartsWith($projectPrefix, [StringComparison]::OrdinalIgnoreCase)) {
        $relativeOutput = $OutputDirectory.Substring($projectPrefix.Length)
        if ($relativeOutput -notmatch '^(build|export)(\\|$)') {
            throw 'In-project outputs must be inside build/ or export/.'
        }
    }
    $logDirectory = Join-Path $OutputDirectory 'export-logs'
    New-Item -ItemType Directory -Path $logDirectory -Force | Out-Null
    [IO.File]::WriteAllText((Join-Path $OutputDirectory '.gdignore'), '')
    $runId = [guid]::NewGuid().ToString('N')
    $versionLog = Join-Path $logDirectory "$runId-version.txt"
    $process = Start-Process -FilePath $script:godotExe -ArgumentList '--version' `
        -WindowStyle Hidden -Wait -PassThru -RedirectStandardOutput $versionLog
    $version = ([IO.File]::ReadAllText($versionLog)).Trim()
    if ($process.ExitCode -ne 0 -or $version -notmatch '^(4\.\d+(?:\.\d+)?)\.(stable|dev|beta\d*|rc\d*)\.') {
        throw "Cannot determine Godot 4 version: $version"
    }
    $templateVersion = "$($Matches[1]).$($Matches[2])"
    Write-Host "Godot: $script:godotExe ($version)"
    $config = [IO.File]::ReadAllText((Join-Path $projectRoot 'export_presets.cfg'))
    # ASCII source remains compatible with Windows PowerShell 5.1 without a BOM.
    $playerPreset = -join ([char[]]@(0x73A9, 0x5BB6, 0x7248))
    $devPreset = -join ([char[]]@(0x5F00, 0x53D1, 0x7248))
    $targets = @()
    if ($Variant -in @('Player', 'All')) {
        $targets += @{ Name = $playerPreset; Flag = '--export-release'; Folder = $OutputDirectory; Template = 'release'; Label = 'player' }
    }
    if ($Variant -in @('Dev', 'All')) {
        $targets += @{ Name = $devPreset; Flag = '--export-debug'; Folder = (Join-Path $OutputDirectory 'dev'); Template = 'debug'; Label = 'dev' }
    }
    $templateRoot = Join-Path $env:APPDATA 'Godot/export_templates'
    $engineDirectory = Split-Path -Parent $script:godotExe
    if ((Test-Path -LiteralPath (Join-Path $engineDirectory '_sc_')) -or
        (Test-Path -LiteralPath (Join-Path $engineDirectory '._sc_'))) {
        $templateRoot = Join-Path $engineDirectory 'editor_data/export_templates'
    }
    foreach ($target in $targets) {
        $sections = @([regex]::Matches($config, '(?ms)^\[preset\.\d+\]\s*\r?\n(.*?)(?=^\[|\z)') |
            Where-Object { $_.Groups[1].Value -match ('(?m)^name="' + [regex]::Escape($target.Name) + '"\s*$') })
        if ($sections.Count -ne 1) { throw "Missing or duplicate export preset: $($target.Name)" }
        if ($sections[0].Groups[1].Value -notmatch '(?m)^platform="Windows Desktop"\s*$') {
            throw "Preset is not Windows Desktop: $($target.Name)"
        }
        $template = Join-Path $templateRoot "$templateVersion/windows_$($target.Template)_x86_64.exe"
        if (-not (Test-Path -LiteralPath $template)) {
            throw "Missing matching Windows template: $template. Install Godot $templateVersion templates; do not rename another version."
        }
    }
    $importLog = Join-Path $logDirectory "$runId-import.log"
    Write-Host 'Importing resources in the background; the first run may take several minutes...'
    Invoke-Godot @('--headless', '--quiet', '--path', $projectRoot, '--log-file', $importLog, '--editor', '--import') $importLog
    foreach ($target in $targets) {
        New-Item -ItemType Directory -Path $target.Folder -Force | Out-Null
        $output = Join-Path $target.Folder 'packsoudc.exe'
        $log = Join-Path $logDirectory "$runId-$($target.Label).log"
        $started = [DateTime]::UtcNow
        Write-Host "Exporting $($target.Label)..."
        Invoke-Godot @('--headless', '--quiet', '--path', $projectRoot, '--log-file', $log, $target.Flag, $target.Name, $output) $log
        $file = Get-Item -LiteralPath $output -ErrorAction Stop
        if ($file.Length -eq 0 -or $file.LastWriteTimeUtc -lt $started.AddSeconds(-2)) {
            throw "Export did not produce a fresh executable: $output"
        }
        Write-Host "Exported: $output ($($file.Length) bytes)"
    }
    exit 0
} catch {
    [Console]::Error.WriteLine("Export failed: $($_.Exception.Message)")
    exit 1
}
