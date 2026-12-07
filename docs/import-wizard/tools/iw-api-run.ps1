# Runs the worktree API against caboodle_iw on port 5199 until stopped, for the screens' browser runs (P9).
# Same environment as iw-api-check.ps1: the main, Hangfire and Ask Caboodle read-only connections all point at
# caboodle_iw (built in-process; credentials never printed), and the wizard's cleanup job is switched off because the
# local settings point at a real S3 bucket. Uses the last build (dotnet run --no-build). Log: %TEMP%\iw-api-run.log.
param(
    [string]$Worktree = 'D:\Fork\Caboodle BE Repository\caboodle.backend-import-wizard',
    [string]$Target = 'caboodle_iw',
    [int]$Port = 5199
)
$ErrorActionPreference = 'Stop'
$apiProject = Join-Path $Worktree 'caboodle\src\Hosts\API\API.csproj'
$json = Get-Content -Raw (Join-Path $Worktree 'caboodle\src\Hosts\API\appsettings.Development.json')
$match = [regex]::Match($json, '"DatabaseSettings"\s*:\s*\{[^}]*?"ConnectionString"\s*:\s*"([^"]+)"', 'Singleline')
if (-not $match.Success) { throw 'DatabaseSettings:ConnectionString not found.' }
$source = $match.Groups[1].Value
if ($source -notmatch 'Server=(localhost|127\.0\.0\.1)') { throw 'Refusing: the configured host is not local.' }
if ($Target -notmatch '^caboodle_iw') { throw 'Refusing: the wizard runs against the worktree database (caboodle_iw) only.' }
$targetConnection = [regex]::Replace($source, 'Database=[^;]+', "Database=$Target")

$env:ASPNETCORE_ENVIRONMENT = 'Development'
$env:ASPNETCORE_URLS = "http://localhost:$Port"
$env:DatabaseSettings__ConnectionString = $targetConnection
$env:HangfireSettings__Storage__ConnectionString = $targetConnection
$env:ImportWizardSettings__CleanupEnabled = 'false'
foreach ($name in @('IntelligenceSettings__ReadOnlyConnectionString', 'IntelligenceSettings__AdminReadOnlyConnectionString')) {
    $value = [Environment]::GetEnvironmentVariable($name, 'User')
    if ($value) { [Environment]::SetEnvironmentVariable($name, [regex]::Replace($value, 'Database=[^;]+', "Database=$Target"), 'Process') }
}
# Since Ask Caboodle's F9 the committed ClaudeApiKey is empty; the API then takes the user variable ANTHROPIC_API_KEY (never printed).
if (-not $env:ANTHROPIC_API_KEY) { $env:ANTHROPIC_API_KEY = [Environment]::GetEnvironmentVariable('ANTHROPIC_API_KEY', 'User') }

$log = Join-Path $env:TEMP 'iw-api-run.log'
Write-Host "API on http://localhost:$Port against $Target (log: $log); stop the process to end it."
Push-Location (Split-Path $apiProject)
try {
    dotnet run --no-build --no-launch-profile --project $apiProject *> $log
}
finally {
    Pop-Location
}
