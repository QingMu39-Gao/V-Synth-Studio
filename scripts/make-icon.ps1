<#
.SYNOPSIS
    由 assets/icon.svg 同一套几何生成发行用图标。

.DESCRIPTION
    Linux 归档需要 256x256 PNG（hicolor 目录），Inno Setup 需要 .ico。
    产物已入库，构建时不再重新生成，避免各平台结果不一致。
#>
param(
    [string]$Png = '',
    [string]$Ico = ''
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
if (-not $Png) { $Png = Join-Path $root 'packaging/v-synth-studio.png' }
if (-not $Ico) { $Ico = Join-Path $root 'assets/icon.ico' }

Add-Type -AssemblyName System.Drawing

$size = 256
$scale = $size / 24.0
$bitmap = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$graphics = [System.Drawing.Graphics]::FromImage($bitmap)
$graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$graphics.Clear([System.Drawing.Color]::Transparent)

$background = New-Object System.Drawing.Drawing2D.GraphicsPath
$radius = 6 * $scale
$box = New-Object System.Drawing.RectangleF(0, 0, $size, $size)
$diameter = $radius * 2
$background.AddArc($box.Left, $box.Top, $diameter, $diameter, 180, 90)
$background.AddArc($box.Right - $diameter, $box.Top, $diameter, $diameter, 270, 90)
$background.AddArc($box.Right - $diameter, $box.Bottom - $diameter, $diameter, $diameter, 0, 90)
$background.AddArc($box.Left, $box.Bottom - $diameter, $diameter, $diameter, 90, 90)
$background.CloseFigure()

$blue = [System.Drawing.ColorTranslator]::FromHtml('#2563EB')
$graphics.FillPath((New-Object System.Drawing.SolidBrush($blue)), $background)

$points = @(
    [System.Drawing.PointF]::new(6.4 * $scale, 6.8 * $scale),
    [System.Drawing.PointF]::new(9.8 * $scale, 6.8 * $scale),
    [System.Drawing.PointF]::new(12.0 * $scale, 14.0 * $scale),
    [System.Drawing.PointF]::new(14.2 * $scale, 6.8 * $scale),
    [System.Drawing.PointF]::new(17.6 * $scale, 6.8 * $scale),
    [System.Drawing.PointF]::new(13.4 * $scale, 17.6 * $scale),
    [System.Drawing.PointF]::new(10.6 * $scale, 17.6 * $scale)
)
$graphics.FillPolygon((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)), $points)
$graphics.Dispose()

New-Item -ItemType Directory -Force (Split-Path -Parent $Png) | Out-Null
$bitmap.Save($Png, [System.Drawing.Imaging.ImageFormat]::Png)

$pixels = New-Object byte[] ($size * $size * 4)
for ($y = 0; $y -lt $size; $y++) {
    for ($x = 0; $x -lt $size; $x++) {
        $color = $bitmap.GetPixel($x, $y)
        $index = (($size - 1 - $y) * $size + $x) * 4
        $pixels[$index] = $color.B
        $pixels[$index + 1] = $color.G
        $pixels[$index + 2] = $color.R
        $pixels[$index + 3] = $color.A
    }
}
$bitmap.Dispose()

$mask = New-Object byte[] ([math]::Ceiling($size / 8.0) * $size)
$stream = New-Object System.IO.MemoryStream
$writer = New-Object System.IO.BinaryWriter($stream)
$writer.Write([uint16]0)
$writer.Write([uint16]1)
$writer.Write([uint16]1)
$writer.Write([byte]0)
$writer.Write([byte]0)
$writer.Write([byte]0)
$writer.Write([byte]0)
$writer.Write([uint16]1)
$writer.Write([uint16]32)
$writer.Write([uint32](40 + $pixels.Length + $mask.Length))
$writer.Write([uint32]22)
$writer.Write([uint32]40)
$writer.Write([int32]$size)
$writer.Write([int32]($size * 2))
$writer.Write([uint16]1)
$writer.Write([uint16]32)
$writer.Write([uint32]0)
$writer.Write([uint32]($pixels.Length + $mask.Length))
$writer.Write([int32]0)
$writer.Write([int32]0)
$writer.Write([uint32]0)
$writer.Write([uint32]0)
$writer.Write($pixels)
$writer.Write($mask)
$writer.Flush()
[System.IO.File]::WriteAllBytes($Ico, $stream.ToArray())
$writer.Dispose()

$icon = New-Object System.Drawing.Icon($Ico)
Write-Output "png: $Png"
Write-Output "ico: $Ico ($($icon.Width)x$($icon.Height))"
$icon.Dispose()
