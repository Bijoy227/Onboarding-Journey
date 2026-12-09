param([string]$Brand = 'c45d8e72-451d-4008-bcd6-f536e7a53ed9', [double]$Minutes = 30)
# Read-only R6 watcher: every 4 s reads what the run leaves on local caboodle_iw and prints each line that is new or changed: the
# catalog seed, retailer portals, saved recipes, Retail Sales Records sessions, uploads, the brand's rows and totals, card exports.
$ErrorActionPreference = 'Stop'
$Worktree = 'D:\Fork\Caboodle BE Repository\caboodle.backend-distributor-sources'
$bin = 'C:\Program Files\PostgreSQL\17\bin'
$json = Get-Content -Raw (Join-Path $Worktree 'caboodle\src\Hosts\API\appsettings.Development.json')
$match = [regex]::Match($json, '"DatabaseSettings"\s*:\s*\{[^}]*?"ConnectionString"\s*:\s*"([^"]+)"', 'Singleline')
$parts = @{}
foreach ($pair in $match.Groups[1].Value.Split(';')) { $keyValue = $pair.Split('=', 2); if ($keyValue.Count -eq 2) { $parts[$keyValue[0].Trim().ToLower()] = $keyValue[1].Trim() } }
if ($parts['server'] -notin @('localhost', '127.0.0.1')) { throw 'Refusing: the configured host is not local.' }
if ($Brand -notmatch '^[0-9a-f-]{36}$') { throw 'Brand must be a uuid.' }
$env:PGHOST = $parts['server']; $env:PGPORT = $parts['port']; $env:PGUSER = $parts['user id']; $env:PGPASSWORD = $parts['password']
$env:PGOPTIONS = '-c default_transaction_read_only=on'
$sql = @"
select 'module ' || "Slug" || ' audience ' || "Audience" from "Configuration"."Modules" where "Slug" = 'retail-sales-report' and not "Deleted"
union all select 'assignment ' || m."Slug" || ' enabled ' || a."IsEnabled" from "Configuration"."ModuleAssignments" a join "Configuration"."Modules" m on m."ID" = a."ModuleId" where a."BrandId" = '$Brand' and not a."Deleted" and m."Slug" in ('import-wizard', 'retail-sales-report')
union all select 'settings wizard ' || "Enabled" || ' claude ' || "AiEnabled" || ' brands ' || "BrandsCanImport" || ' on ' || "EnabledTargets"::text || ' open ' || "BrandTargets"::text from "DataHub"."ImportWizardPlatformSettings" where not "Deleted"
union all select 'portal ' || "Name" || ' kind ' || "Kind" || ' unit ' || "QuantityUnit" || ' ' || coalesce("Currency", '-') || ' retailer ' || coalesce("RetailerID"::text, 'none') || ' active ' || "IsActive" || ' deleted ' || "Deleted" from "DataUpload"."DataSources" where "Kind" = 10
union all select 'recipe ' || "Name" || ' level ' || "Level" || ' org ' || coalesce("OrganizationID"::text, 'all') || ' uses ' || "UseCount" || ' deleted ' || "Deleted" from "DataHub"."MappingProfiles" where "TargetKey" = 'DataUpload.RetailSales'
union all select 'session ' || left("ID"::text, 8) || ' ' || coalesce("SourceFileName", '-') || ' status ' || "Status" || ' rows ' || "SourceRows" || ' written ' || "WrittenRows" from "DataHub"."ImportWizardSessions" where "TargetKey" = 'DataUpload.RetailSales'
union all select 'upload ' || left("ID"::text, 8) || ' saved ' || "RowsSaved" || ' replaced ' || "RowsReplaced" || ' periods ' || "PeriodCount" || ' ' || "FirstPeriodStart"::date || '..' || "LastPeriodEnd"::date || ' deleted ' || "Deleted" from "DataUpload"."RetailSalesUploads" where "BrandID" = '$Brand'
union all select 'rows ' || count(*) || ' dollars ' || coalesce(round(sum("Dollars")::numeric, 2), 0) || ' quantity ' || coalesce(round(sum("Quantity")::numeric, 2), 0) || ' last year ' || coalesce(round(sum("PriorYearDollars")::numeric, 2), 0) || ' weeks ' || count(distinct "PeriodEnd") || ' upcs ' || count(distinct "Upc") from "DataUpload"."RetailSalesRecords" where "BrandID" = '$Brand'
union all select 'export ' || left("ID"::text, 8) || ' status ' || "Status" || ' rows ' || "RowsExported" || ' ' || coalesce("FileName", '-') || coalesce(' error ' || "ErrorMessage", '') from "DataHub"."ExportJobs" where "ModuleType" = 200;
"@
$file = Join-Path $PSScriptRoot 'rs-r6-watch.sql'
Set-Content -Path $file -Value $sql
$seen = @{}
$until = (Get-Date).AddMinutes($Minutes)
$first = $true
while ((Get-Date) -lt $until) {
    $lines = & "$bin\psql.exe" -d caboodle_iw -At -f $file 2>&1
    if ($LASTEXITCODE -ne 0) { "watch query failed: $($lines | Select-Object -First 2)"; exit 1 }
    $now = @{}
    foreach ($line in $lines) { $now["$line"] = $true; if (-not $seen.ContainsKey("$line")) { "$(if ($first) { 'now: ' } else { 'new: ' })$line" } }
    foreach ($line in $seen.Keys) { if (-not $now.ContainsKey($line)) { "gone: $line" } }
    $seen = $now; $first = $false
    Start-Sleep -Seconds 4
}
"watch ended after $Minutes minutes"
