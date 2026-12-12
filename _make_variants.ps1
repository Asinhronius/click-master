Add-Type -AssemblyName System.Drawing
$root = "E:\Workspace\click-master"
$outDir = "$root\_monet_variants"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

function Make-CoinVariant($srcPath, $zoom, $outPath) {
  $src = [System.Drawing.Image]::FromFile($srcPath)
  $outSize = 512
  $side = [math]::Min($src.Width, $src.Height) * $zoom
  $cx = $src.Width / 2; $cy = $src.Height / 2
  $x = [int]($cx - $side/2); $y = [int]($cy - $side/2)
  if ($x -lt 0) { $x = 0 }; if ($y -lt 0) { $y = 0 }
  $tmp = New-Object System.Drawing.Bitmap($outSize, $outSize)
  $g = [System.Drawing.Graphics]::FromImage($tmp)
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
  $g.DrawImage($src, (New-Object System.Drawing.Rectangle(0,0,$outSize,$outSize)), (New-Object System.Drawing.Rectangle($x,$y,[int]$side,[int]$side)), [System.Drawing.GraphicsUnit]::Pixel)
  $g.Dispose()
  $bmp = New-Object System.Drawing.Bitmap($outSize, $outSize, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $r1 = New-Object System.Drawing.Rectangle(0,0,$outSize,$outSize)
  $d1 = $tmp.LockBits($r1,[System.Drawing.Imaging.ImageLockMode]::ReadOnly,[System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
  $d2 = $bmp.LockBits($r1,[System.Drawing.Imaging.ImageLockMode]::WriteOnly,[System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $st1 = $d1.Stride; $p1 = $d1.Scan0
  $st2 = $d2.Stride; $p2 = $d2.Scan0
  $rad = ($outSize - 1) / 2.0
  for ($yy = 0; $yy -lt $outSize; $yy++) {
    for ($xx = 0; $xx -lt $outSize; $xx++) {
      $dx = $xx - $rad; $dy = $yy - $rad
      $dist = [math]::Sqrt($dx*$dx + $dy*$dy)
      $a = ($rad - 1.5 - $dist) / 1.5
      if ($a -lt 0) { $a = 0 }; if ($a -gt 1) { $a = 1 }
      $off1 = $yy * $st1 + $xx * 3
      $off2 = $yy * $st2 + $xx * 4
      $B = [System.Runtime.InteropServices.Marshal]::ReadByte($p1, $off1)
      $G = [System.Runtime.InteropServices.Marshal]::ReadByte($p1, $off1 + 1)
      $R = [System.Runtime.InteropServices.Marshal]::ReadByte($p1, $off1 + 2)
      $A = [int](255 * $a)
      [System.Runtime.InteropServices.Marshal]::WriteByte($p2, $off2, $B)
      [System.Runtime.InteropServices.Marshal]::WriteByte($p2, $off2 + 1, $G)
      [System.Runtime.InteropServices.Marshal]::WriteByte($p2, $off2 + 2, $R)
      [System.Runtime.InteropServices.Marshal]::WriteByte($p2, $off2 + 3, $A)
    }
  }
  $tmp.UnlockBits($d1); $bmp.UnlockBits($d2)
  $tmp.Dispose()
  $bmp.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png)
  $bmp.Dispose(); $src.Dispose()
}

$variants = @(
  @{ n='v1'; z=0.70; lbl='Крупнее (0.70)' },
  @{ n='v2'; z=0.85; lbl='Средне (0.85)' },
  @{ n='v3'; z=1.00; lbl='Полный кадр (1.00)' }
)
foreach ($v in $variants) {
  Make-CoinVariant "E:\Проекты\generated\5 (1).jpg" $v.z "$outDir\$($v.n)_base.png"
  Make-CoinVariant "E:\Проекты\generated\5 (2).jpg" $v.z "$outDir\$($v.n)_fire.png"
}
Copy-Item "$root\_source_images\coin_old.png" "$outDir\old_base.png" -Force

$cards = ""
foreach ($v in $variants) {
  $cards += '<div class="card"><img src="' + $v.n + '_base.png"><b>' + $v.lbl + '</b><div class="s">базовая</div></div>'
}
$cards += '<div class="card"><img src="old_base.png"><b>Старая база</b><div class="s">сравнение</div></div>'
$html = '<!DOCTYPE html><html><head><meta charset="utf-8"><style>
body{margin:0;background:#0b0b12;font-family:Segoe UI,Arial,sans-serif;color:#eee;padding:20px}
h2{text-align:center;margin:0 0 6px;color:#fbbf24}
.hint{text-align:center;color:#aaa;margin-bottom:16px;font-size:13px}
.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(220px,1fr));gap:16px}
.card{background:#15141e;border-radius:14px;padding:12px;text-align:center}
img{width:100%;border-radius:10px;background:#111}
b{display:block;margin-top:8px;color:#fde68a}
.s{font-size:11px;color:#888}
</style></head><body>
<h2>Варианты вида монеты (на примере базовой)</h2>
<div class="hint">Выберите номер — применю тот же масштаб ко всем 4 монетам</div>
<div class="grid">' + $cards + '</div>
</body></html>'
[IO.File]::WriteAllText("$outDir\index.html", $html, (New-Object System.Text.UTF8Encoding($true)))
Get-ChildItem $outDir | Select-Object Name,Length
