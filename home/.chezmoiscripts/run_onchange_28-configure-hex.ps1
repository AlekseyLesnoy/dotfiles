# Configure the Hex preferences shared across Windows machines through its supported CLI.
#Requires -Version 7.0

$ErrorActionPreference = 'Stop'

$hex = Join-Path $env:APPDATA 'hex\bin\hex.com'
$model = 'parakeet_v3'
$language = 'auto'
$indicatorPosition = 'bottom'

if (-not (Test-Path -LiteralPath $hex -PathType Leaf)) {
    throw 'Hex is missing. Run the Hex installation script first.'
}

# The settings CLI communicates with the running app.
& $hex start --json
if ($LASTEXITCODE -ne 0) { throw 'Could not start Hex.' }

& $hex settings set indicator_position $indicatorPosition --json
if ($LASTEXITCODE -ne 0) { throw 'Could not configure the Hex dictation indicator.' }

$models = & $hex model list --json | ConvertFrom-Json
if ($LASTEXITCODE -ne 0) { throw 'Could not list Hex speech models.' }
$target = $models.models | Where-Object { $_.id -eq $model }
if (-not $target) { throw "Hex does not offer model $model." }

if ($target.installed) {
    & $hex model use $model --language $language --json
} else {
    & $hex model install $model --language $language --json
}
if ($LASTEXITCODE -ne 0) { throw 'Could not select the Hex speech model.' }

# Installing or switching a model can continue asynchronously in Hex.
$deadline = (Get-Date).AddMinutes(15)
do {
    $state = & $hex status --json | ConvertFrom-Json
    if ($LASTEXITCODE -ne 0) { throw 'Could not read the Hex model status.' }
    if ($state.model.error) { throw "Hex model error: $($state.model.error)" }
    if ($state.model.id -eq $model -and $state.model.language -eq $language -and $state.model.installed -and -not $state.model.preparing) {
        Write-Host '[hex] Speech model and indicator configured.'
        exit 0
    }
    Start-Sleep -Seconds 5
} while ((Get-Date) -lt $deadline)

throw 'Timed out waiting for Hex to finish preparing the speech model.'
