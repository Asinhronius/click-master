# Нарезка ассетов для «Клик Мастер» под Яндекс Игры
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$assets = Join-Path $root 'assets'
New-Item -ItemType Directory -Force -Path $assets | Out-Null

$cs = @'
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;

public static class CmAssets
{
    static void SaveJpeg(Bitmap bmp, string path, long quality)
    {
        ImageCodecInfo enc = null;
        foreach (var c in ImageCodecInfo.GetImageEncoders())
            if (c.FormatID == ImageFormat.Jpeg.Guid) enc = c;
        var ps = new EncoderParameters(1);
        ps.Param[0] = new EncoderParameter(System.Drawing.Imaging.Encoder.Quality, quality);
        bmp.Save(path, enc, ps);
        ps.Dispose();
    }

    static Bitmap CropScale(Image src, RectangleF relCrop, int tw, int th)
    {
        int x = (int)(src.Width * relCrop.X);
        int y = (int)(src.Height * relCrop.Y);
        int w = (int)(src.Width * relCrop.Width);
        int h = (int)(src.Height * relCrop.Height);
        var bmp = new Bitmap(tw, th);
        using (var g = Graphics.FromImage(bmp))
        {
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.InterpolationMode = InterpolationMode.HighQualityBicubic;
            g.PixelOffsetMode = PixelOffsetMode.HighQuality;
            g.DrawImage(src, new Rectangle(0, 0, tw, th), new Rectangle(x, y, w, h), GraphicsUnit.Pixel);
        }
        return bmp;
    }

    // Удаление синих «линий тапа» с исходной иконки: перекраска в золото
    static void CleanBlue(Bitmap bmp)
    {
        int s = bmp.Width;
        for (int y = 0; y < s; y++)
        {
            for (int x = 0; x < s; x++)
            {
                Color c = bmp.GetPixel(x, y);
                if (c.A < 8) continue;
                if (c.B > 110 && c.B - c.R > 35 && c.B - c.G > 20)
                {
                    // золотой оттенок вместо синего
                    int rr = 245, gg = 170, bb = 40;
                    bmp.SetPixel(x, y, Color.FromArgb(c.A, rr, gg, bb));
                }
            }
        }
    }

    // Золотой обод поверх края (скрывает артефакты обрезки)
    static void DrawRing(Bitmap bmp)
    {
        int s = bmp.Width;
        using (var g = Graphics.FromImage(bmp))
        {
            g.SmoothingMode = SmoothingMode.AntiAlias;
            var path = new GraphicsPath();
            float outer = s * 0.5f - 0.5f;
            float inner = outer * 0.90f;
            path.AddEllipse(s / 2f - outer, s / 2f - outer, outer * 2, outer * 2);
            path.AddEllipse(s / 2f - inner, s / 2f - inner, inner * 2, inner * 2);
            var brush = new LinearGradientBrush(new RectangleF(0, 0, s, s),
                Color.FromArgb(255, 255, 236, 150), Color.FromArgb(255, 200, 130, 20), 60f);
            g.FillPath(brush, path);
            brush.Dispose();

            // тонкая тёмная кромка снаружи
            using (var pen = new Pen(Color.FromArgb(90, 90, 45, 0), Math.Max(1f, s * 0.006f)))
                g.DrawEllipse(pen, s / 2f - outer, s / 2f - outer, outer * 2, outer * 2);

            path.Dispose();
        }
    }

