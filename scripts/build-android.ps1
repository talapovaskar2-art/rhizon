param([switch]$Release)
$ErrorActionPreference='Stop'
$projectRoot=Split-Path -Parent $PSScriptRoot
$sdk=Join-Path $projectRoot '.tools\android-sdk'
$jdkDirectory=Join-Path $projectRoot '.tools\jdk21'
if(Test-Path -LiteralPath $jdkDirectory){$env:JAVA_HOME=(Get-ChildItem -LiteralPath $jdkDirectory -Directory|Select-Object -First 1).FullName}
if(Test-Path -LiteralPath $sdk){$env:ANDROID_HOME=$sdk}
$env:PATH="$env:JAVA_HOME\bin;$env:PATH"
$flutter=Join-Path $projectRoot '.tools\flutter\bin\flutter.bat'
Push-Location (Join-Path $projectRoot 'mobile')
try {
 & $flutter pub get
 if($LASTEXITCODE -ne 0){throw 'pub get failed'}
 & $flutter analyze --no-pub
 if($LASTEXITCODE -ne 0){throw 'Analysis failed'}
 & $flutter test --no-pub
 if($LASTEXITCODE -ne 0){throw 'Tests failed'}
 if($Release){throw 'Configure your own release signing before distributing; default output is a debug APK.'}
 & $flutter build apk --debug --dart-define-from-file=..\config\local.json
 if($LASTEXITCODE -ne 0){throw 'APK build failed'}
 $artifactDir=Join-Path $projectRoot 'output'
 New-Item -ItemType Directory -Path $artifactDir -Force | Out-Null
 Copy-Item -LiteralPath 'build\app\outputs\flutter-apk\app-debug.apk' -Destination (Join-Path $artifactDir 'rhizon-final-debug.apk')
} finally {Pop-Location}
