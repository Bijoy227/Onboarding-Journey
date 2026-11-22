# Runs the opt-in Import Wizard database tests against caboodle_iw only.
# Builds IMPORT_WIZARD_CONNECTION_STRING in-process from the local appsettings (credentials never printed).
param(
    [string]$Worktree = 'D:\Fork\Caboodle BE Repository\caboodle.backend-import-wizard',
    [string]$Target = 'caboodle_iw',
    [string]$Filter = 'FullyQualifiedName~DataHub.Application.Test.ImportWizard.ImportWizardDatabaseTests'
)
$ErrorActionPreference = 'Stop'

$json = Get-Content -Raw (Join-Path $Worktree 'caboodle\src\Hosts\API\appsettings.Development.json')
$match = [regex]::Match($json, '"DatabaseSettings"\s*:\s*\{[^}]*?"ConnectionString"\s*:\s*"([^"]+)"', 'Singleline')
if (-not $match.Success) { throw 'DatabaseSettings:ConnectionString not found.' }
$source = $match.Groups[1].Value
if ($source -notmatch 'Server=(localhost|127\.0\.0\.1)') { throw 'Refusing: the configured host is not local.' }
$env:IMPORT_WIZARD_CONNECTION_STRING = [regex]::Replace($source, 'Database=[^;]+', "Database=$Target")

Write-Host "Database tests against $Target, filter: $Filter"
Push-Location $Worktree
try {
    dotnet test caboodle/tests/DataHub.Application.Test/DataHub.Application.Test.csproj -nologo --filter $Filter --logger 'console;verbosity=normal' 2>&1 |
        Where-Object { $_ -match 'Passed |Failed |Passed!|Failed!|Error Message|Exception|\.cs:line' -and $_ -notmatch 'warning' }
}
finally {
    Pop-Location
    Get-ChildItem -Path (Join-Path $Worktree 'caboodle\tests') -Directory -Filter TestResults -Recurse -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force
}
