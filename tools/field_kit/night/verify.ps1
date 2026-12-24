# Run from the repository root. Process one Godot instance at a time.
param(
    [Parameter(Mandatory)][ValidatePattern('^[0-9]{3}$')][string]$Batch,
    [Parameter(Mandatory)][string]$Godot,
    [Parameter(Mandatory)][string]$Evidence,
    [switch]$Equipped,
    [ValidateSet('Before','Check','After','Review')][string]$Phase='Check'
)
$ErrorActionPreference='Stop'
if (!(Test-Path -LiteralPath 'project.godot')) { throw 'Run from the Godot project root.' }
$items = @(Import-Csv 'tools/field_kit/night/queue.tsv' -Encoding UTF8 -Delimiter "`t" | Where-Object { $_.batch -eq $Batch })
if (!$items.Count) { throw "Unknown batch $Batch" }
$dir = Join-Path ([IO.Path]::GetFullPath($Evidence)) $Batch
if ($Equipped) {
    if ($Batch -notin '023','024','025' -or $Phase -eq 'Check') { throw 'Equipped requires a bag batch and Before/After/Review.' }
    $dir = Join-Path $dir 'equipped'
}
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
if ($Equipped) { $scene += ' -- --equipped' } else { $scene += ' --' }
$bake = "--headless --script res://tools/field_kit/bake_valuables_six.gd -- --batch $Batch"
if ($Phase -eq 'Before') {
    Invoke-FieldKitGodot 'before/proof' "$scene --batch $Batch --baseline --proof `"$dir/before`"" 'MIXED_OK'
    return
}
if ($Phase -eq 'Check') {
    Invoke-FieldKitGodot 'check' $bake "BATCH_BAKE_OK files=$($items.Count*2) write=false"
    return
}
foreach ($px in 80,60,48) {
    if (!(Test-Path -LiteralPath "$dir/before/mixed-$px.png")) { throw 'Capture Before first.' }
}
if ($Phase -eq 'After') {
    if (!$Equipped) {
        Invoke-FieldKitGodot 'bake' "$bake --write" "BATCH_BAKE_OK files=$($items.Count*2) write=true"
        Invoke-FieldKitGodot 'import' '--headless --import' ''
    }
    Invoke-FieldKitGodot 'after/proof' "$scene --batch $Batch --proof `"$dir/after`"" 'MIXED_OK'
}
$issues = @()
Add-Type -AssemblyName System.Drawing
$allowed = @{}
$gaps = @{}
foreach ($item in $items) {
    $rows = $item.mask.Split('/')
    for ($y=0; $y -lt $rows.Count; $y++) {
        for ($x=0; $x -lt $rows[$y].Length; $x++) {
            $cell=([int]$item.y+$y)*9+[int]$item.x+$x
            if ($rows[$y][$x] -eq '#') { $allowed[$cell]=$item.id } else { $gaps[$cell]=$item.id }
        }
    }
}
if ($gaps.Count) {
    # Old icons may have edge residue in unused cells. Render the same neighbors in isolation.
    New-Item -ItemType Directory -Force "$dir/control" | Out-Null
    Invoke-FieldKitGodot 'control/proof' "$scene --batch $Batch --neighbors-only --proof `"$dir/control`"" 'MIXED_OK'
}
foreach ($px in 80,60,48) {
    $outside = 0
    $overlap = 0
    $unexplained = 0
    $control = $null
    $samples = @()
    $changed = @{}
    $ids = @{}
    $w=9*$px
    $h=5*$px
    $ox=[int](800-$w/2)
    $oy=[int](508-$h/2)
    $a=[Drawing.Bitmap]::new("$dir/before/mixed-$px.png")
    $b=[Drawing.Bitmap]::new("$dir/after/mixed-$px.png")
    if ($gaps.Count) { $control=[Drawing.Bitmap]::new("$dir/control/mixed-$px.png") }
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
                $cell=[int]([math]::Floor($y/$px)*9+[math]::Floor($x/$px))
                $target=$allowed.ContainsKey($cell)
                $current=$b.GetPixel(($ox+$x),($oy+$y)).ToArgb()
                if (!$target -and $control -and $current -ne $control.GetPixel(($ox+$x),($oy+$y)).ToArgb()) {
                    $overlap++
                }
                if ($a.GetPixel(($ox+$x),($oy+$y)).ToArgb() -eq $current) { continue }
                if (!$target) {
                    $outside++
                    if (!$gaps.ContainsKey($cell)) { $unexplained++ }
                    if ($outside -le 16) {
                        $left=$a.GetPixel(($ox+$x),($oy+$y))
                        $right=$b.GetPixel(($ox+$x),($oy+$y))
                        $samples+="Neighbor at $x,$y changed from $left to $right"
                    }
                    continue
                }
                $changed[$cell]=$true
                $ids[$allowed[$cell]]=$true
            }
        }
    } finally {
        if ($control) { $control.Dispose() }
        $a.Dispose(); $b.Dispose(); $font.Dispose(); $format.Dispose(); $canvas.Dispose(); $pair.Dispose()
    }
    if ($ids.Count -ne $items.Count) { $issues+="Some icons did not change at $px px" }
    if ($unexplained) { $issues+="$unexplained differences outside the batch at $px px" }
    if ($overlap) { $issues+="$overlap pixels differ from isolated neighbors at $px px" }
    if ($outside -and !$overlap -and !$unexplained) {
        Write-Warning "Old image differed from clean neighbors in $outside gap pixels at $px px; review diff log."
    }
    $summary="$px px, $($changed.Count) target cells, $($ids.Count) items, $outside changed neighbor pixels, $overlap mismatches with isolated neighbors"
    @($summary) + $samples | Tee-Object -FilePath "$dir/diff-$px.log"
}
Invoke-FieldKitGodot 'tests' '--headless --script res://tests/run_tests.gd -- test_item_art_201.gd test_blessed_art_205.gd test_board_art.gd' ''
Get-Content "$dir/tests.log" -Encoding UTF8 -Tail 8
# Keep the zero-difference rule, but collect all three sizes and test results before failing.
if ($issues.Count) { throw ($issues -join ', ') }