    // Круглая маска с суперсэмплингом (сглаженные края)
    static Bitmap CircleMask(Image src, RectangleF relCrop, int outSize)
    {
        int x = (int)(src.Width * relCrop.X);
        int y = (int)(src.Height * relCrop.Y);
        int s = (int)(src.Width * relCrop.Width);

        int ss = outSize * 2;
        var tmp = new Bitmap(ss, ss);
        using (var g = Graphics.FromImage(tmp))
        {
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.InterpolationMode = InterpolationMode.HighQualityBicubic;
            g.PixelOffsetMode = PixelOffsetMode.HighQuality;
            g.DrawImage(src, new Rectangle(0, 0, ss, ss), new Rectangle(x, y, s, s), GraphicsUnit.Pixel);
        }

        var outBmp = new Bitmap(outSize, outSize, PixelFormat.Format32bppArgb);
        float r = outSize / 2f;
        for (int oy = 0; oy < outSize; oy++)
        {
            for (int ox = 0; ox < outSize; ox++)
            {
                double accA = 0, accR = 0, accG = 0, accB = 0;
                for (int sy = 0; sy < 2; sy++)
                {
                    for (int sx = 0; sx < 2; sx++)
                    {
                        int px = ox * 2 + sx, py = oy * 2 + sy;
                        Color c = tmp.GetPixel(px, py);
                        double dx = (px + 0.5) - r * 2;
                        double dy = (py + 0.5) - r * 2;
                        double dist = Math.Sqrt(dx * dx + dy * dy);
                        double a = (r * 2 - 1.5 - dist) / 3.0;
                        if (a < 0) a = 0; if (a > 1) a = 1;
                        accA += a * 255.0;
                        accR += c.R * a; accG += c.G * a; accB += c.B * a;
                    }
                }
                double A = accA / 4.0;
                if (A < 1) { outBmp.SetPixel(ox, oy, Color.Transparent); continue; }
                int rr = (int)(accR / 4.0 / (A / 255.0));
                int gg = (int)(accG / 4.0 / (A / 255.0));
                int bb = (int)(accB / 4.0 / (A / 255.0));
                if (rr > 255) rr = 255; if (gg > 255) gg = 255; if (bb > 255) bb = 255;
                outBmp.SetPixel(ox, oy, Color.FromArgb((int)A, rr, gg, bb));
            }
        }
        tmp.Dispose();
        return outBmp;
    }

    public static void Run(string dir)
    {
        string desk = @"E:\Проекты\generated\";
        var icon = Image.FromFile(desk + "Gemini_Generated_Image_y93zeny93zeny93z.png");
        var cover = Image.FromFile(desk + "5 (1).jpg");
        var scene = Image.FromFile(desk + "3.jpg");

        // 1) Иконка 512x512
        using (var b = CropScale(icon, new RectangleF(0, 0, 1, 1), 512, 512))
            b.Save(System.IO.Path.Combine(dir, "icon.png"), ImageFormat.Png);

        // 2) Обложка 1920x1080
        using (var b = CropScale(cover, new RectangleF(0, 0, 1, 1), 1920, 1080))
            b.Save(System.IO.Path.Combine(dir, "cover_wide.png"), ImageFormat.Png);

        // 3) Витринная 800x600 — акцент на сундуке
        using (var b = CropScale(cover, new RectangleF(0.53f, 0.06f, 0.44f, 0.88f), 800, 600))
            b.Save(System.IO.Path.Combine(dir, "cover_window.png"), ImageFormat.Png);

        // 4) Фон мастерской — левая часть сцены без HUD и магазина
        using (var b = CropScale(scene, new RectangleF(0.02f, 0.09f, 0.36f, 0.88f), 1000, 1400))
            SaveJpeg(b, System.IO.Path.Combine(dir, "bg.jpg"), 82);

        // 5) Кот-монета (круглая, с прозрачностью)
        using (var b = CircleMask(icon, new RectangleF(0.20f, 0.18f, 0.60f, 0.60f), 512))
        {
            CleanBlue(b);
            DrawRing(b);
            b.Save(System.IO.Path.Combine(dir, "coin.png"), ImageFormat.Png);
        }

        icon.Dispose(); cover.Dispose(); scene.Dispose();
    }
}
'@

$csPath = Join-Path $root '_assets.cs'
$enc = New-Object System.Text.UTF8Encoding($true)
[System.IO.File]::WriteAllText($csPath, $cs, $enc)

$csc = Join-Path $env:windir 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (-not (Test-Path $csc)) { $csc = Join-Path $env:windir 'Microsoft.NET\Framework\v4.0.30319\csc.exe' }
& $csc /nologo /utf8output /target:library /out:"$root\_assets.dll" "$csPath"
if ($LASTEXITCODE -ne 0) { throw 'csc failed' }

[System.Reflection.Assembly]::LoadFrom((Join-Path $root '_assets.dll')) | Out-Null
[CmAssets]::Run($assets)

Remove-Item $csPath, (Join-Path $root '_assets.dll') -Force -ErrorAction SilentlyContinue
Get-ChildItem $assets | ForEach-Object { "  {0}  {1} KB" -f $_.Name, [math]::Round($_.Length / 1KB) }
