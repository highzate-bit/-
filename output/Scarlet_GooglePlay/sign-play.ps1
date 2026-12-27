#requires -Version 7.0
[CmdletBinding()]
param([switch]$Initialize)
$ErrorActionPreference = 'Stop'
$repo = [IO.Path]::GetFullPath("$PSScriptRoot\..\..")
if (!$env:JAVA_HOME) { $env:JAVA_HOME = "$repo\tmp\campaign_android_1206\java\jdk-17.0.21.1+2" }
if (!$env:ANDROID_HOME) { $env:ANDROID_HOME = "$repo\tmp\campaign_android_1206\sdk" }
$bin = "$env:JAVA_HOME\bin"
$tools = "$env:ANDROID_HOME\build-tools\36.1.0"
$out = "$PSScriptRoot\android\app\build\outputs"
$dist = "$PSScriptRoot\dist"
$aab = "$out\bundle\release\app-release.aab"
$apk = "$out\apk\release\app-release-unsigned.apk"
$version = (Select-String "$PSScriptRoot\android\app\build.gradle" -Pattern "versionName '([^']+)'").Matches.Groups[1].Value
if (!$version) { throw 'Missing version' }
$keys = "$repo\.signing\org.ghosthive.scarlet"
$keyfile = "$keys\upload.p12"
$pw = "$keys\upload.dpapi"
$aliasName = 'scarlet-upload'
function Invoke-CheckedCommand([string]$Tool,[string[]]$Options) {
    & $Tool @Options
    if ($LASTEXITCODE) { throw "Signing command failed: $Tool ($LASTEXITCODE)" }
}
try {
    if ($Initialize) {
        if (Test-Path -LiteralPath $keys) { throw 'Refusing to replace existing signing material.' }
        if (!(Test-Path "$bin\keytool.exe")) { throw 'Require JDK 17' }
        New-Item -ItemType Directory -Path $keys | Out-Null
        $random = [Convert]::ToBase64String([Security.Cryptography.RandomNumberGenerator]::GetBytes(36))
        $locked = ConvertTo-SecureString $random -AsPlainText -Force
        ConvertFrom-SecureString $locked | Set-Content -LiteralPath $pw -Encoding ascii
        $random = $null

        $secret = ConvertTo-SecureString (Get-Content -Raw $pw).Trim()
        $env:SCARLET_LOCAL_KEY = [Net.NetworkCredential]::new('', $secret).Password
        Invoke-CheckedCommand "$bin\keytool.exe" @('-genkeypair','-alias',$aliasName,'-keyalg','RSA','-keysize','3072','-sigalg','SHA256withRSA','-validity','15000','-storetype','PKCS12','-keystore',$keyfile,'-storepass:env','SCARLET_LOCAL_KEY','-dname','CN=Scarlet Play Upload, OU=Android, O=Scarlet')
        Invoke-CheckedCommand "$bin\keytool.exe" @('-exportcert','-rfc','-keystore',$keyfile,'-storepass:env','SCARLET_LOCAL_KEY','-alias',$aliasName,'-file',"$keys\upload-public.pem")
        return
    }
    if (!(Test-Path $keyfile) -or !(Test-Path $pw)) { throw 'Upload key missing. Restore the original key for an existing app.' }
    if (!(Test-Path $apk) -or !(Test-Path $aab)) { throw 'Expected unsigned release outputs.' }
    $secret = ConvertTo-SecureString (Get-Content -Raw $pw).Trim()
    $env:SCARLET_LOCAL_KEY = [Net.NetworkCredential]::new('', $secret).Password
    $stage = "$out\signed-$([guid]::NewGuid().ToString('N'))"
    New-Item -ItemType Directory -Force -Path $stage,$dist | Out-Null
    $signedAab="$stage\Scarlet-$version-release.aab"
    $signedApk="$stage\Scarlet-$version-arm64.apk"
    Invoke-CheckedCommand "$bin\jarsigner.exe" @('-keystore',$keyfile,'-storepass:env','SCARLET_LOCAL_KEY','-digestalg','SHA-256','-sigalg','SHA256withRSA','-signedjar',$signedAab,$aab,$aliasName)
    Invoke-CheckedCommand "$tools\apksigner.bat" @('sign','--ks',$keyfile,'--ks-pass','env:SCARLET_LOCAL_KEY','--ks-key-alias',$aliasName,'--out',$signedApk,$apk)
    $result = & "$bin\jarsigner.exe" '-J-Duser.language=en' '-J-Duser.country=US' -verify $signedAab | Out-String
    if ($LASTEXITCODE -or $result -notmatch 'jar verified\.') { throw 'Invalid AAB signature' }
    Invoke-CheckedCommand "$tools\apksigner.bat" @('verify','--verbose','--print-certs',$signedApk)
    Invoke-CheckedCommand "$tools\zipalign.exe" @('-c','-P','16','4',$signedApk)
    Copy-Item -LiteralPath $signedAab,$signedApk -Destination $dist -Force
    Get-FileHash -LiteralPath $signedAab,$signedApk
} finally {
    Remove-Item -LiteralPath Env:SCARLET_LOCAL_KEY -ErrorAction SilentlyContinue
    if ($secret) { $secret.Dispose() }
    if ($locked) { $locked.Dispose() }
}