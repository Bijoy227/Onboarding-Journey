# The paid checks of the Import Wizard's AI steps, on Haiku 5.5 and Sonnet 5.5 with synthetic data only:
# - -Check Recipes (P6b-10): six synthetic Contacts files and one ask-again per model; stops at $0.75 unless -CapUsd says otherwise.
# - -Check Deals (P6c): 30 synthetic held deals; stops at $0.25 unless -CapUsd says otherwise.
# - -Check Messy (P7): six synthetic messy Contacts workbooks, each recipe run over its file; stops at $0.75 unless -CapUsd says otherwise.
# Every run is billed to the API key Ask Caboodle shares, so it needs -Confirm, given only after the owner said
# "run the paid check" with the cost stated.
# The key is read in-process from the worktree's local appsettings (IntelligenceSettings:ClaudeApiKey) and never printed.
# No database and no sample files are used; only counts are written out, and any line holding a quote or a key is withheld.
param(
    [switch]$Confirm,
    [ValidateSet('Recipes', 'Deals', 'Messy')][string]$Check = 'Recipes',
    [string]$Worktree = 'D:\Fork\Caboodle BE Repository\caboodle.backend-import-wizard',
    [decimal]$CapUsd = 0
)
$ErrorActionPreference = 'Stop'
if (-not $Confirm) { throw 'Refusing: this check is billed. Run it with -Confirm once the owner said "run the paid check".' }
if ($CapUsd -le 0) { $CapUsd = if ($Check -eq 'Deals') { 0.25 } else { 0.75 } }
$filter = switch ($Check) {
    'Deals' { 'FullyQualifiedName~ImportAiDealLiveCheckTests' }
    'Messy' { 'FullyQualifiedName~ImportAiMessyLiveCheckTests' }
    default { 'FullyQualifiedName~ImportWizard.ImportAiLiveCheckTests' }
}

$json = Get-Content -Raw (Join-Path $Worktree 'caboodle\src\Hosts\API\appsettings.Development.json')
$match = [regex]::Match($json, '"IntelligenceSettings"\s*:\s*\{.*?"ClaudeApiKey"\s*:\s*"([^"]+)"', 'Singleline')
if (-not $match.Success) { throw 'IntelligenceSettings:ClaudeApiKey not found.' }
$env:IMPORT_WIZARD_LIVE_AI_KEY = $match.Groups[1].Value
$env:IMPORT_WIZARD_LIVE_AI_CAP = $CapUsd.ToString([Globalization.CultureInfo]::InvariantCulture)

Write-Host "Paid check of the AI $($Check.ToLowerInvariant()) step, stopping at `$$CapUsd"
Push-Location $Worktree
try {
    dotnet test 'caboodle/tests/API.Test/API.Test.csproj' -nologo --filter $filter --logger 'console;verbosity=detailed' 2>&1 |
        Where-Object { $_ -match 'Passed |Failed |Passed!|Failed!|Error Message|Exception|\.cs:line|^\s*live:' -and $_ -notmatch "warning|'|sk-ant" }
}
finally {
    Pop-Location
    Remove-Item Env:\IMPORT_WIZARD_LIVE_AI_KEY -ErrorAction SilentlyContinue
    Remove-Item Env:\IMPORT_WIZARD_LIVE_AI_CAP -ErrorAction SilentlyContinue
    Get-ChildItem -Path (Join-Path $Worktree 'caboodle\tests') -Directory -Filter TestResults -Recurse -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force
}
