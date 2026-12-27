#requires -Version 7.2
[CmdletBinding()]
param(
    [string] $Workspace = [IO.Path]::GetFullPath("$PSScriptRoot\..\..\.."),
    [string] $Project = "$Workspace\output\Scarlet_GooglePlay",
    [string] $Aab = "$Project\dist\Scarlet-1.16.0-release.aab",
    [string] $Apk = "$Project\dist\Scarlet-1.16.0-arm64.apk",
    [string] $Assets = "$Project\android\app\src\main\assets",
    [string] $Package = 'org.ghosthive.scarlet',
    [int] $VersionCode = 11600,
    [string] $VersionName = '1.16.0',
    [string] $Jdk = "$Workspace\tmp\campaign_android_1206\java\jdk-17.0.21.1+2",
    [string] $BuildTools = "$Workspace\tmp\campaign_android_1206\sdk\build-tools\36.1.0",
    [string] $BundletoolArgs = "$Workspace\tmp\iaa114\bt2.args"
)
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
function Assert-Condition([bool] $Ok,[string] $Reason) {
    if (!$Ok) { throw $Reason }
}
function Invoke-CheckTool([string] $Exe, [string[]] $Options) {
    $p = [Diagnostics.Process]::new()
    try {
        $p.StartInfo.FileName = $Exe
        $p.StartInfo.UseShellExecute = $false
        $p.StartInfo.CreateNoWindow = $true
        $p.StartInfo.WorkingDirectory = $PSScriptRoot
        $p.StartInfo.RedirectStandardOutput = $true
        $p.StartInfo.RedirectStandardError = $true
        $p.StartInfo.StandardOutputEncoding = [Text.Encoding]::UTF8
        $p.StartInfo.StandardErrorEncoding = [Text.Encoding]::UTF8
        $p.StartInfo.Environment['TMP']=$PSScriptRoot
        $p.StartInfo.Environment['TEMP']=$PSScriptRoot
        foreach($arg in $Options) { $p.StartInfo.ArgumentList.Add($arg) }
        [void]$p.Start()
        $out=$p.StandardOutput.ReadToEndAsync()
        $err=$p.StandardError.ReadToEndAsync()
        $p.WaitForExit()
        if ($p.ExitCode -ne 0) { throw "$Exe exited $($p.ExitCode) $($err.Result) $($out.Result)" }
        return $out.Result.Trim()
    } finally { $p.Dispose() }
}
function Get-NativeAlignment([IO.Compression.ZipArchiveEntry] $Entry) {
    $s=$Entry.Open()
    try {
        $prefix=[byte[]]::new(65536)
        $pos=0
        while($pos -lt $prefix.Length) {
            $n=$s.Read($prefix,$pos,$prefix.Length-$pos)
            if ($n -eq 0) {break}
            $pos+=$n
        }
    } finally { $s.Dispose() }
    # ELF64 little endian, EM_AARCH64. Check every load segment, not just the first.
    Assert-Condition ($pos -ge 64 -and [BitConverter]::ToUInt32($prefix,0) -eq 0x464C457F -and
        $prefix[4] -eq 2 -and $prefix[5] -eq 1 -and [BitConverter]::ToUInt16($prefix,18) -eq 183) "Invalid AArch64 ELF: $Entry"
    $phoff=[BitConverter]::ToUInt64($prefix,32)
    $size=[BitConverter]::ToUInt16($prefix,54)
    $count=[BitConverter]::ToUInt16($prefix,56)
    Assert-Condition ($size -ge 56 -and $phoff+$size*$count -le $pos) "Invalid ELF program headers: $Entry"
    $alignments = @()
    for($i=0;$i -lt $count;$i++){
        $p=[int]($phoff+$i*$size)
        if ([BitConverter]::ToUInt32($prefix,$p) -ne 1) {continue}
        $offset=[BitConverter]::ToUInt64($prefix,$p+8)
        $addr=[BitConverter]::ToUInt64($prefix,$p+16)
        $align=[BitConverter]::ToUInt64($prefix,$p+48)
        Assert-Condition ($align -ge 16384 -and ($align -band ($align-1)) -eq 0 -and
            ($offset % 16384) -eq ($addr % 16384)) "Invalid 16 KB alignment: $Entry PT_LOAD $i"
        $alignments+=$align
    }
    Assert-Condition ($alignments.Count -gt 0) "Missing ELF PT_LOAD segments: $Entry"
    return $alignments -join ','
}
function Get-EntryDigest([IO.Compression.ZipArchiveEntry] $Entry) {
    $s=$Entry.Open()
    try {return [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($s))}
    finally {$s.Dispose()}
}
function Test-Payload([string] $File, [string] $Root, [Collections.Generic.Dictionary[string,string]] $Hashes){
    $zip=[IO.Compression.ZipFile]::OpenRead($File)
    $native=@{}
    $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $dexCount=0
    try {
        foreach ($entry in $zip.Entries) {
            $name=$entry.FullName
            if ($name.EndsWith('/')) {continue}
            Assert-Condition ($seen.Add($name)) "Repeated ZIP entry: $name"
            if ($name.StartsWith($Root+'assets/',[StringComparison]::Ordinal)) {
                $key=$name.Substring($Root.Length+7)
                if ($key -cmatch '^dexopt/baseline\.profm?$') {continue}
                Assert-Condition ($Hashes.ContainsKey($key)) "Unexpected asset $name"
                Assert-Condition ((Get-EntryDigest $entry) -ceq $Hashes[$key]) "Changed asset: $name"
            }
            if ($name -cmatch '\.so$') {
                Assert-Condition ($name.StartsWith($Root+'lib/arm64-v8a/')) "Unexpected ABI or native library: $name"
                $native[$entry.Name]=@{alignment=(Get-NativeAlignment $entry);hash=(Get-EntryDigest $entry)}
                if (!$Root) {
                    Assert-Condition ($entry.CompressedLength -eq $entry.Length) "Compressed APK native library: $name"
                }
            }
            if ($name -cmatch '^(base/dex/)?classes\d*\.dex$') {
                $dexCount++
                $reader=[IO.StreamReader]::new($entry.Open(),[Text.Encoding]::Latin1)
                try { $dex=$reader.ReadToEnd() } finally { $reader.Dispose() }
                $blocked='Lcom/google/android/(gms/(ads|internal/ads)|ump|billingclient)/|Lcom/android/(billingclient|vending/billing)/|Landroidx/privacysandbox/ads/|/ScarletAds;|ca-app-pub-\d+'
                Assert-Condition ($dex -cnotmatch $blocked) "Advertising or billing reference in $name"
            }
        }
        foreach($key in $Hashes.Keys) {
            Assert-Condition ($seen.Contains($Root+'assets/'+$key)) "Missing asset $key in $File"
        }
        Assert-Condition ($dexCount -gt 0) "Missing Android code: $File"
        Assert-Condition ($native.ContainsKey('libgodot_android.so')) "Missing Godot Android library: $File"
        return $native
    } finally {$zip.Dispose()}
}

