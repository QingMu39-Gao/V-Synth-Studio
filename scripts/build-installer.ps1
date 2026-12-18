param([switch]$SkipPackage)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
Set-Location $root

if (-not $SkipPackage) {
    & "$root/scripts/package.ps1" -SkipBuild:$false
    if ($LASTEXITCODE -ne 0) { throw 'portable packaging failed' }
}

$cargo = Get-Content "$root/Cargo.toml" -Raw
$version = [regex]::Match($cargo, '(?m)^version\s*=\s*"([^"]+)"').Groups[1].Value
if (-not $version) { throw 'cannot read version from Cargo.toml' }

$iscc = @(
    (Join-Path $root '.tools/innosetup/ISCC.exe'),
    "$env:ProgramFiles\Inno Setup 6\ISCC.exe",
    "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe"
) | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $iscc) {
    $command = Get-Command ISCC.exe -ErrorAction SilentlyContinue
    if ($command) { $iscc = $command.Source }
}
if (-not $iscc) {
    throw 'ISCC.exe not found (install Inno Setup 6 or place it under .tools/innosetup)'
}

$arguments = @("/DAppVersion=$version", "/DOutputDir=dist", "$root/packaging.iss")
if ($env:VSS_SIGN_CERT_PATH -and $env:VSS_SIGN_CERT_PASSWORD) {
    # Inno 用 $f 代表待签文件；卸载器由安装器内嵌，所以必须走 SignedUninstaller。
    $signtool = (Get-Command signtool.exe -ErrorAction SilentlyContinue).Source
    if (-not $signtool) { throw 'signtool.exe not found (install the Windows SDK)' }
    $sign = "$signtool sign /fd sha256 /td sha256 /tr http://timestamp.digicert.com /f `"$env:VSS_SIGN_CERT_PATH`" /p `"$env:VSS_SIGN_CERT_PASSWORD`" `$f"
    $arguments = @("/DSIGN=1", "/Svss=$sign") + $arguments
}

& $iscc @arguments
if ($LASTEXITCODE -ne 0) { throw 'ISCC failed' }

$setup = Join-Path $root "dist/V-Synth-Studio-$version-windows-x64-setup.exe"
& "$root/scripts/sign.ps1" -Path $setup
Write-Output "installer: $setup"
