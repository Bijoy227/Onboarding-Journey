# Runs dotnet ef for the CS-1292 worktree against caboodle_iw only.
# - ASPNETCORE_ENVIRONMENT=Development, so appsettings.Production.json (prod RDS) is never loaded.
# - The main, Hangfire and Ask Caboodle read-only connections all point at caboodle_iw (built in-process; credentials never printed).
# Usage: iw-ef.ps1 add <MigrationName> | iw-ef.ps1 update [<MigrationName>] | iw-ef.ps1 list | iw-ef.ps1 remove
# update with a name moves caboodle_iw to that migration (back or forward), to check a migration's Down.
# -Context ApplicationDbContext works on the Identity migrations (Migrations/ApplicationDb); the app migrates that context first.
param(
    [Parameter(Mandatory = $true)][ValidateSet('add', 'update', 'list', 'remove')][string]$Action,
    [string]$Name,
    [ValidateSet('MainDbContext', 'ApplicationDbContext')][string]$Context = 'MainDbContext',
    [string]$Worktree = 'D:\Fork\Caboodle BE Repository\caboodle.backend-import-wizard',
    [string]$Target = 'caboodle_iw'
)
$ErrorActionPreference = 'Stop'

$appSettings = Join-Path $Worktree 'caboodle\src\Hosts\API\appsettings.Development.json'
$json = Get-Content -Raw $appSettings
$match = [regex]::Match($json, '"DatabaseSettings"\s*:\s*\{[^}]*?"ConnectionString"\s*:\s*"([^"]+)"', 'Singleline')
if (-not $match.Success) { throw 'DatabaseSettings:ConnectionString not found.' }
$source = $match.Groups[1].Value
if ($source -notmatch 'Server=(localhost|127\.0\.0\.1)') { throw 'Refusing: the configured host is not local.' }
$targetConnection = [regex]::Replace($source, 'Database=[^;]+', "Database=$Target")

$env:ASPNETCORE_ENVIRONMENT = 'Development'
$env:DatabaseSettings__ConnectionString = $targetConnection
$env:HangfireSettings__Storage__ConnectionString = $targetConnection
foreach ($variable in @('IntelligenceSettings__ReadOnlyConnectionString', 'IntelligenceSettings__AdminReadOnlyConnectionString')) {
    $value = [Environment]::GetEnvironmentVariable($variable)
    if ($value) { [Environment]::SetEnvironmentVariable($variable, [regex]::Replace($value, 'Database=[^;]+', "Database=$Target"), 'Process') }
}

$common = @('--context', $Context, '--project', 'caboodle/src/Database/Migrator/Migrator.csproj', '--startup-project', 'caboodle/src/Hosts/API/API.csproj')
Write-Host "dotnet ef $Action ($Context) against $Target (Development)"
Push-Location $Worktree
try {
    switch ($Action) {
        'add' {
            if (-not $Name) { throw 'add needs -Name.' }
            dotnet ef migrations add $Name @common
        }
        'update' {
            if ($Name) { dotnet ef database update $Name @common --connection $targetConnection }
            else { dotnet ef database update @common --connection $targetConnection }
        }
        'list' { dotnet ef migrations list @common --connection $targetConnection }
        'remove' { dotnet ef migrations remove @common --connection $targetConnection }
    }
    if ($LASTEXITCODE -ne 0) { throw "dotnet ef $Action failed ($LASTEXITCODE)." }
}
finally {
    Pop-Location
}
