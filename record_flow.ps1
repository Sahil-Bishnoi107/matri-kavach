# Plays the main flow on the connected phone and records the phone screen to flow.mp4 in this folder.
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
if(!(Test-Path $adb)){ $adb = "adb" }

$dev = (& $adb devices | Select-String "\tdevice$" | Select-Object -First 1)
if(!$dev){ Write-Host "No phone found. Plug it in with USB debugging on and allow this computer on the phone."; exit 1 }
$id = $dev.Line.Split("`t")[0]
Write-Host "Phone: $id"

$job = Start-Job -ScriptBlock { param($dir,$id) Set-Location $dir; flutter test integration_test/flow_video_test.dart -d $id 2>&1 } -ArgumentList $PWD.Path,$id
Write-Host "Building and installing (1-2 minutes)..."

$started = $false
while(-not $started -and $job.State -eq "Running"){
  Start-Sleep -Milliseconds 500
  if((Receive-Job $job -Keep | Out-String) -match "FLOW_START"){ $started = $true }
}
if(-not $started){ Receive-Job $job; Write-Host "The flow did not start."; exit 1 }

Write-Host "Recording..."
& $adb -s $id shell rm -f /sdcard/matri_flow.mp4
$rec = Start-Process $adb -ArgumentList "-s",$id,"shell","screenrecord","--time-limit","180","--bit-rate","8000000","/sdcard/matri_flow.mp4" -PassThru -WindowStyle Hidden

while($job.State -eq "Running"){
  Start-Sleep -Milliseconds 500
  if((Receive-Job $job -Keep | Out-String) -match "FLOW_END"){ break }
}
Start-Sleep -Seconds 2
& $adb -s $id shell pkill -INT screenrecord
Start-Sleep -Seconds 3
if(!$rec.HasExited){ $rec.Kill() }
& $adb -s $id pull /sdcard/matri_flow.mp4 "$PWD\flow.mp4"
Wait-Job $job -Timeout 60 | Out-Null
Receive-Job $job | Select-Object -Last 5
Write-Host "Saved: $PWD\flow.mp4"
