$root = $PSScriptRoot
$bin = "$env:LOCALAPPDATA\Garmin\ConnectIQ\Sdks\connectiq-sdk-win-9.3.1-2026-12-07-7ab200325\bin"
$key = "$env:APPDATA\Garmin\ConnectIQ\developer_key.der"
$projects = @(
  @($root, "RunnerPulse.prg"),
  @("$root\desain-1-chrono-runner", "ChronoRunner.prg"),
  @("$root\desain-2-minimal-light", "MinimalLight.prg"),
  @("$root\desain-3-triathlon-hud", "TriathlonHud.prg"),
  @("$root\desain-4-sunset-glow", "SunsetGlow.prg"),
  @("$root\desain-5-trail-compass", "TrailCompass.prg"),
  @("$root\desain-6-neon-pulse", "NeonPulse.prg")
)
foreach ($p in $projects) {
  Push-Location $p[0]
  New-Item -ItemType Directory -Force -Path "bin" | Out-Null
  $out = "bin\$($p[1])"
  $log = & "$bin\monkeyc.bat" -f monkey.jungle -o $out -d fr165 -y $key 2>&1
  $ok = ($log -join "`n") -match 'BUILD SUCCESSFUL'
  Write-Output ("{0,-24} {1}" -f $p[1], $(if ($ok) { "OK  ($((Get-Item $out).Length) bytes)" } else { "FAIL`n$($log -join "`n")" }))
  Pop-Location
}
