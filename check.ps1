# Imports the project, runs the tests and builds the game package.
# Finds Godot through $env:GODOT, then tools/godot/, then PATH.
$ErrorActionPreference = 'Continue'
Set-Location $PSScriptRoot

$godot = $env:GODOT
if (-not $godot) {
    $local = Get-ChildItem 'tools/godot' -Filter '*console.exe' -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($local) { $godot = $local.FullName }
}
if (-not $godot) {
    $cmd = Get-Command godot -ErrorAction SilentlyContinue
    if ($cmd) { $godot = $cmd.Source }
}
if (-not $godot) {
    Write-Host 'Godot was not found. See "Set up" in README.md.'
    exit 1
}

function Invoke-Step([string]$Name, [string[]]$Arguments, [string]$MustPrint) {
    Write-Host "== $Name"
    $log = @(& $godot @Arguments 2>&1 | ForEach-Object { "$_" })
    $code = $LASTEXITCODE
    $log | ForEach-Object { Write-Host $_ }
    # Godot can exit with 0 after an error, so the log is checked too.
    $errors = @($log | Where-Object { $_ -match '^\s*(SCRIPT |USER )?ERROR:' -or $_ -match 'Parse Error' })
    $missing = $MustPrint -and -not ($log -match $MustPrint)
    if ($code -ne 0 -or $errors.Count -gt 0 -or $missing) {
        Write-Host "FAILED: $Name (exit code $code, $($errors.Count) errors)"
        exit 1
    }
}

New-Item -ItemType Directory -Force build | Out-Null
$pack = 'build/surviving-the-dark.pck'
if (Test-Path $pack) { Remove-Item $pack }

Invoke-Step 'Import' @('--headless', '--path', '.', '--import')
Invoke-Step 'Tests' @('--headless', '--path', '.', '--fixed-fps', '60', '--quit-after', '400000', '--script', 'res://tests/run_tests.gd') 'ALL TESTS PASSED'
Invoke-Step 'Build' @('--headless', '--path', '.', '--export-pack', 'Windows Desktop', $pack)
if (-not (Test-Path $pack)) { Write-Host 'FAILED: Build made no package'; exit 1 }
Write-Host 'Everything passed.'
