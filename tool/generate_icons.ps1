# Genera los iconos PNG del lanzador Android (Windows PowerShell).
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File tool/generate_icons.ps1
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot
$sizes = [ordered]@{
  'mipmap-mdpi'    = 48
  'mipmap-hdpi'    = 72
  'mipmap-xhdpi'   = 96
  'mipmap-xxhdpi'  = 144
  'mipmap-xxxhdpi' = 192
}

$navy = [System.Drawing.Color]::FromArgb(19, 35, 47)
$orange = [System.Drawing.Color]::FromArgb(242, 140, 40)

foreach ($carpeta in $sizes.Keys) {
  $s = $sizes[$carpeta]
  $bmp = New-Object System.Drawing.Bitmap($s, $s)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
  $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
  $g.Clear($navy)

  # Hexagono naranja (tuerca) centrado.
  $cx = [float]($s / 2.0)
  $cy = [float]($s / 2.0)
  $r = [float]($s * 0.36)
  $pts = New-Object 'System.Drawing.PointF[]' 6
  for ($i = 0; $i -lt 6; $i++) {
    $ang = [Math]::PI / 3.0 * $i
    $pts[$i] = New-Object System.Drawing.PointF(
      [float]($cx + $r * [Math]::Cos($ang)),
      [float]($cy + $r * [Math]::Sin($ang))
    )
  }
  $brushOrange = New-Object System.Drawing.SolidBrush($orange)
  $g.FillPolygon($brushOrange, $pts)

  # Iniciales OC en azul marino.
  $fontSize = [float]($s * 0.27)
  $font = New-Object System.Drawing.Font('Segoe UI', $fontSize, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
  $brushNavy = New-Object System.Drawing.SolidBrush($navy)
  $sf = New-Object System.Drawing.StringFormat
  $sf.Alignment = [System.Drawing.StringAlignment]::Center
  $sf.LineAlignment = [System.Drawing.StringAlignment]::Center
  $rect = New-Object System.Drawing.RectangleF([float]0, [float]($s * 0.035), [float]$s, [float]$s)
  $g.DrawString('OC', $font, $brushNavy, $rect, $sf)

  $dir = Join-Path $root "android/app/src/main/res/$carpeta"
  New-Item -ItemType Directory -Force -Path $dir | Out-Null
  $destino = Join-Path $dir 'ic_launcher.png'
  $bmp.Save($destino, [System.Drawing.Imaging.ImageFormat]::Png)

  $g.Dispose()
  $bmp.Dispose()
  $font.Dispose()
  $brushOrange.Dispose()
  $brushNavy.Dispose()
  $sf.Dispose()
  Write-Output "Icono $carpeta/ic_launcher.png (${s}x${s})"
}
