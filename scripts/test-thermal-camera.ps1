[CmdletBinding()]
param(
    [string]$Compiler,
    [string]$Server,
    [string]$NpcPlugin,
    [string]$Lua
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (!$Compiler) { $Compiler = Join-Path $root 'pawno/pawncc.exe' }
if (!$Server) { $Server = Join-Path $root '.local-server/samp-server.exe' }
if (!$NpcPlugin) { $NpcPlugin = Join-Path (Split-Path -Parent $Server) 'plugins/FCNPC-DL.dll' }
$Compiler = (Resolve-Path -LiteralPath $Compiler).ProviderPath
$Server = (Resolve-Path -LiteralPath $Server).ProviderPath
$NpcPlugin = (Resolve-Path -LiteralPath $NpcPlugin).ProviderPath
$testDir = Join-Path ([IO.Path]::GetTempPath()) ('sarp-thermal-' + [guid]::NewGuid().ToString('N'))
foreach ($folder in '', 'gamemodes', 'models/thermal_camera', 'plugins', 'scriptfiles/FCNPC') {
    [void](New-Item -ItemType Directory -Force -Path (Join-Path $testDir $folder))
}
$includes = @(('-i' + (Join-Path $root 'pawno/include')), ('-i' + (Join-Path $root 'gamemodes')), '-;+', '-(+', '-d3', '-E')
function Build-Pawn([string]$source, [string]$output, [string[]]$options = @()) {
    Push-Location (Split-Path -Parent (Join-Path $root $source))
    try {
        & $Compiler (Split-Path -Leaf $source) @includes @options ('-o' + (Join-Path $testDir $output))
        if ($LASTEXITCODE -ne 0) { throw "Pawn build failed for $source" }
    } finally { Pop-Location }
}
Build-Pawn 'gamemodes/SARP.pwn' 'SARP.amx'
Build-Pawn 'gamemodes/SARP.pwn' 'SARP-inventory.amx' @('THERMAL_STANDALONE_EQUIPMENT=0')
Build-Pawn 'tests/thermal_camera.pwn' 'gamemodes/thermal_test.amx'
Copy-Item -LiteralPath $Server -Destination (Join-Path $testDir 'samp-server.exe')
Copy-Item -LiteralPath $NpcPlugin -Destination (Join-Path $testDir 'plugins/FCNPC-DL.dll')
foreach ($model in 'camera.dff', 'camera.txd') {
    Copy-Item -LiteralPath (Join-Path $root "models/thermal_camera/$model") -Destination (Join-Path $testDir 'models/thermal_camera')
}
$port = 7792..7810 | Where-Object {
    !(Get-NetUDPEndpoint -LocalPort $_ -ErrorAction SilentlyContinue) -and !(Get-NetTCPConnection -LocalPort $_ -ErrorAction SilentlyContinue)
} | Select-Object -First 1
if (!$port) { throw 'No free test port.' }
$config = @('bind 127.0.0.1', "port $port", 'maxplayers 5', 'maxnpc 2', 'announce 0', 'query 0', 'useartwork 1',
    'hostname Thermal Camera tests', ('rcon_password ' + [guid]::NewGuid().ToString('N')), 'gamemode0 thermal_test 1', 'plugins FCNPC-DL')
[IO.File]::WriteAllLines((Join-Path $testDir 'server.cfg'), $config, [Text.Encoding]::ASCII)
$process = Start-Process -FilePath (Join-Path $testDir 'samp-server.exe') -WorkingDirectory $testDir -WindowStyle Hidden -PassThru
try {
    if (!$process.WaitForExit(18000)) { throw "Test server timeout. Logs in $testDir" }
} finally {
    if (!$process.HasExited) { $process.Kill(); $process.WaitForExit() }
    $process.Dispose()
}
$lines = Get-Content -LiteralPath (Join-Path $testDir 'server_log.txt')
$lines | Select-String -SimpleMatch '[TIC tests]' | ForEach-Object { Write-Output $_.Line }
if (!($lines -match '\[TIC tests\] PASS') -or ($lines -match 'Run time error|\[TIC tests\] FAIL|Failed to load')) {
    throw "Thermal camera checks failed. Logs in $testDir"
}
if ($Lua) {
    Push-Location $root
    try {
        & $Lua 'tests/thermal_camera_client.lua'
        if ($LASTEXITCODE -ne 0) { throw 'Lua client checks failed.' }
    } finally { Pop-Location }
}
Write-Output "Isolated build and logs: $testDir"
