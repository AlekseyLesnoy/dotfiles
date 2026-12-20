# Install Hex for the current Windows user using the official self-updating installer.
#Requires -Version 7.0

$ErrorActionPreference = 'Stop'

$hexRoot = Join-Path $env:APPDATA 'hex'
$versionFile = Join-Path $hexRoot 'current-version'
if (Test-Path -LiteralPath $versionFile -PathType Leaf) {
    $version = ([string](Get-Content -LiteralPath $versionFile -Raw)).Trim()
    $executable = Join-Path $hexRoot "versions\$version\hex.exe"
    $launcher = Join-Path $hexRoot 'bin\hex.com'
    if ($version -and (Test-Path -LiteralPath $executable -PathType Leaf) -and (Test-Path -LiteralPath $launcher -PathType Leaf)) {
        Write-Host '[hex] SKIP: Hex already installed'
        exit 0
    }
}

$installer = Join-Path $env:TEMP "hex-install-$([guid]::NewGuid()).ps1"
try {
    Write-Host '[hex] Installing Hex...'
    Invoke-WebRequest -Uri 'https://anoma.ly/hex/install-windows.ps1' -OutFile $installer -TimeoutSec 60
    # The upstream installer needs an architecture environment variable, which may be absent in automation.
    if (-not $env:PROCESSOR_ARCHITECTURE -and -not $env:PROCESSOR_ARCHITEW6432) {
        $env:PROCESSOR_ARCHITECTURE = switch ([System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture) {
            'X64' { 'AMD64' }
            'Arm64' { 'ARM64' }
            default { throw 'Hex requires x64 or ARM64 Windows.' }
        }
    }
    & pwsh -NoProfile -NonInteractive -ExecutionPolicy Bypass -File $installer
    if ($LASTEXITCODE -ne 0) {
        throw "Hex installer exited with code $LASTEXITCODE"
    }
} finally {
    Remove-Item -LiteralPath $installer -Force -ErrorAction SilentlyContinue
}
