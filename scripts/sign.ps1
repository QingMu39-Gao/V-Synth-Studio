param([Parameter(Mandatory = $true)][string]$Path)

# 未配置证书时跳过：发布未签名安装器仍需先通过发布前验证。
if (-not $env:VSS_SIGN_CERT_PATH -or -not $env:VSS_SIGN_CERT_PASSWORD) {
    Write-Output "signing skipped: VSS_SIGN_CERT_PATH / VSS_SIGN_CERT_PASSWORD not set"
    return
}
if (-not (Test-Path $Path)) { throw "signing target not found: $Path" }

$signtool = (Get-Command signtool.exe -ErrorAction SilentlyContinue).Source
if (-not $signtool) {
    $kits = "${env:ProgramFiles(x86)}\Windows Kits\10\bin"
    $found = Get-ChildItem $kits -Recurse -Filter signtool.exe -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -match '\\x64\\' } |
        Select-Object -Last 1
    if ($found) { $signtool = $found.FullName }
}
if (-not $signtool) { throw 'signtool.exe not found (install the Windows SDK)' }

& $signtool sign /fd sha256 /td sha256 /tr http://timestamp.digicert.com `
    /f $env:VSS_SIGN_CERT_PATH /p $env:VSS_SIGN_CERT_PASSWORD $Path
if ($LASTEXITCODE -ne 0) { throw "signing failed: $Path" }
Write-Output "signed: $Path"
