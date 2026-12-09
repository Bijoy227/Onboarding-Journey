# Runs the opt-in Import Wizard database tests against caboodle_iw only.
# Builds IMPORT_WIZARD_CONNECTION_STRING in-process from the local appsettings (credentials never printed).
# -Project Infrastructure.Test with -Filter ImportWizardEndToEndTests runs the M1 end-to-end import (P4).
# With IMPORT_WIZARD_SAMPLES set too, -Filter ImportWizardPromotionsSampleTests plans the owner's promotions file and runs the
# save checks on the plan (PR2b, PR3a; read only, counts only).
# -Filter ImportWizardPromotionsEndToEndTests runs M1b (PR3a): a synthetic calendar saved as promotions, removed afterwards.
# -Filter ImportWizardSampleFilesTests.WhatThePromptWouldCarryForEachSampleFile counts what the AI prompt would carry (P6b); nothing is sent.
# -Project Infrastructure.Test -Filter ImportWizardCleanupEndToEndTests runs the cleanup job (P8a) over back-dated synthetic sessions in a
# rolled-back transaction, files in memory only.
# -Project Infrastructure.Test -Filter ImportWizardAdminEndToEndTests runs the admin settings, usage and sessions (P8b) on synthetic rows
# in March 2026, in a rolled-back transaction; names are checked, never printed.
# -Project Infrastructure.Test -Filter ImportWizardEndToEndTests.AMisspeltBrandIsAskedAnsweredAndImported runs the matching step (P13a):
# a misspelt brand asked, answered and imported, removed afterwards; and the retailer lookup with DataHub aliases (counts only).
# -Project Infrastructure.Test -Filter ImportWizardMasterDataEndToEndTests runs the P12, P13b, P13c, P14a and P15a lists through the real importers (counts only).
# With IMPORT_WIZARD_SAMPLES set too, -Filter ImportWizardSampleFilesTests.ThePriceListSamplesGoThroughTheMatchingStep runs the owner's two
# price list sheets through the price list target against caboodle_iw's records (P14a; read only, counts only); and
# -Filter ImportWizardSampleFilesTests.TheProductSheetsGoThroughTheProductSpecsTarget the five product sheets (P15a; likewise).
# -Project API.Test -Filter ImportWizardSpinsEndToEndTests runs both SPINS imports (P16g) through the real importers on tagged rows in an
# unused period, removed afterwards (counts only).
# -Project API.Test -Filter ImportWizardCategoryReviewsEndToEndTests runs category reviews (P16h) through the brand pages' import job on
# tagged reviews of a connected brand and brokerage, removed afterwards (counts only).
# -Project API.Test -Filter ImportWizardPromoRulesEndToEndTests runs promo rules (P16h) through CRM's importer on tagged retailers,
# banners, a region and a rule, removed afterwards (counts only).
# -Project API.Test -Filter ImportWizardCategoryReviewsEndToEndTests also runs a brokerage's own category reviews (P17a), no brand.
# -Project API.Test -Filter ImportWizardDistributorAplEndToEndTests runs a Distributor APL file (P17b) through Broker's APL importer on a
# tagged distribution center, its lines removed afterwards (counts only).
# -Filter DistributorSalesDatabaseTests counts what a Distributor Sales Records import replaces (P19a) on the real tables (read only, counts only).
# -Filter RetailSalesDatabaseTests writes a retailer portal, an upload and a row in a rolled-back transaction (Retail Sales Report R1), and reads them back as the wizard preview's saved periods (R2a).
# -Project DataHub.Application.Test -Filter FullyQualifiedName~DataHub.Application.Test.RetailSales also imports the WFM sample twice
# through the wizard's preview and the real job (R2b), for a test brand and a test portal, all removed afterwards; set
# RETAIL_SALES_SAMPLES to the Sample Files folder first. The same filter runs the report's routes on that file (R3a): its figures, and last
# year from a copy moved a year earlier. R3b adds the cards, a card export, the file as 4- and 12-week running totals for the period
# comparison, Saved data and a delete.
# Lines holding a quote are withheld: messages can name brands or accounts.
param(
    [string]$Worktree = 'D:\Fork\Caboodle BE Repository\caboodle.backend-import-wizard',
    [string]$Target = 'caboodle_iw',
    [string]$Project = 'DataHub.Application.Test',
    [string]$Filter = 'FullyQualifiedName~DataHub.Application.Test.ImportWizard.ImportWizardDatabaseTests'
)
$ErrorActionPreference = 'Stop'

$json = Get-Content -Raw (Join-Path $Worktree 'caboodle\src\Hosts\API\appsettings.Development.json')
$match = [regex]::Match($json, '"DatabaseSettings"\s*:\s*\{[^}]*?"ConnectionString"\s*:\s*"([^"]+)"', 'Singleline')
if (-not $match.Success) { throw 'DatabaseSettings:ConnectionString not found.' }
$source = $match.Groups[1].Value
if ($source -notmatch 'Server=(localhost|127\.0\.0\.1)') { throw 'Refusing: the configured host is not local.' }
if ($Target -notmatch '^caboodle_iw') { throw 'Refusing: the wizard tests run against the worktree database (caboodle_iw) only.' }
$env:IMPORT_WIZARD_CONNECTION_STRING = [regex]::Replace($source, 'Database=[^;]+', "Database=$Target")

Write-Host "Database tests in $Project against $Target, filter: $Filter"
Push-Location $Worktree
try {
    dotnet test "caboodle/tests/$Project/$Project.csproj" -nologo --filter $Filter --logger 'console;verbosity=detailed' 2>&1 |
        Where-Object { $_ -match 'Passed |Failed |Passed!|Failed!|Error Message|Exception|\.cs:line|^\s*(preview|finished|rows \d+|candidate|database|again|analysis|saved recipe|second upload|prompt|suggestions|cleanup|admin|retailers|asked|answered|after the imports|after the import|banners|banner skus|delivery methods|distributor dcs|retailer regions|distributors|regions|categories|price list|price reasons|price names|price existing|product specs|product sheet|product reasons|product names|product existing|monthly actuals|item ranking|stores insight|category reviews|brokerage category reviews|distributor apl|promo rules|distributor sales|retail sales):|^\s*(deals|sheet brands|titles|plan|save checks|signatures|held \d+|read \d+ of)\b' -and $_ -notmatch "warning|'" }
}
finally {
    Pop-Location
    Remove-Item Env:\IMPORT_WIZARD_CONNECTION_STRING -ErrorAction SilentlyContinue
    Get-ChildItem -Path (Join-Path $Worktree 'caboodle\tests') -Directory -Filter TestResults -Recurse -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force
}