$Aab=(Resolve-Path -LiteralPath $Aab).Path
$Apk=(Resolve-Path -LiteralPath $Apk).Path
$Assets=(Resolve-Path -LiteralPath $Assets).Path
$java="$Jdk\bin\java.exe"
$vm=@('-XX:-UsePerfData',"-Djava.io.tmpdir=$PSScriptRoot",'-Duser.language=en','-Duser.country=US','-Dfile.encoding=UTF-8')
$jvm=@($vm | ForEach-Object { '-J'+$_ })
$bt=$vm+@("@$BundletoolArgs")
$report=[Collections.Generic.List[string]]::new()
$report.Add("Scarlet Google Play | $Package | $VersionName ($VersionCode)")
foreach ($file in @($Aab,$Apk)) {
    $report.Add("$([IO.Path]::GetFileName($file)) | $((Get-Item -LiteralPath $file).Length) bytes | SHA-256 $((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash)")
}
$valid=Invoke-CheckTool $java ($bt+@('validate',"--bundle=$Aab"))
Assert-Condition ($valid -match 'Feature module:\s+base') 'Bundletool did not validate the base module'
$raw=Invoke-CheckTool $java ($bt+@('dump','manifest',"--bundle=$Aab"))
$manifest=[xml]$raw
$cfg=Invoke-CheckTool $java ($bt+@('dump','config',"--bundle=$Aab"))
Assert-Condition ($cfg -match '"alignment"\s*:\s*"PAGE_ALIGNMENT_16K"') 'Missing 16 KB page alignment in bundle configuration'
$report.Add('PASS bundletool validate, dump manifest, dump config (PAGE_ALIGNMENT_16K)')
$m=$manifest.DocumentElement
$ns='http://schemas.android.com/apk/res/android'
$app=$m.SelectSingleNode('application')
$sdk=$m.SelectSingleNode('uses-sdk')
Assert-Condition ($m.GetAttribute('package') -ceq $Package -and $m.GetAttribute('versionCode',$ns) -eq "$VersionCode" -and
    $m.GetAttribute('versionName',$ns) -ceq $VersionName) 'Incorrect AAB package or version'
Assert-Condition ($sdk.GetAttribute('minSdkVersion',$ns) -eq '26' -and $sdk.GetAttribute('targetSdkVersion',$ns) -eq '36') 'Incorrect AAB SDK levels'
foreach($flag in 'debuggable','testOnly') {
    Assert-Condition ($app.GetAttribute($flag,$ns) -in @('','false')) "AAB flag $flag is enabled"
}
Assert-Condition ($app.GetAttribute('allowBackup',$ns) -eq 'false') 'App backups are enabled'
Assert-Condition ($raw -notmatch 'ScarletAds|com\.google\.android\.(gms\.ads|ump)|com\.android\.(billingclient|vending\.BILLING)') 'Advertising or billing in manifest'
$badging=Invoke-CheckTool "$BuildTools\aapt.exe" @('dump','badging',$Apk)
Assert-Condition ($badging.Contains("package: name='$Package' versionCode='$VersionCode' versionName='$VersionName'")) 'Incorrect APK package or version'
Assert-Condition ($badging.Contains("sdkVersion:'26'") -and $badging.Contains("targetSdkVersion:'36'") -and
    $badging.Contains("native-code: 'arm64-v8a'") -and $badging.Contains("launchable-activity:")) 'Incorrect APK SDK, ABI or launch activity'
