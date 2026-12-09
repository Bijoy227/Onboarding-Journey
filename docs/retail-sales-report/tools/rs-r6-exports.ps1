# Read-only (Retail Sales Report R6 follow-up): the card exports (type 200) on local caboodle_iw, newest first. Prints no credentials.
param([string]$BrandName = 'rise%puff%')
$ErrorActionPreference = 'Stop'
$Worktree = 'D:\Fork\Caboodle BE Repository\caboodle.backend-distributor-sources'
$bin = 'C:\Program Files\PostgreSQL\17\bin'
$json = Get-Content -Raw (Join-Path $Worktree 'caboodle\src\Hosts\API\appsettings.Development.json')
$match = [regex]::Match($json, '"DatabaseSettings"\s*:\s*\{[^}]*?"ConnectionString"\s*:\s*"([^"]+)"', 'Singleline')
$parts = @{}
foreach ($pair in $match.Groups[1].Value.Split(';')) { $keyValue = $pair.Split('=', 2); if ($keyValue.Count -eq 2) { $parts[$keyValue[0].Trim().ToLower()] = $keyValue[1].Trim() } }
if ($parts['server'] -notin @('localhost', '127.0.0.1')) { throw 'Refusing: the configured host is not local.' }
if ($BrandName -notmatch "^[A-Za-z0-9 %&'_-]+$") { throw 'odd brand name pattern' }
$env:PGHOST = $parts['server']; $env:PGPORT = $parts['port']; $env:PGUSER = $parts['user id']; $env:PGPASSWORD = $parts['password']
$env:PGOPTIONS = '-c default_transaction_read_only=on'
$sql = @"
select left("ID"::text, 8) as id, "CreatedOn", "Status", "RowsExported", "FileName", "FileSize", left(coalesce("ErrorMessage", ''), 80) as error from "DataHub"."ExportJobs" where "ModuleType" = 200 order by "CreatedOn" desc limit 5;
"@
$file = Join-Path $PSScriptRoot 'rs-r6-exports.sql'
Set-Content -Path $file -Value $sql
& "$bin\psql.exe" -d caboodle_iw -f $file
