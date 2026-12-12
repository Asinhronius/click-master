Add-Type -AssemblyName System.Drawing
$root = "E:\Workspace\click-master"

function Make-Coin($srcPath, $outPath) {
  $src = [System.Drawing.Image]::FromFile($srcPath)
  $outSize = 512
  $side = [math]::Min($src.Width, $src.Height)
  $cx = $src.Width / 2; $cy = $src.Height / 2
  $x = [int]($cx - $side/2); $y = [int]($cy - $side/2)
  $tmp = New-Object System.Drawing.Bitmap($outSize, $outSize)
  $g = [System.Drawing.Graphics]::FromImage($tmp)
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
  $g.DrawImage($src, (New-Object System.Drawing.Rectangle(0,0,$outSize,$outSize)), (New-Object System.Drawing.Rectangle($x,$y,$side,$side)), [System.Drawing.GraphicsUnit]::Pixel)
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

Make-Coin "E:\Проекты\generated\5 (2).jpg" "$root\assets\coin_fire.png"
Make-Coin "E:\Проекты\generated\5 (3).jpg" "$root\assets\coin_void.png"
Make-Coin "E:\Проекты\generated\5 (4).jpg" "$root\assets\coin_legendary.png"
Copy-Item "$root\_source_images\coin_old.png" "$root\assets\coin.png" -Force
Get-ChildItem "$root\assets\coin*.png" | Select-Object Name,Length
