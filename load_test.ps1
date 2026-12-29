# Runs a separate server and scripted clients over the real network code, with a
# slow and lossy line, then compares every client with the server.
param([int]$Clients = 10, [int]$Seconds = 40, [int]$DelayMs = 150, [double]$Loss = 2, [int]$Attackers = 48, [int]$Port = 24900, [string[]]$HostOptions = @())
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$godot = $env:GODOT
if (-not $godot) { $godot = (Get-ChildItem 'tools/godot' -Filter '*win64.exe' | Select-Object -First 1).FullName }
New-Item -ItemType Directory -Force build/load | Out-Null

function Start-Game([string]$Name, [string[]]$Options) {
    $log = "build/load/$Name.log"
    $arguments = @('--headless', '--path', '.', '--') + $Options
    Start-Process $godot $arguments -PassThru -WindowStyle Hidden -RedirectStandardOutput $log -RedirectStandardError "build/load/$Name.err"
}

$all = @()
try {
    $server = Start-Game 'server' (@('--server', "--port=$Port", "--seconds=$($Seconds + 3)", "--report-at=$($Seconds - 2)", "--attackers=$Attackers") + $HostOptions)
    $all += $server
    Start-Sleep -Milliseconds 1500
    # They compare notes a little before the first one leaves.
    foreach ($i in 1..$Clients) {
        $all += Start-Game "client$i" @('--join=127.0.0.1', "--port=$Port", "--bot=$i", "--name=Bot$i", "--delay-ms=$DelayMs", "--loss=$Loss", "--seconds=$Seconds", "--report-at=$($Seconds - 4)")
    }
    # Sample the server's processor use while everyone is playing.
    Start-Sleep -Seconds 12
    $before = $server.TotalProcessorTime.TotalSeconds; Start-Sleep -Seconds 10; $server.Refresh()
    $cpu = ($server.TotalProcessorTime.TotalSeconds - $before) / 10
    $all | ForEach-Object { if (-not $_.WaitForExit(($Seconds + 30) * 1000)) { throw 'A game did not finish' } }
}
finally {
    $all | Where-Object { -not $_.HasExited } | Stop-Process -Force
}

function Read-Result([string]$Name) {
    $line = Get-Content "build/load/$Name.log" | Where-Object { $_ -like 'RESULT *' } | Select-Object -Last 1
    if (-not $line) { throw "$Name gave no result; see build/load/$Name.log" }
    $line.Substring(7) | ConvertFrom-Json
}
$truth = Read-Result 'server'
$bad = 0; $corrections = 0; $largest = 0.0
foreach ($i in 1..$Clients) {
    $seen = Read-Result "client$i"
    if ($seen.error) { Write-Host "client$i failed: $($seen.error)"; $bad++; continue }
    $corrections += $seen.corrections
    $largest = [Math]::Max($largest, $seen.largest_correction)
    foreach ($key in $seen.summary.PSObject.Properties.Name) {
        $mine = @($seen.summary.$key)
        $reference = @($truth.summary.$key)
        $far = $mine.Count -ne $reference.Count
        for ($n = 0; -not $far -and $n -lt $mine.Count; $n++) { $far = [Math]::Abs($mine[$n] - $reference[$n]) -gt 0.05 }
        if ($far) { Write-Host "client$i differs on ${key}: $mine, server $reference"; $bad++ }
    }
    if (@($seen.summary.PSObject.Properties.Name -like 'player *').Count -ne $Clients) { Write-Host "client$i does not see $Clients players"; $bad++ }
}
$scriptErrors = @(Get-ChildItem build/load -Filter '*.err' | Get-Content | Where-Object { $_ -match 'ERROR' })
if ($scriptErrors.Count) { $scriptErrors | Select-Object -First 5 | Write-Host; $bad++ }
$kbit = $truth.sent_bytes * 8 / 1000 / $truth.seconds
Write-Host ("{0} clients, {1} ms each way, {2}% loss, {3} s" -f $Clients, $DelayMs, $Loss, $Seconds)
Write-Host ("Server upload: {0:N0} kbit/s in all, {1:N0} per client" -f $kbit, ($kbit / $Clients))
Write-Host ("Server tick: {0:N1} ms on average, slowest {1:N1} ms, of 16.7 ms available, with {2} attackers" -f $truth.tick_ms, $truth.slowest_tick_ms, $truth.attackers)
Write-Host ("Server processor: {0:P0} of one core" -f $cpu)
Write-Host ("Corrections: {0:N1} per player per minute, largest {1:N2} m" -f ($corrections / $Clients / $Seconds * 60), $largest)
if ($bad) { Write-Host "FAILED: $bad differences"; exit 1 }
Write-Host 'In sync.'
