# Read-only (Retail Sales Report R6): the wizard switches, the test brand and its modules, the retailer portals, the brand's retail
# rows and uploads, and the saved recipes for Retail Sales Records, on local caboodle_iw. Prints no credentials.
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
\echo '--- database'
select current_database();
\echo '--- wizard settings'
select "ID", "Enabled", "AiEnabled", "BrandsCanImport", "EnabledTargets", "BrandTargets" from "DataHub"."ImportWizardPlatformSettings" where not "Deleted";
\echo '--- module catalog rows that matter'
select "ID", "Slug", "Audience", "IsActive" from "Configuration"."Modules" where "Slug" in ('import-wizard', 'retail-sales-report', 'distributor-sales-report', 'data-upload-reporting') and not "Deleted" order by 2, 3;
\echo '--- ModuleAssignments columns'
select string_agg(column_name, ', ' order by ordinal_position) from information_schema.columns where table_schema = 'Configuration' and table_name = 'ModuleAssignments';
\echo '--- brands named like the pattern'
select o."ID", o."Name", o."Type", o."Status" from "Organization"."Organizations" o where o."Name" ilike '$BrandName' and not o."Deleted";
\echo '--- tables holding retailers and saved recipes'
select table_schema, table_name from information_schema.tables where table_name in ('Retailers') or (table_schema = 'DataHub' and table_name ilike '%recipe%') order by 1, 2;
\echo '--- CRM retailers named Whole Foods'
select "ID", "CorporateName" from "CRM"."Retailers" where "CorporateName" ilike '%whole foods%' and not "Deleted";
\echo '--- data sources'
select "ID", "Name", "Kind", "QuantityUnit", "Currency", "RetailerID", "IsActive" from "DataUpload"."DataSources" where not "Deleted" order by "Kind", "Name";
\echo '--- the brand modules of brands named like the pattern'
select o."Name", m."Slug", m."Audience", a."IsEnabled", a."BrandId", a."OrganizationID", a."ID" from "Configuration"."ModuleAssignments" a join "Configuration"."Modules" m on m."ID" = a."ModuleId" join "Organization"."Organizations" o on o."ID" = coalesce(a."BrandId", a."OrganizationID") where o."Name" ilike '$BrandName' and not a."Deleted" and m."Slug" in ('import-wizard', 'retail-sales-report', 'distributor-sales-report', 'data-upload-reporting') order by 2;
\echo '--- retail rows per brand and portal'
select "BrandID", "DataSourceID", "Level", count(*) as rows, round(sum("Dollars")::numeric, 2) as dollars, round(sum("Quantity")::numeric, 2) as quantity from "DataUpload"."RetailSalesRecords" group by 1, 2, 3;
\echo '--- retail uploads'
select "ID", "BrandID", "FileName", "RowsSaved", "RowsReplaced", "PeriodCount", "FirstPeriodStart", "LastPeriodEnd", "Deleted", "CreatedOn" from "DataUpload"."RetailSalesUploads" order by "CreatedOn";
"@
$file = Join-Path $PSScriptRoot 'rs-r6-check.sql'
Set-Content -Path $file -Value $sql
& "$bin\psql.exe" -d caboodle_iw -f $file
