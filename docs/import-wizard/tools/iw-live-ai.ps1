# The paid check of the Import Wizard's AI recipe step (P6b-10): six synthetic Contacts files on Haiku 5.5 and Sonnet 5.5, with
# one ask-again per model, stopping once the spend reaches -CapUsd (default $0.75). Every run is billed to the API key Ask Caboodle
# shares, so it needs -Confirm, given only after the owner said "run the paid check" with the cost stated.
# The key is read in-process from the worktree's local appsettings (IntelligenceSettings:ClaudeApiKey) and never printed.
# No database and no sample files are used; only counts are written out, and any line holding a quote or a key is withheld.
param(
    [switch]$Confirm,
    [string]$Worktree = 'D:\Fork\Caboodle BE Repository\caboodle.backend-import-wizard',
    [decimal]$CapUsd = 0.75
)
$ErrorActionPreference = 'Stop'
if (-not $Confirm) { throw 'Refusing: this check is billed. Run it with -Confirm once the owner said "run the paid check".' }

$json = Get-Content -Raw (Join-Path $Worktree 'caboodle\src\Hosts\API\appsettings.Development.json')
$match = [regex]::Match($json, '"IntelligenceSettings"\s*:\s*\{.*?"ClaudeApiKey"\s*:\s*"([^"]+)"', 'Singleline')
if (-not $match.Success) { throw 'IntelligenceSettings:ClaudeApiKey not found.' }
$env:IMPORT_WIZARD_LIVE_AI_KEY = $match.Groups[1].Value
$env:IMPORT_WIZARD_LIVE_AI_CAP = $CapUsd.ToString([Globalization.CultureInfo]::InvariantCulture)

Write-Host "Paid check of the AI recipe step, stopping at `$$CapUsd"
Push-Location $Worktree
try {
    dotnet test 'caboodle/tests/API.Test/API.Test.csproj' -nologo --filter 'FullyQualifiedName~ImportAiLiveCheckTests' --logger 'console;verbosity=detailed' 2>&1 |
        Where-Object { $_ -match 'Passed |Failed |Passed!|Failed!|Error Message|Exception|\.cs:line|^\s*live:' -and $_ -notmatch "warning|'|sk-ant" }
}
finally {
    Pop-Location
    Remove-Item Env:\IMPORT_WIZARD_LIVE_AI_KEY -ErrorAction SilentlyContinue
    Remove-Item Env:\IMPORT_WIZARD_LIVE_AI_CAP -ErrorAction SilentlyContinue
    Get-ChildItem -Path (Join-Path $Worktree 'caboodle\tests') -Directory -Filter TestResults -Recurse -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force
}
