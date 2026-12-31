# Build a separate sparse notification identity; never reuse upstream keys.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$kits = Join-Path ${env:ProgramFiles(x86)} 'Windows Kits\10\bin'
$bin = Get-ChildItem $kits -Directory | Where-Object {
    Test-Path (Join-Path $_.FullName 'x64\makeappx.exe')
} | Sort-Object { [version]$_.Name } -Descending | Select-Object -First 1
if (!$bin) { throw 'Windows SDK not found' }
$source = Join-Path ([IO.Path]::GetTempPath()) "pixelperch-plus-package-$([guid]::NewGuid())"
$msix = Join-Path $root 'package\plus-preview.msix'
$cer = Join-Path $root 'package\plus-preview.cer'
$cert = $null
try {
    Copy-Item -Recurse (Join-Path $root 'package\content') $source
    Copy-Item -Force (Join-Path $root 'package\plus\AppxManifest.xml') (Join-Path $source 'AppxManifest.xml')
    & (Join-Path $bin.FullName 'x64\makeappx.exe') pack /d $source /p $msix /nv /o | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Plus package creation failed' }
    $cert = New-SelfSignedCertificate -Type Custom -Subject 'CN=PixelPerch Plus Preview' -KeyUsage DigitalSignature -KeyExportPolicy NonExportable -FriendlyName 'PixelPerch Plus Preview notifications' `
      -NotAfter (Get-Date).AddYears(3) -CertStoreLocation Cert:\CurrentUser\My -TextExtension @('2.5.29.37={text}1.3.6.1.5.5.7.3.3', '2.5.29.19={text}')
    & (Join-Path $bin.FullName 'x64\signtool.exe') sign /fd SHA256 /sha1 $cert.Thumbprint /s My $msix | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Plus signing failed' }
    Export-Certificate -Cert $cert -FilePath $cer | Out-Null
    if (!(Test-Path $msix) -or !(Test-Path $cer)) { throw 'Missing Plus notification artifacts' }
    $archive = [IO.Compression.ZipFile]::OpenRead($msix)
    try {
        $entry = $archive.GetEntry('AppxManifest.xml')
        $reader = [IO.StreamReader]::new($entry.Open())
        try { $xml = $reader.ReadToEnd() } finally { $reader.Dispose() }
        if ($xml -notmatch 'Name="PixelPerchPlus.Personal"' -or $xml -notmatch 'Publisher="CN=PixelPerch Plus Preview"' -or $xml -notmatch 'userNotificationListener' -or $null -eq $archive.GetEntry('AppxSignature.p7x')) { throw 'Unexpected package identity or absent signature' }
    } finally { $archive.Dispose() }
} finally {
    if ($null -ne $cert) { Remove-Item "Cert:\CurrentUser\My\$($cert.Thumbprint)" -DeleteKey }
    if (Test-Path $source) { Remove-Item -Recurse -Force $source }
}
Write-Host 'Separate Plus package signed. Signing key destroyed; no machine trust changed by build.'
