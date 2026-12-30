# Makes the small copies in art/midjourney from the originals, which are not in
# the repository. Also turns the red cross on the first aid tin green, because
# the red cross is a protected symbol.
# Run from the project folder: pwsh ./art/tools/resize_midjourney.ps1 <folder with the originals>
param([Parameter(Mandatory)] [string] $Source)
Add-Type -AssemblyName System.Drawing
$jpeg = [Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object MimeType -eq 'image/jpeg'
$quality = New-Object Drawing.Imaging.EncoderParameters 1
$quality.Param[0] = New-Object Drawing.Imaging.EncoderParameter ([Drawing.Imaging.Encoder]::Quality), ([long] 88)
foreach ($folder in 'items', 'screens') {
    foreach ($file in Get-ChildItem (Join-Path $Source $folder) -Filter *.png | Where-Object BaseName -ne 'book') {
        $from = [Drawing.Image]::FromFile($file.FullName)
        $width = if ($folder -eq 'items') { 256 } else { $from.Width }
        $height = [int] ($from.Height * $width / $from.Width)
        $to = New-Object Drawing.Bitmap $width, $height
        $draw = [Drawing.Graphics]::FromImage($to)
        $draw.InterpolationMode = 'HighQualityBicubic'
        $draw.DrawImage($from, 0, 0, $width, $height)
        if ($file.BaseName -eq 'medicine') {
            for ($y = 120; $y -lt 175; $y++) {
                for ($x = 85; $x -lt 130; $x++) {
                    $c = $to.GetPixel($x, $y)
                    if ($c.R -gt $c.G * 1.25) {
                        $to.SetPixel($x, $y, [Drawing.Color]::FromArgb([int] ($c.G * 0.6), [int] ($c.R * 0.62), [int] ($c.B * 0.8)))
                    }
                }
            }
        }
        $draw.Dispose()
        $to.Save((Join-Path (Get-Location) "art/midjourney/$folder/$($file.BaseName).jpg"), $jpeg, $quality)
        $from.Dispose()
        $to.Dispose()
    }
}
