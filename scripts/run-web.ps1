$ErrorActionPreference='Stop'
$projectRoot=Split-Path -Parent $PSScriptRoot
$localConfig=Join-Path $projectRoot 'config\local.json'
if(!(Test-Path -LiteralPath $localConfig)){$localConfig=Join-Path $projectRoot 'config\example.json'}
$webConfig=Get-Content -LiteralPath $localConfig -Raw | ConvertFrom-Json
$webConfig.API_URL='http://127.0.0.1:8000'
$webPath=Join-Path $projectRoot 'config\web-local.json'
$webConfig | ConvertTo-Json | Set-Content -LiteralPath $webPath -Encoding utf8
Push-Location (Join-Path $projectRoot 'mobile')
try { & (Join-Path $projectRoot '.tools\flutter\bin\flutter.bat') run -d web-server --web-hostname 127.0.0.1 --web-port 5173 --dart-define-from-file=$webPath } finally {Pop-Location}
