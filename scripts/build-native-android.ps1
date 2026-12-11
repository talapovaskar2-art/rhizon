param([switch]$Checks)
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$project = Join-Path $projectRoot 'android-native'
$bundledJava = Join-Path $projectRoot '.tools/jdk21/jdk-21.0.13.1+2'
if (!(Test-Path Env:JAVA_HOME) -and (Test-Path $bundledJava)) { $env:JAVA_HOME = $bundledJava }
if (!(Test-Path (Join-Path $project 'local.properties'))) {
    $sdkPath = if ($env:ANDROID_HOME) { $env:ANDROID_HOME } elseif (Test-Path (Join-Path $projectRoot '.tools/android-sdk')) { Join-Path $projectRoot '.tools/android-sdk' } else { Join-Path $env:LOCALAPPDATA 'Android/Sdk' }
    if (!(Test-Path $sdkPath)) { throw 'Install Android SDK or set ANDROID_HOME.' }
    Set-Content (Join-Path $project 'local.properties') ('sdk.dir=' + $sdkPath.Replace('\','/').Replace(':','\:'))
}
$tasks = @(':app:assembleDebug')
if($Checks) { $tasks += @(':app:testDebugUnitTest', ':app:lintDebug') }
& (Join-Path $project 'gradlew.bat') -p $project @tasks --console=plain
if($LASTEXITCODE -ne 0) { throw 'Native Android build failed.' }
$output = Join-Path $projectRoot 'output'
New-Item -ItemType Directory -Force $output | Out-Null
Copy-Item (Join-Path $project 'app/build/outputs/apk/debug/app-debug.apk') (Join-Path $output 'rhizon-native-wifi-debug.apk') -Force
Write-Output (Join-Path $output 'rhizon-native-wifi-debug.apk')
