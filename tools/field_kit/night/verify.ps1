# Run from the repository root. Process one Godot instance at a time.
param(
    [Parameter(Mandatory)][ValidatePattern('^[0-9]{3}$')][string]$Batch,
    [Parameter(Mandatory)][string]$Godot,
    [Parameter(Mandatory)][string]$Evidence,
    [ValidateSet('Before','Check','After')][string]$Phase='Check'
)
$ErrorActionPreference='Stop'
if (!(Test-Path -LiteralPath 'project.godot')) { throw 'Run from the Godot project root.' }
$items = @(Import-Csv 'tools/field_kit/night/queue.tsv' -Encoding UTF8 -Delimiter "`t" | Where-Object { $_.batch -eq $Batch })
if (!$items.Count) { throw "Unknown batch $Batch" }
$dir = Join-Path ([IO.Path]::GetFullPath($Evidence)) $Batch
New-Item -ItemType Directory -Force "$dir/before","$dir/after" | Out-Null
function Invoke-FieldKitGodot([string]$Log,[string]$Options,[string]$Expected) {
    $logPath = "$dir/$Log.log"
    $process = Start-Process -FilePath $Godot -WindowStyle Hidden -Wait -PassThru -ArgumentList "--log-file `"$logPath`" $Options"
    $summary = Get-Content -LiteralPath $logPath -Raw -Encoding UTF8
    if ($process.ExitCode -ne 0 -or !$summary -or $summary -match 'SCRIPT ERROR|Parse Error|Failed to load script' -or ($Expected -and $summary -notmatch $Expected)) {
        Get-Content -LiteralPath $logPath -Tail 18 -Encoding UTF8
        throw "Failed at $Log"
    }
    Write-Output "OK $Log"
}
$scene = '--rendering-method gl_compatibility --resolution 1600x1000 --audio-driver Dummy --fixed-fps 48 --quit-after 150 res://tools/field_kit/night/preview.tscn'
$bake = "--headless --script res://tools/field_kit/bake_valuables_six.gd -- --batch $Batch"
if ($Phase -eq 'Before') {
    Invoke-FieldKitGodot 'before/proof' "$scene -- --batch $Batch --baseline --proof `"$dir/before`"" 'MIXED_OK'
    return
}
if ($Phase -eq 'Check') {
    Invoke-FieldKitGodot 'check' $bake "BATCH_BAKE_OK files=$($items.Count*2) write=false"
    return
}
foreach ($px in 80,60,48) {
    if (!(Test-Path -LiteralPath "$dir/before/mixed-$px.png")) { throw 'Capture Before first.' }
}
Invoke-FieldKitGodot 'bake' "$bake --write" "BATCH_BAKE_OK files=$($items.Count*2) write=true"
Invoke-FieldKitGodot 'import' '--headless --import' ''
Invoke-FieldKitGodot 'after/proof' "$scene -- --batch $Batch --proof `"$dir/after`"" 'MIXED_OK'
Add-Type -AssemblyName System.Drawing
$allowed = @{}
foreach ($item in $items) {
    $rows = $item.mask.Split('/')
    for ($y=0; $y -lt $rows.Count; $y++) {
        for ($x=0; $x -lt $rows[$y].Length; $x++) {
            if ($rows[$y][$x] -eq '#') { $allowed[([int]$item.y+$y)*9+[int]$item.x+$x]=$item.id }
        }
    }
}
foreach ($px in 80,60,48) {
    $changed = @{}
    $ids = @{}
    $w=9*$px
    $h=5*$px
    $ox=[int](800-$w/2)
    $oy=[int](508-$h/2)
    $a=[Drawing.Bitmap]::new("$dir/before/mixed-$px.png")
    $b=[Drawing.Bitmap]::new("$dir/after/mixed-$px.png")
    $pair=[Drawing.Bitmap]::new(($w*2+80),($h+96))
    $canvas=[Drawing.Graphics]::FromImage($pair)
    $canvas.Clear([Drawing.Color]::FromArgb(33,29,26))
    $font=[Drawing.Font]::new("Microsoft YaHei",23,[Drawing.FontStyle]::Regular,[Drawing.GraphicsUnit]::Pixel)
    $format=[Drawing.StringFormat]::new()
    $format.Alignment='Center'
    $format.LineAlignment='Center'
    try {
        foreach ($i in 0,1) {
            $src=if ($i) {$b} else {$a}
            $cut=$src.Clone([Drawing.Rectangle]::new(($ox-20),($oy-18),($w+40),($h+36)),[Drawing.Imaging.PixelFormat]::Format32bppArgb)
            $canvas.DrawImageUnscaled($cut,($i*($w+40)),60)
            $cut.Dispose()
            $label=if ($i) { "第 $Batch 批    ·    重绘后" } else { "第 $Batch 批    ·    重绘前" }
            $canvas.DrawString($label,$font,[Drawing.Brushes]::Wheat,[Drawing.PointF]::new((($w+40)*($i+0.5)),35),$format)
        }
        $pair.Save("$dir/bags-$px.png",[Drawing.Imaging.ImageFormat]::Png)
        for ($y=0; $y -lt $h; $y++) {
            for ($x=0; $x -lt $w; $x++) {
                if ($a.GetPixel(($ox+$x),($oy+$y)).ToArgb() -eq $b.GetPixel(($ox+$x),($oy+$y)).ToArgb()) { continue }
                $cell=[int]([math]::Floor($y/$px)*9+[math]::Floor($x/$px))
                if (!$allowed.ContainsKey($cell)) { throw "Changed neighbor at $x,$y ($px px)" }
                $changed[$cell]=$true
                $ids[$allowed[$cell]]=$true
            }
        }
    } finally {
        $a.Dispose(); $b.Dispose(); $font.Dispose(); $format.Dispose(); $canvas.Dispose(); $pair.Dispose()
    }
    if ($ids.Count -ne $items.Count) { throw "Some icons did not change at $px px" }
    "$px px, $($changed.Count) cells, $($ids.Count) items" | Tee-Object -FilePath "$dir/diff-$px.log"
}
Invoke-FieldKitGodot 'tests' '--headless --script res://tests/run_tests.gd -- test_item_art_201.gd test_blessed_art_205.gd test_board_art.gd' ''
Get-Content "$dir/tests.log" -Encoding UTF8 -Tail 8
