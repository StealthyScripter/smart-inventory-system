$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
function Ink($hex) { [Drawing.ColorTranslator]::FromHtml($hex) }
$paper = Ink '#F8F5EA'
$dark = Ink '#152B29'
$muted = Ink '#405854'
$green = Ink '#CEEBDB'
$teal = Ink '#084A41'
$mint = Ink '#BCF3CD'
$amber = Ink '#FFAD57'
$white = Ink '#FFFFFF'
$folder = Join-Path (Split-Path $PSScriptRoot) 'screenshots'
$dashboard = [Drawing.Image]::FromFile((Join-Path $folder 'dashboard-desktop.png'))
$inventory = [Drawing.Image]::FromFile((Join-Path $folder 'inventory-desktop.png'))
$products = [Drawing.Image]::FromFile((Join-Path $folder 'products-desktop.png'))

function Write-Copy($canvas, [string]$copy, [int]$size, $color, [int]$left, [int]$top, [switch]$Bold) {
    $style = if ($Bold) { [Drawing.FontStyle]::Bold } else { [Drawing.FontStyle]::Regular }
    $font = [Drawing.Font]::new('Segoe UI', $size, $style, [Drawing.GraphicsUnit]::Pixel)
    $brush = [Drawing.SolidBrush]::new($color)
    try { $canvas.DrawString($copy, $font, $brush, [single]$left, [single]$top) }
    finally { $font.Dispose(); $brush.Dispose() }
}

function Fill-Panel($canvas, $color, [int]$left, [int]$top, [int]$width, [int]$height) {
    $brush = [Drawing.SolidBrush]::new($color)
    try { $canvas.FillRectangle($brush, $left, $top, $width, $height) }
    finally { $brush.Dispose() }
}

function Save-Graphic([string]$name, [int]$width, [int]$height, $background, [scriptblock]$draw) {
    $bitmap = [Drawing.Bitmap]::new($width, $height)
    $canvas = [Drawing.Graphics]::FromImage($bitmap)
    try {
        $canvas.Clear($background)
        $canvas.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $canvas.TextRenderingHint = [Drawing.Text.TextRenderingHint]::AntiAliasGridFit
        & $draw $canvas
        $bitmap.Save((Join-Path $PSScriptRoot $name), [Drawing.Imaging.ImageFormat]::Png)
    }
    finally { $canvas.Dispose(); $bitmap.Dispose() }
}

function Headline($canvas, [string]$copy, $size, $color, $x, $y) {
    Write-Copy $canvas ($copy.Replace('|', [char]10)) $size $color $x $y -Bold
}

function Brand($canvas, $foreground, $background, $accent, [int]$x, [int]$y) {
    Fill-Panel $canvas $background $x $y 30 30
    Fill-Panel $canvas $accent ($x + 7) ($y + 7) 7 7
    Fill-Panel $canvas $accent ($x + 16) ($y + 7) 7 7
    Fill-Panel $canvas $accent ($x + 7) ($y + 16) 16 7
    Write-Copy $canvas 'Smart Inventory System' 22 $foreground ($x + 37) ($y - 1) -Bold
}

function Frame($canvas, $source, [int]$x, [int]$y, [int]$width, [int[]]$crop) {
    $height = [int][Math]::Round($width * $crop[3] / $crop[2])
    Fill-Panel $canvas ([Drawing.Color]::FromArgb(39, $dark)) ($x + 5) ($y + 8) $width ($height + 27)
    Fill-Panel $canvas (Ink '#25364B') $x $y $width ($height + 27)
    Fill-Panel $canvas $amber ($x + 12) ($y + 10) 7 7
    Fill-Panel $canvas (Ink '#91A0AE') ($x + 22) ($y + 10) 7 7
    Fill-Panel $canvas (Ink '#91A0AE') ($x + 32) ($y + 10) 7 7
    $target = [Drawing.Rectangle]::new($x, ($y + 27), $width, $height)
    $canvas.DrawImage($source, $target, $crop[0], $crop[1], $crop[2], $crop[3], [Drawing.GraphicsUnit]::Pixel)
}

try {
    Save-Graphic 'product-hero.png' 1600 900 $paper {
        param($canvas)
        Fill-Panel $canvas $green 644 0 956 900
        $dot = Ink '#ACD2BD'
        for ($x = 675; $x -lt 1600; $x += 37) {
            for ($y = 28; $y -lt 900; $y += 37) { Fill-Panel $canvas $dot $x $y 2 2 }
        }
        Brand $canvas $dark $teal $mint 75 82
        Headline $canvas 'See stock|across every|location.' 83 $dark 63 206
        Write-Copy $canvas ('Check quantities, see what is|running low, and review recent|stock changes.'.Replace('|', [char]10)) 30 $muted 72 570
        Frame $canvas $dashboard 704 149 817 @(277, 88, 1481, 472)
        Frame $canvas $inventory 787 445 734 @(294, 171, 1457, 611)
    }
    Save-Graphic 'feature-banner.png' 1024 500 $teal {
        param($canvas)
        Fill-Panel $canvas $mint 526 0 498 500
        Brand $canvas $white $mint $teal 44 48
        Headline $canvas 'See what needs|restocking.' 52 $white 35 134
        Write-Copy $canvas ('Spot items below their|reorder points at a glance.'.Replace('|', [char]10)) 24 $mint 41 305
        Frame $canvas $dashboard 558 118 431 @(294, 106, 724, 410)
    }
    Save-Graphic 'social-announcement.png' 1080 1080 $paper {
        param($canvas)
        Fill-Panel $canvas $green 0 437 1080 643
        Fill-Panel $canvas $amber 0 0 1080 9
        Brand $canvas $dark $teal $mint 65 62
        Headline $canvas 'One product.|Multiple locations.' 79 $dark 52 125
        Write-Copy $canvas 'Compare on-hand stock without switching views.' 29 $muted 61 342
        Frame $canvas $inventory 64 481 952 @(301, 304, 1210, 628)
    }
    Save-Graphic 'feature-overview.png' 1200 1500 $paper {
        param($canvas)
        Brand $canvas $dark $teal $mint 62 59
        Headline $canvas 'A closer look at your inventory' 62 $dark 53 114
        $rows = @(
            @{ Title = 'See where|stock sits'; Body = 'Compare available units|across locations.'; Image = $inventory; Crop = @(302, 392, 1200, 480) },
            @{ Title = 'Find items|running low'; Body = 'Spot products below|their reorder point.'; Image = $dashboard; Crop = @(298, 245, 711, 286) },
            @{ Title = 'Manage the|product catalog'; Body = 'See SKUs, suppliers,|and reorder points.'; Image = $products; Crop = @(302, 204, 1438, 575) }
        )
        for ($index = 0; $index -lt $rows.Count; $index++) {
            $row = $rows[$index]
            $top = 249 + $index * 379
            Fill-Panel $canvas (Ink '#B9CDC2') 62 $top 1075 1
            Headline $canvas $row.Title 43 $dark 53 ($top + 49)
            Write-Copy $canvas ($row.Body.Replace('|', [char]10)) 24 $muted 59 ($top + 179)
            Frame $canvas $row.Image 440 ($top + 32) 696 $row.Crop
        }
    }
}
finally { $dashboard.Dispose(); $inventory.Dispose(); $products.Dispose() }
