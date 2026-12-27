#requires -Version 7.0
[CmdletBinding()]
param(
    [switch]$Offline, [switch]$NoLint, [switch]$UseExport, [switch]$UnsignedOnly,
    [string]$Godot, [string]$Gradle
)
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$project = "$root\android"
$game = "$root\game"
$dist = "$root\dist"
$repo = [IO.Path]::GetFullPath("$root\..\..")
$cache = "$repo\tmp\iaa114"
if (!$Godot) { $Godot = "$root\..\GhostHive_Overdrive\runtime\godot.exe" }
if (!$Gradle) { $Gradle = "$project\gradlew.bat" }
if (!$env:JAVA_HOME) { $env:JAVA_HOME = "$repo\tmp\campaign_android_1206\java\jdk-17.0.21.1+2" }
if (!$env:ANDROID_HOME) { $env:ANDROID_HOME = "$repo\tmp\campaign_android_1206\sdk" }
if ($Offline -and (Test-Path "$cache\gradle-8.14.3\bin\gradle.bat")) {
    $Gradle = "$cache\gradle-8.14.3\bin\gradle.bat"
    $env:GRADLE_USER_HOME = "$cache\gradle-home"
    $env:SCARLET_GODOT_CACHE = "$cache\repo"
}
$env:ANDROID_USER_HOME = "$project\build\android-user"
$work = Join-Path "$project\build" ('export-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $work,$dist,$env:ANDROID_USER_HOME | Out-Null
$env:APPDATA = "$project\build\roaming"
$env:LOCALAPPDATA = "$project\build\local"
New-Item -ItemType Directory -Force -Path $env:APPDATA,$env:LOCALAPPDATA | Out-Null
$assets = [IO.Path]::GetFullPath("$project\app\src\main\assets")
function Invoke-ExportStep([string]$Name,[string]$Arguments) {
    $log = Join-Path $work "$Name.log"
    $result = Start-Process -FilePath $Godot -ArgumentList "--headless --audio-driver Dummy --path ""$game"" --log-file ""$log"" $Arguments" -WindowStyle Hidden -Wait -PassThru
    if ($result.ExitCode -or !(Test-Path $log) -or (Select-String -Path $log -Pattern 'ERROR:|SCRIPT ERROR:' -Quiet)) {
        if (Test-Path $log) { Get-Content -Encoding UTF8 $log -Tail 35 }
        throw "Godot $Name failed. See $log"
    }
}
if (!$UseExport) {
    if ((& $Godot --version | Out-String) -notmatch '^4\.7\.2\.') { throw 'Use Godot 4.7.2' }
    Invoke-ExportStep 'import' '--import'
    Invoke-ExportStep 'export' "--export-pack ""Android Play Assets"" ""$work\game.zip"""
    [IO.Compression.ZipFile]::ExtractToDirectory("$work\game.zip", "$work\assets")
    foreach ($path in 'project.binary','.godot\uid_cache.bin','moon\overdrive.gdc','fonts\OFL.txt') {
        if (!(Test-Path -LiteralPath "$work\assets\$path")) { throw "Missing game file $path" }
    }
    $stamp = [DateTime]::UtcNow
    foreach ($asset in (Get-ChildItem "$work\assets" -File -Recurse -Force)) { $asset.LastWriteTimeUtc = $stamp }
    if (Test-Path -LiteralPath $assets) {
        $old = Get-Item -Force -LiteralPath $assets
        if ($old.FullName -ne $assets -or $old.LinkType -or !(Test-Path "$assets\project.binary")) { throw 'Unexpected assets directory' }
        Move-Item -LiteralPath $assets -Destination "$work\previous-assets"
    }
    Move-Item -LiteralPath "$work\assets" -Destination $assets
}
$flags = @('-p',$project,'--console','plain','--no-daemon')
if ($Offline) { $flags += '--offline' }
if ($NoLint) { $flags += @('-x',':app:lintVitalRelease') }
& $Gradle @flags ':app:bundleRelease' ':app:assembleRelease'
if ($LASTEXITCODE) { throw "Gradle failed: $LASTEXITCODE" }
if (!$UnsignedOnly) { & "$root\sign-play.ps1" }