Assert-Condition ($badging -notmatch 'application-debuggable|application-testOnly|application-test-only') 'APK marked debuggable or test-only'
$own="$Package.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION"
$aabPerms=@($m.SelectNodes("*[starts-with(local-name(), 'uses-permission')]") | ForEach-Object {$_.GetAttribute('name',$ns)} | Sort-Object -Unique)
$apkPerms=@([regex]::Matches($badging,"(?m)^uses-permission[^:]*: name='([^']+)'") | ForEach-Object {$_.Groups[1].Value} | Sort-Object -Unique)
Assert-Condition (($aabPerms -join ',') -ceq ($apkPerms -join ',')) 'AAB and APK permissions differ'
foreach ($permission in $aabPerms) {
    Assert-Condition ($permission -ceq $own) "Unexpected Android permission: $permission"
    $sig=@($m.SelectNodes('permission') | Where-Object {$_.GetAttribute('name',$ns) -ceq $own -and
        $_.GetAttribute('protectionLevel',$ns) -in @('signature','2','0x00000002')})
    Assert-Condition ($sig.Count -eq 1) 'Dynamic receiver permission must be signature protected'
}
$report.Add('PASS AAB + APK package/version, minSdk 26, targetSdk 36, arm64-v8a, non-debug, no system permissions')
if ($aabPerms.Count) { $report.Add("App-local signature permission only: $own") }
$jar=Invoke-CheckTool "$Jdk\bin\jarsigner.exe" ($jvm+@('-verify',$Aab))
Assert-Condition ($jar -match 'jar verified\.' -and $jar -notmatch 'unsigned entries|has expired|not yet valid') 'AAB signature invalid, incomplete or expired'
$cert=Invoke-CheckTool "$Jdk\bin\keytool.exe" ($jvm+@('-printcert','-jarfile',$Aab))
$apkCert=Invoke-CheckTool $java ($vm+@('-jar',"$BuildTools\lib\apksigner.jar",'verify','--verbose','--print-certs',$Apk))
Assert-Condition ($cert -notmatch 'Android Debug|Signer #2:' -and $apkCert -notmatch 'Android Debug' -and
    $apkCert -match 'Verified using v2 scheme .+: true' -and $apkCert -match 'Number of signers: 1\b') 'Debug key, multiple signers, or unverified APK v2 signature'
$aabSha=[regex]::Match($cert,'SHA256:\s*([0-9a-fA-F:]+)').Groups[1].Value.Replace(':','').ToUpperInvariant()
$apkSha=[regex]::Match($apkCert,'Signer #1 certificate SHA-256 digest:\s*([0-9a-fA-F]+)').Groups[1].Value.ToUpperInvariant()
Assert-Condition ($aabSha.Length -eq 64 -and $aabSha -ceq $apkSha) 'AAB and APK signer certificate mismatch'
$report.Add("PASS JAR and APK v2 signature verification. Matching local signer SHA-256 $aabSha")
$null=Invoke-CheckTool "$BuildTools\zipalign.exe" @('-c','-P','16','4',$Apk)
$hashes=[Collections.Generic.Dictionary[string,string]]::new([StringComparer]::Ordinal)
foreach($file in (Get-ChildItem -LiteralPath $Assets -Recurse -File -Force)) {
    $key=[IO.Path]::GetRelativePath($Assets,$file.FullName).Replace('\','/')
    $hashes.Add($key,(Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash)
}
foreach ($key in 'project.binary','.godot/uid_cache.bin','moon/overdrive.gdc','fonts/OFL.txt') {
    Assert-Condition ($hashes.ContainsKey($key)) "Missing source asset: $key"
}
$aabNative=Test-Payload $Aab 'base/' $hashes
$apkNative=Test-Payload $Apk '' $hashes
Assert-Condition ($aabNative.Count -eq $apkNative.Count) 'Different library count across artifacts'
$report.Add("PASS $($hashes.Count) exported assets checked byte-for-byte by SHA-256 in AAB and APK. No ad SDK or Play Billing markers found in DEX.")
$report.Add('PASS APK zipalign -c -P 16 4. AArch64 PT_LOAD segment alignment in AAB and APK:')
foreach($name in ($aabNative.Keys | Sort-Object)) {
    Assert-Condition ($apkNative.ContainsKey($name) -and $apkNative[$name].hash -ceq $aabNative[$name].hash) "Native library mismatch: $name"
    $report.Add("  $name [$($aabNative[$name].alignment)]")
}
$report.Add('Static package checks only. No device execution, Play Console acceptance or release is implied.')
$report


