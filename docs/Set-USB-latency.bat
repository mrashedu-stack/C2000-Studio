<# : C2000 Studio - set the LaunchPad's USB latency timer to 1 ms (Windows, once per PC)
@echo off
rem The LAUNCHXL-F28379D's XDS100v2 probe is an FTDI chip (USB VID 0403, PID A6D0). Its driver holds short
rem replies up to 16 ms by default, limiting C2000 Studio's Control mode to ~60 Hz; at 1 ms it reaches ~300 Hz.
rem Same as Device Manager > Ports > XDS100 Class USB Serial Port > Properties > Port Settings > Advanced >
rem Latency Timer = 1. Only the LatencyTimer value of XDS100 COM ports is changed. Needs administrator rights.
net session >nul 2>&1
if errorlevel 1 (
  echo Windows will ask for administrator rights to change the USB latency setting...
  powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
  exit /b
)
powershell -NoProfile -ExecutionPolicy Bypass -Command "Invoke-Expression ((Get-Content -LiteralPath '%~f0' -Raw))"
pause
exit /b
#>

$pattern = if ($env:C2000_ALL_FTDI) { "VID_0403+*" } else { "VID_0403+PID_A6D0*" }
$root = "HKLM:\SYSTEM\CurrentControlSet\Enum\FTDIBUS"
$changed = @()
if (Test-Path $root) {
    foreach ($dev in Get-ChildItem $root | Where-Object { $_.PSChildName -like $pattern }) {
        foreach ($inst in Get-ChildItem $dev.PSPath) {
            $params = Join-Path $inst.PSPath "Device Parameters"
            if (-not (Test-Path $params)) { continue }
            $p = Get-ItemProperty $params
            if (-not $p.PortName) { continue }
            $old = $p.LatencyTimer
            Set-ItemProperty -Path $params -Name LatencyTimer -Value 1 -Type DWord
            $changed += "{0}: {1} ms -> 1 ms" -f $p.PortName, $(if ($null -eq $old) { "16" } else { $old })
        }
    }
}
Write-Host ""
if ($changed.Count) {
    Write-Host "C2000 Studio - USB latency set to 1 ms:" -ForegroundColor Green
    $changed | ForEach-Object { Write-Host "  $_" }
    Write-Host ""
    Write-Host "Unplug the LaunchPad, plug it in again, and reconnect in C2000 Studio."
} else {
    Write-Host "No XDS100 serial port was found on this PC." -ForegroundColor Yellow
    Write-Host "Plug the LaunchPad in once (so Windows installs its port), then run this again."
}
Write-Host ""
