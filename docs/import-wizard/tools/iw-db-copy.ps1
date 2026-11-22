# Copies the local caboodle_dev database into a new caboodle_iw for the CS-1292 worktree.
# Reads the local connection string in-process only; prints host and database names, never credentials.
# Refuses a non-local host and an existing target database. Never drops anything.
param(
    [string]$AppSettings = 'D:\Fork\Caboodle BE Repository\caboodle.backend-import-wizard\caboodle\src\Hosts\API\appsettings.Development.json',
    [string]$Source = 'caboodle_dev',
    [string]$Target = 'caboodle_iw',
    [string]$WorkDir = $env:TEMP
)
$ErrorActionPreference = 'Stop'
$bin = 'C:\Program Files\PostgreSQL\17\bin'

$json = Get-Content -Raw $AppSettings
$match = [regex]::Match($json, '"DatabaseSettings"\s*:\s*\{[^}]*?"ConnectionString"\s*:\s*"([^"]+)"', 'Singleline')
if (-not $match.Success) { throw 'DatabaseSettings:ConnectionString not found.' }
$parts = @{}
foreach ($pair in $match.Groups[1].Value.Split(';')) {
    $keyValue = $pair.Split('=', 2)
    if ($keyValue.Count -eq 2) { $parts[$keyValue[0].Trim().ToLower()] = $keyValue[1].Trim() }
}
if ($parts['server'] -notin @('localhost', '127.0.0.1')) { throw 'Refusing: the configured host is not local.' }
if ($parts['database'] -ne $Source) { throw "Refusing: appsettings points at '$($parts['database'])', expected '$Source'." }
$env:PGHOST = $parts['server']; $env:PGPORT = $parts['port']; $env:PGUSER = $parts['user id']; $env:PGPASSWORD = $parts['password']
Write-Host "Host $($env:PGHOST):$($env:PGPORT) | source $Source | target $Target"

function Invoke-Scalar([string]$database, [string]$sql) {
    $result = & "$bin\psql.exe" -d $database -tAc $sql
    if ($LASTEXITCODE -ne 0) { throw "psql failed: $sql" }
    return ($result | Out-String).Trim()
}

if ((Invoke-Scalar 'postgres' "select count(*) from pg_database where datname = '$Target'") -ne '0') {
    throw "Database $Target already exists; leaving it untouched."
}
$sourceInfo = Invoke-Scalar 'postgres' "select pg_encoding_to_char(encoding) || '|' || datcollate || '|' || datctype from pg_database where datname = '$Source'"
$encoding, $collate, $ctype = $sourceInfo.Split('|')
Write-Host "Source size $(Invoke-Scalar 'postgres' "select pg_size_pretty(pg_database_size('$Source'))") | encoding $encoding | collate $collate"

$dump = Join-Path $WorkDir "$Source-for-$Target.dump"
$restoreLog = Join-Path $WorkDir "$Target-restore.log"
$watch = [Diagnostics.Stopwatch]::StartNew()
& "$bin\pg_dump.exe" -Fc -d $Source -f $dump
if ($LASTEXITCODE -ne 0) { throw "pg_dump failed ($LASTEXITCODE)." }
Write-Host ('Dump done in {0:n0} s, {1:n0} MB' -f $watch.Elapsed.TotalSeconds, ((Get-Item $dump).Length / 1MB))

Invoke-Scalar 'postgres' "create database `"$Target`" with template template0 encoding '$encoding' lc_collate '$collate' lc_ctype '$ctype'" | Out-Null
$watch.Restart()
& "$bin\pg_restore.exe" -d $Target -j 4 $dump 2> $restoreLog
$restoreExit = $LASTEXITCODE
$errorLines = @(Get-Content $restoreLog | Where-Object { $_ -match 'error' })
Write-Host ('Restore done in {0:n0} s, exit {1}, {2} error lines (log: {3})' -f $watch.Elapsed.TotalSeconds, $restoreExit, $errorLines.Count, $restoreLog)
$errorLines | Select-Object -First 15 | ForEach-Object { Write-Host "  $_" }

$check = "select (select count(*) from information_schema.tables where table_schema not in ('pg_catalog','information_schema')) || ' tables, ' || (select count(*) from `"__EFMigrationsHistory`") || ' migrations, ' || (select count(*) from `"DataHub`".`"ImportJobs`") || ' import jobs'"
Write-Host "Source: $(Invoke-Scalar $Source $check)"
Write-Host "Target: $(Invoke-Scalar $Target $check)"
Write-Host "Last migration in target: $(Invoke-Scalar $Target 'select max("MigrationId") from "__EFMigrationsHistory"')"

if ($restoreExit -eq 0 -or $errorLines.Count -eq 0) {
    Remove-Item $dump
    Write-Host 'Dump file removed.'
} else {
    Write-Host "Dump kept for inspection: $dump"
}
