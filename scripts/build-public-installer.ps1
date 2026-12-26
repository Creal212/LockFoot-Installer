<#
.SYNOPSIS
Builds a verifiable offline Windows installer archive and optional ML-DSA signed .pqc-update bundle
for LockFoot (Sovereign PQC) from a local PQC-Tool checkout.
#>
param(
    [string]$SourceRepoPath = "..\sovereign-pqc",
    [string]$Version = "0.2.0",
    [uint64]$ReleaseSeq = 1,
    [string]$ReleaseNotes = "Sovereign PQC v0.2 hardened local appliance release",
    [switch]$UseDebugBinary,
    [string]$SigningVault = "",
    [string]$SigningPassphrase = ""
)

$ErrorActionPreference = "Stop"

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$SourceDir = (Resolve-Path (Join-Path $RepoRoot $SourceRepoPath)).Path
$DistDir = Join-Path $RepoRoot "dist"
$StageDir = Join-Path $DistDir ("LockFoot-Sovereign-PQC-v" + $Version + "-win-x64")

Write-Host "Building LockFoot public offline installer v$Version from $SourceDir"

Push-Location $SourceDir
try {
    if ($UseDebugBinary) {
        cargo build --bin spqc
        if ($LASTEXITCODE -ne 0) { throw "cargo build --bin spqc failed" }
        $SpqcExe = Join-Path $SourceDir "target\debug\spqc.exe"
    } else {
        cargo build --release --bin spqc
        if ($LASTEXITCODE -ne 0) { throw "cargo build --release --bin spqc failed" }
        $SpqcExe = Join-Path $SourceDir "target\release\spqc.exe"
    }
} finally {
    Pop-Location
}

if (-not (Test-Path $SpqcExe)) {
    throw "Expected compiled binary not found at $SpqcExe"
}

Write-Host "Running mandatory pre release cryptographic self test gate..."
& $SpqcExe selftest
if ($LASTEXITCODE -ne 0) {
    throw "Pre release selftest failed; aborting installer packaging"
}

if (Test-Path $StageDir) { Remove-Item $StageDir -Recurse -Force }
New-Item -ItemType Directory -Path $StageDir -Force | Out-Null

Copy-Item $SpqcExe (Join-Path $StageDir "spqc.exe") -Force
Copy-Item (Join-Path $RepoRoot "installer\install-lockfoot.cmd") (Join-Path $StageDir "install-lockfoot.cmd") -Force
Copy-Item (Join-Path $RepoRoot "installer\uninstall-lockfoot.cmd") (Join-Path $StageDir "uninstall-lockfoot.cmd") -Force

$EnvSpec = Join-Path $SourceDir "docs\ENVELOPE_SPEC.md"
$CompMap = Join-Path $SourceDir "docs\COMPLIANCE_MAPPING.md"
if (Test-Path $EnvSpec) { Copy-Item $EnvSpec (Join-Path $StageDir "ENVELOPE_SPEC.md") -Force }
if (Test-Path $CompMap) { Copy-Item $CompMap (Join-Path $StageDir "COMPLIANCE_MAPPING.md") -Force }

$SumsPath = Join-Path $StageDir "SHA384SUMS.txt"
$SumLines = @()
Get-ChildItem -Path $StageDir -File | Sort-Object Name | ForEach-Object {
    $hash = (Get-FileHash -Path $_.FullName -Algorithm SHA384).Hash.ToLowerInvariant()
    $SumLines += ($hash + "  " + $_.Name)
}
Set-Content -Path $SumsPath -Value $SumLines -Encoding ASCII

$ZipPath = Join-Path $DistDir ("LockFoot-Sovereign-PQC-v" + $Version + "-win-x64.zip")
if (Test-Path $ZipPath) { Remove-Item $ZipPath -Force }
Compress-Archive -Path (Join-Path $StageDir "*") -DestinationPath $ZipPath -CompressionLevel Optimal

$ZipHash = (Get-FileHash -Path $ZipPath -Algorithm SHA384).Hash.ToLowerInvariant()
Set-Content -Path ($ZipPath + ".sha384") -Value ($ZipHash + "  " + (Split-Path $ZipPath -Leaf)) -Encoding ASCII
Write-Host "Packaged offline installer archive: $ZipPath"
Write-Host "Archive SHA-384: $ZipHash"

if (-not [string]::IsNullOrWhiteSpace($SigningVault)) {
    if ([string]::IsNullOrWhiteSpace($SigningPassphrase)) {
        throw "Provide -SigningPassphrase when -SigningVault is specified"
    }
    $UpdateOut = Join-Path $DistDir ("LockFoot-Sovereign-PQC-v" + $Version + ".pqc-update")
    $CardOut = Join-Path $DistDir "lockfoot_release_authority.pqc-id"
    $SigningPassphrase | & $SpqcExe update pack `
        --vault $SigningVault `
        --release-version $Version `
        --release-seq $ReleaseSeq `
        --target-arch "x86_64-pc-windows-msvc" `
        --notes $ReleaseNotes `
        --payload $ZipPath `
        --output $UpdateOut `
        --passphrase-stdin
    if ($LASTEXITCODE -ne 0) { throw "Failed to sign offline .pqc-update bundle" }
    & $SpqcExe id export --vault $SigningVault --out $CardOut
    if ($LASTEXITCODE -ne 0) { throw "Failed to export release authority .pqc-id card" }
    & $SpqcExe update verify --bundle $UpdateOut --authority-card $CardOut --min-seq $ReleaseSeq
    if ($LASTEXITCODE -ne 0) { throw "Signed update self verification failed" }
    Write-Host "Signed ML-DSA offline update bundle: $UpdateOut"
    Write-Host "Public Release Authority Card      : $CardOut"
}
