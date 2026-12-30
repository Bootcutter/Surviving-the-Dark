# Makes the small copies in art/midjourney from the originals, which are not in
# the repository. Also turns three red crosses green (the first aid tin and two
# sleeves), because the red cross is a protected symbol.
# Run from the project folder: pwsh ./art/tools/resize_midjourney.ps1 <folder with the originals>
param([Parameter(Mandatory)] [string] $Source)
Add-Type -AssemblyName System.Drawing
# Pictures of things that are not in the game yet. Take a name out when it is built.
$later = 'book', 'baseball_bat', 'guitar', 'batteries', 'padlock', 'knitted_cap', 'bolt_cutters', 'binoculars', 'alarm_clock', 'diary_page', 'torch', 'backpack'
$jpeg = [Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object MimeType -eq 'image/jpeg'
$quality = New-Object Drawing.Imaging.EncoderParameters 1
$quality.Param[0] = New-Object Drawing.Imaging.EncoderParameter ([Drawing.Imaging.Encoder]::Quality), ([long] 88)
# Where they are in the small copies: left, top, right, bottom
$crosses = @{ medicine = 85, 120, 130, 175; nurse = 356, 349, 384, 384; mechanic = 356, 349, 384, 384 }
foreach ($folder in 'items', 'screens', 'characters', 'cards') {
    foreach ($file in Get-ChildItem (Join-Path $Source $folder) -Filter *.png | Where-Object BaseName -notin $later) {
        $from = [Drawing.Image]::FromFile($file.FullName)
        $width = switch ($folder) { 'items' { 256 } 'screens' { $from.Width } default { 448 } }
        $height = [int] ($from.Height * $width / $from.Width)
        $to = New-Object Drawing.Bitmap $width, $height
        $draw = [Drawing.Graphics]::FromImage($to)
        $draw.InterpolationMode = 'HighQualityBicubic'
        $draw.DrawImage($from, 0, 0, $width, $height)
        if ($crosses.ContainsKey($file.BaseName)) {
            $left, $top, $right, $bottom = $crosses[$file.BaseName]
            for ($y = $top; $y -lt $bottom; $y++) {
                for ($x = $left; $x -lt $right; $x++) {
                    $c = $to.GetPixel($x, $y)
                    if ($c.R -gt $c.G * 1.25) {
                        $to.SetPixel($x, $y, [Drawing.Color]::FromArgb([int] ($c.G * 0.6), [int] ($c.R * 0.62), [int] ($c.B * 0.8)))
                    }
                }
            }
        }
        $draw.Dispose()
        New-Item -ItemType Directory -Force "art/midjourney/$folder" | Out-Null
        $to.Save((Join-Path (Get-Location) "art/midjourney/$folder/$($file.BaseName).jpg"), $jpeg, $quality)
        $from.Dispose()
        $to.Dispose()
    }
}
