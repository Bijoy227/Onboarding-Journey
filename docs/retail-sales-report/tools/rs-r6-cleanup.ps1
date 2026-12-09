# Retail Sales Report R6 cleanup (WRITES, local caboodle_iw only): puts back the five settings values rs-r6-setup.ps1 recorded and
# removes the module assignments it added. Leaves the run's data (the portal, the recipe, the imports and rows, the export): the owner
# deletes those in the app (Saved data, Brand Data Cleanup) if wanted. The seeded catalog stays, as on any database the seed reached.
$ErrorActionPreference = 'Stop'
$Worktree = 'D:\Fork\Caboodle BE Repository\caboodle.backend-distributor-sources'
$bin = 'C:\Program Files\PostgreSQL\17\bin'
$json = Get-Content -Raw (Join-Path $Worktree 'caboodle\src\Hosts\API\appsettings.Development.json')
$match = [regex]::Match($json, '"DatabaseSettings"\s*:\s*\{[^}]*?"ConnectionString"\s*:\s*"([^"]+)"', 'Singleline')
$parts = @{}
foreach ($pair in $match.Groups[1].Value.Split(';')) { $keyValue = $pair.Split('=', 2); if ($keyValue.Count -eq 2) { $parts[$keyValue[0].Trim().ToLower()] = $keyValue[1].Trim() } }
if ($parts['server'] -notin @('localhost', '127.0.0.1')) { throw 'Refusing: the configured host is not local.' }
$env:PGHOST = $parts['server']; $env:PGPORT = $parts['port']; $env:PGUSER = $parts['user id']; $env:PGPASSWORD = $parts['password']
$env:PGOPTIONS = $null
$state = Join-Path $PSScriptRoot 'rs-r6-state.txt'
if (-not (Test-Path $state)) { throw 'no state file: nothing to clean up' }
$ids = @{}
foreach ($line in Get-Content $state) { $key, $value = $line -split ' ', 2; $ids[$key] = $value }
if ($ids.settings -notmatch '^[0-9a-f-]{36}$') { throw 'no settings id in the state file' }
foreach ($flag in 'enabled', 'ai', 'brands') { if ($ids[$flag] -notin @('t', 'f')) { throw "no old $flag value in the state file" } }
foreach ($list in 'targets', 'brandTargets') { if ($ids[$list] -notmatch '^\{[A-Za-z0-9.,]*\}$') { throw "no old $list in the state file" } }
$assignments = @($ids.assignments -split ' ' | Where-Object { $_ -match '^[0-9a-f-]{36}$' })
$remove = if ($assignments.Count) { "DELETE FROM ""Configuration"".""ModuleAssignments"" WHERE ""ID"" IN ($(($assignments | ForEach-Object { "'$_'" }) -join ', '));" } else { '' }
$sql = @"
BEGIN;
UPDATE "DataHub"."ImportWizardPlatformSettings"
   SET "Enabled" = '$($ids.enabled)'::boolean, "AiEnabled" = '$($ids.ai)'::boolean, "BrandsCanImport" = '$($ids.brands)'::boolean,
       "EnabledTargets" = '$($ids.targets)', "BrandTargets" = '$($ids.brandTargets)', "LastModifiedOn" = now()
 WHERE "ID" = '$($ids.settings)';
$remove
COMMIT;
"@
& "$bin\psql.exe" -d caboodle_iw -v ON_ERROR_STOP=1 -qc $sql
if ($LASTEXITCODE -ne 0) { throw 'cleanup failed; nothing changed' }
Rename-Item $state "rs-r6-state.done-$((Get-Date).ToString('yyyyMMddHHmm')).txt"
"cleaned up: settings put back, module assignments removed: $($assignments.Count)"
