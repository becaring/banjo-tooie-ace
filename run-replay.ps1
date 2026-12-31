# run-replay.ps1: starts one power-on replay with a fresh copy of the save. Nothing outside this folder is changed.
# Example: .\run-replay.ps1 -BizHawk C:\BizHawk-2.11.1 -Rom C:\roms\tooie.z64 -Mode escape
param([Parameter(Mandatory)][string]$BizHawk,[Parameter(Mandatory)][string]$Rom,[ValidateSet('escape','control','escape-ares','control-ares','cheats-off')][string]$Mode='escape',[switch]$Fast,[switch]$Play,[switch]$Hidden)
$ErrorActionPreference='Stop'; $kit=$PSScriptRoot; $exe=Join-Path $BizHawk 'EmuHawk.exe'; $Rom=(Resolve-Path $Rom).Path
if(-not (Test-Path $exe)){ throw "EmuHawk.exe not found in $BizHawk" }
$sha=(Get-FileHash $Rom -Algorithm SHA1).Hash; if($sha -ne 'AF1A89E12B638B8D82CC4C085C8E01D4CBA03FB3'){ throw "Wrong ROM (SHA-1 $sha). Needed: Banjo-Tooie (USA), .z64 byte order, SHA-1 AF1A89E12B638B8D82CC4C085C8E01D4CBA03FB3" }
$v=(Get-Item $exe).VersionInfo.ProductVersion; if($v -notlike '2.11.1*'){ Write-Warning "BizHawk $v found; the recording was made on 2.11.1 and may not stay in sync" }
$run=Join-Path $kit "output\run-$Mode"; New-Item -ItemType Directory -Force $run | Out-Null
$save=if($Mode -eq 'cheats-off'){'before-cheats-off.SaveRAM'}else{'start-cheats-off.SaveRAM'}
Copy-Item (Join-Path $kit "save\$save") (Join-Path $run 'Banjo-Tooie (USA).SaveRAM') -Force   # BizHawk rewrites the save at exit, so every run gets a new copy
$cfg=Join-Path $run 'config.json'; (Get-Content (Join-Path $kit $(if($Mode -like '*-ares'){'config\bizhawk-2.11.1-n64-ares.json'}else{'config\bizhawk-2.11.1-n64.json'})) -Raw).Replace('@SAVEDIR@',$run.Replace('\','/')) | Set-Content $cfg -Encoding UTF8
$env:KIT_DIR=$kit; $env:KIT_MODE=$Mode; $env:KIT_FAST=[int]$Fast.IsPresent; $env:KIT_PLAY=[int]$Play.IsPresent
$style=if($Hidden){'Hidden'}else{'Normal'}
$p=Start-Process $exe -ArgumentList "`"--config=$cfg`"","`"--lua=$(Join-Path $kit 'ace_replay.lua')`"","`"$Rom`"" -WorkingDirectory $BizHawk -WindowStyle $style -PassThru
Write-Host "Running $Mode. At normal speed this takes about 10 to 15 minutes; -Fast is much quicker."
if($Play){ Write-Host 'The emulator stays open for you after the escape.'; return }
$p.WaitForExit(); Get-Content (Join-Path $kit "output\$Mode.log") | Select-Object -Last 8
if($Mode -eq 'cheats-off'){ $a=(Get-FileHash (Join-Path $run 'Banjo-Tooie (USA).SaveRAM')).Hash; $b=(Get-FileHash (Join-Path $kit 'save\start-cheats-off.SaveRAM')).Hash; Write-Host "resulting save identical to save\start-cheats-off.SaveRAM: $($a -eq $b)" }
