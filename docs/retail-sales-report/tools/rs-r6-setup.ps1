param([Parameter(Mandatory)][string]$Brand)
# Retail Sales Report R6 browser run setup (WRITES, local caboodle_iw only). Needs the catalog seeded first (admin, Module Configuration,
# Platform Operations, Seed), so the retail-sales-report module exists. Records the settings row's five values, then: the wizard on,
# Claude off ($0), brands can import, Retail Sales Records switched on and open to brands (added to the lists, nothing taken off). Adds
# the brand's Import Wizard and Retail Sales Report modules when the brand hasn't them. Old values and new IDs go to rs-r6-state.txt;
# rs-r6-cleanup.ps1 puts back exactly those. Prints no credentials.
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
$env:PGOPTIONS = $null
$state = Join-Path $PSScriptRoot 'rs-r6-state.txt'
if (Test-Path $state) { throw 'state file exists: run rs-r6-cleanup.ps1 first' }
$db = & "$bin\psql.exe" -d caboodle_iw -At -c 'SELECT current_database()'
if ("$db" -ne 'caboodle_iw') { throw 'not caboodle_iw' }

$row = & "$bin\psql.exe" -d caboodle_iw -v ON_ERROR_STOP=1 -At -F '|' -c 'SELECT "ID", "Enabled", "AiEnabled", "BrandsCanImport", "EnabledTargets"::text, "BrandTargets"::text FROM "DataHub"."ImportWizardPlatformSettings" WHERE NOT "Deleted"'
if ($LASTEXITCODE -ne 0 -or @($row).Count -ne 1) { throw 'expected exactly one settings row' }
$settingsId, $oldEnabled, $oldAi, $oldBrands, $oldTargets, $oldBrandTargets = "$row".Split('|')
$wizardId = [guid]::NewGuid().ToString(); $retailId = [guid]::NewGuid().ToString()
$sql = @"
DO `$`$
DECLARE admin_id uuid; wizard_module uuid; retail_module uuid;
BEGIN
  SELECT "Id"::uuid INTO admin_id FROM "Identity"."Users" WHERE "NormalizedEmail" = 'ADMIN@CABOODLE.COM';
  IF admin_id IS NULL THEN RAISE EXCEPTION 'no admin account'; END IF;
  IF NOT EXISTS (SELECT 1 FROM "Organization"."Organizations" WHERE "ID" = '$Brand' AND "Type" = 5 AND NOT "Deleted") THEN RAISE EXCEPTION 'not a brand'; END IF;
  SELECT "ID" INTO wizard_module FROM "Configuration"."Modules" WHERE "Slug" = 'import-wizard' AND "Audience" = 1 AND "IsActive" AND NOT "Deleted";
  IF wizard_module IS NULL THEN RAISE EXCEPTION 'no brand import-wizard module in the catalog'; END IF;
  SELECT "ID" INTO retail_module FROM "Configuration"."Modules" WHERE "Slug" = 'retail-sales-report' AND "Audience" = 1 AND "IsActive" AND NOT "Deleted";
  IF retail_module IS NULL THEN RAISE EXCEPTION 'no retail-sales-report module yet: seed the catalog in the admin first'; END IF;
  UPDATE "DataHub"."ImportWizardPlatformSettings"
     SET "Enabled" = TRUE, "AiEnabled" = FALSE, "BrandsCanImport" = TRUE,
         "EnabledTargets" = CASE WHEN 'DataUpload.RetailSales' = ANY("EnabledTargets") THEN "EnabledTargets" ELSE array_append("EnabledTargets", 'DataUpload.RetailSales') END,
         "BrandTargets" = CASE WHEN 'DataUpload.RetailSales' = ANY("BrandTargets") THEN "BrandTargets" ELSE array_append("BrandTargets", 'DataUpload.RetailSales') END,
         "LastModifiedBy" = admin_id, "LastModifiedOn" = now()
   WHERE "ID" = '$settingsId';
  IF NOT EXISTS (SELECT 1 FROM "Configuration"."ModuleAssignments" WHERE "ModuleId" = wizard_module AND "BrandId" = '$Brand' AND NOT "Deleted") THEN
    INSERT INTO "Configuration"."ModuleAssignments" ("ID","ModuleId","BrandId","BrokerId","IsEnabled","AssignedByUserId","AssignedOn","CreatedBy","CreatedOn","LastModifiedBy","LastModifiedOn","Deleted")
    VALUES ('$wizardId', wizard_module, '$Brand', NULL, TRUE, admin_id, now(), admin_id, now(), admin_id, now(), FALSE);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM "Configuration"."ModuleAssignments" WHERE "ModuleId" = retail_module AND "BrandId" = '$Brand' AND NOT "Deleted") THEN
    INSERT INTO "Configuration"."ModuleAssignments" ("ID","ModuleId","BrandId","BrokerId","IsEnabled","AssignedByUserId","AssignedOn","CreatedBy","CreatedOn","LastModifiedBy","LastModifiedOn","Deleted")
    VALUES ('$retailId', retail_module, '$Brand', NULL, TRUE, admin_id, now(), admin_id, now(), admin_id, now(), FALSE);
  END IF;
END `$`$;
"@
$out = & "$bin\psql.exe" -d caboodle_iw -v ON_ERROR_STOP=1 -qc $sql 2>&1
if ($LASTEXITCODE -ne 0) { throw "setup failed; nothing written: $($out | Out-String)" }
$added = & "$bin\psql.exe" -d caboodle_iw -At -c "SELECT string_agg(""ID""::text, ' ') FROM ""Configuration"".""ModuleAssignments"" WHERE ""ID"" IN ('$wizardId', '$retailId')"
Set-Content $state @("settings $settingsId", "enabled $oldEnabled", "ai $oldAi", "brands $oldBrands", "targets $oldTargets", "brandTargets $oldBrandTargets", "assignments $(if ("$added".Trim()) { "$added".Trim() } else { 'none' })", "brand $Brand", "started $((Get-Date).ToUniversalTime().ToString('o'))")
"set up: the wizard on, Claude off, brands can import, Retail Sales Records on and open to brands; module assignments added: $(if ("$added".Trim()) { @("$added".Trim().Split(' ')).Count } else { 0 })"
