# Read-only: for caboodle_dev and caboodle_iw, prints the migration count, the last migration and which Import Wizard
# tables exist. Reads the local connection string in-process; prints no credentials.
param(
    [string]$Worktree = 'D:\Fork\Caboodle BE Repository\caboodle.backend-import-wizard',
    [string[]]$Databases = @('caboodle_dev', 'caboodle_iw')
)
$ErrorActionPreference = 'Stop'
$bin = 'C:\Program Files\PostgreSQL\17\bin'

$json = Get-Content -Raw (Join-Path $Worktree 'caboodle\src\Hosts\API\appsettings.Development.json')
$match = [regex]::Match($json, '"DatabaseSettings"\s*:\s*\{[^}]*?"ConnectionString"\s*:\s*"([^"]+)"', 'Singleline')
$parts = @{}
foreach ($pair in $match.Groups[1].Value.Split(';')) { $keyValue = $pair.Split('=', 2); if ($keyValue.Count -eq 2) { $parts[$keyValue[0].Trim().ToLower()] = $keyValue[1].Trim() } }
if ($parts['server'] -notin @('localhost', '127.0.0.1')) { throw 'Refusing: the configured host is not local.' }
$env:PGHOST = $parts['server']; $env:PGPORT = $parts['port']; $env:PGUSER = $parts['user id']; $env:PGPASSWORD = $parts['password']
$env:PGOPTIONS = '-c default_transaction_read_only=on'

$sql = @"
select (select count(*) from "__EFMigrationsHistory") || ' migrations | last ' || (select max("MigrationId") from "__EFMigrationsHistory")
    || ' | wizard tables: ' || coalesce((select string_agg(table_name, ', ' order by table_name) from information_schema.tables
        where table_schema = 'DataHub' and table_name in ('ImportWizardSessions','ImportWizardSessionEvents','MappingProfiles',
        'MappingProfileVersions','ImportAiCalls','ImportWizardPlatformSettings','ImportWizardSavedRecords','ImportWizardOrganizationSettings')), 'none')
"@
foreach ($database in $Databases) {
    $result = & "$bin\psql.exe" -d $database -tAc $sql
    Write-Host "${database}: $result"
}
