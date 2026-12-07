# The paid checks of the Import Wizard's AI steps, on Haiku 5.5 and Sonnet 5.5.
# Synthetic data only:
# - -Check Recipes (P6b-10): six synthetic Contacts files and one ask-again per model; stops at $0.75 unless -CapUsd says otherwise.
# - -Check Deals (P6c): 30 synthetic held deals; stops at $0.25 unless -CapUsd says otherwise.
# - -Check Messy (P7): six synthetic messy Contacts workbooks, each recipe run over its file; stops at $0.75 unless -CapUsd says otherwise.
# The owner's real files (P10, IW-D50), from docs/import-wizard/Sample Files (never committed):
# - -Check RealContacts: the contacts file the way the wizard takes it (the simple path, Haiku 5.5 twice and Sonnet 5.5 twice, step-up
#   included) and one messy-path call on Sonnet 5.5; each recipe's records compared with the P3b hand-written recipe's. Stops at $0.20.
# - -Check RealDeals: the promotions calendar planned against caboodle_iw (read only); its held deals with no values read go to
#   Haiku 5.5 and Sonnet 5.5. Stops at $0.30.
# - -Check RealMarks: counts the owner's marks in the newest held-deals review workbook. Free, no key.
# - -Check Lists (P12c): synthetic Retailers, Distributors, Regions and Categories lists on Haiku 5.5 twice each, plus one messy
#   retailer list on the messy path's Sonnet 5.5. Stops at $0.08; -DryRun runs it with a stand-in Claude.
# - -Check P13Lists (P13e): synthetic Banners (with and without a retailer column), Delivery methods, Distributor DCs, Retailer
#   regions and Banner SKUs lists on Haiku 5.5 twice each, plus one messy banners list on the messy path's Sonnet 5.5. Stops at
#   $0.08; -DryRun runs it with a stand-in Claude.
# - -Check PriceLists (P14d): four synthetic price lists (a price per distributor column, one row per price, the distributor for
#   the whole file, dotted dates) on Haiku 5.5 twice and Sonnet 5.5 once each, plus one messy price list on the messy path's
#   Sonnet 5.5. Stops at $0.10; -DryRun runs it with a stand-in Claude.
# - -Check MessyPriceList (P14d): the messy price list through the wizard's own recipe step (the messy path's Sonnet 5.5, with its
#   one retry), each answer's problems printed. Stops at $0.05; -DryRun runs it with a stand-in Claude.
# - -Check ProductLists (P15c): four synthetic product lists on Haiku 5.5 twice each, the checklist-like one (three UPC columns) on
#   Sonnet 5.5 once too, and a messy product list through the wizard's own step. Stops at $0.10; -DryRun runs it with a stand-in Claude.
# - -Check ProductChecklist (P15c): the checklist-like product list alone, on Haiku 5.5 twice. Stops at $0.02.
# - -Check Promotions (P18h): Simple promotions in five layouts through the wizard's recipe step once each, and the owner's file when
#   -PromotionsFile names it (counts only). Stops at $0.25.
#   The review workbooks hold cell values and stay in "Sample Files\expected" (ignored by git). They are never printed here.
# Every billed run needs -Confirm, given only after the owner said "run the paid check" with the cost stated; real-file runs send
# the files' rows to Anthropic, which that go-ahead covers. -DryRun runs RealContacts or RealDeals with a stand-in Claude instead:
# free, no key, nothing sent.
# The key is read in-process from the worktree's local appsettings (IntelligenceSettings:ClaudeApiKey), or, where that is empty
# (Ask Caboodle's F9 emptied it), from the user variable ANTHROPIC_API_KEY, and never printed. Only
# counts, field names and column letters are written out, and any line holding a quote or a key is withheld.
param(
    [switch]$Confirm,
    [switch]$DryRun,
    [ValidateSet('Recipes', 'Deals', 'Messy', 'RealContacts', 'RealDeals', 'RealMarks', 'Lists', 'P13Lists', 'PriceLists', 'MessyPriceList', 'ProductLists', 'ProductChecklist', 'Promotions', 'Sheet')][string]$Check = 'Recipes',
    [string]$PromotionsFile = '',
    [string]$Worktree = 'D:\Fork\Caboodle BE Repository\caboodle.backend-import-wizard',
    [string]$Samples = (Join-Path $PSScriptRoot '..\Sample Files'),
    [string]$Target = 'caboodle_iw',
    [decimal]$CapUsd = 0
)
$ErrorActionPreference = 'Stop'
$real = $Check -like 'Real*'
$free = $Check -eq 'RealMarks' -or $DryRun
if ($DryRun -and $Check -notin @('RealContacts', 'RealDeals', 'Lists', 'P13Lists', 'PriceLists', 'MessyPriceList', 'ProductLists', 'ProductChecklist', 'Promotions', 'Sheet')) { throw 'Refusing: -DryRun is for RealContacts, RealDeals, Lists, P13Lists, PriceLists, MessyPriceList, ProductLists, ProductChecklist and Promotions only.' }
if (-not $free -and -not $Confirm) { throw 'Refusing: this check is billed. Run it with -Confirm once the owner said "run the paid check".' }
if ($CapUsd -le 0) {
    $CapUsd = switch ($Check) { 'Deals' { 0.25 } 'RealContacts' { 0.20 } 'RealDeals' { 0.30 } 'Lists' { 0.08 } 'P13Lists' { 0.08 } 'PriceLists' { 0.10 } 'MessyPriceList' { 0.05 } 'ProductLists' { 0.10 } 'ProductChecklist' { 0.02 } 'Promotions' { 0.25 } 'Sheet' { 0.06 } default { 0.75 } }
}
$filter = switch ($Check) {
    'Deals' { 'FullyQualifiedName~ImportAiDealLiveCheckTests' }
    'Messy' { 'FullyQualifiedName~ImportAiMessyLiveCheckTests' }
    'RealContacts' { 'FullyQualifiedName~ImportAiRealFileCheckTests.TheRealContactsFileGetsARecipeFromClaude' }
    'RealDeals' { 'FullyQualifiedName~ImportAiRealFileCheckTests.TheRealHeldDealsGetSuggestionsFromClaude' }
    'RealMarks' { 'FullyQualifiedName~ImportAiRealFileCheckTests.TheMarkedHeldDealsReviewIsCounted' }
    'Lists' { 'FullyQualifiedName~ImportAiListsLiveCheckTests.TheFourListsGetARecipeFromClaude' }
    'P13Lists' { 'FullyQualifiedName~ImportAiListsLiveCheckTests.TheFiveP13ImportsGetARecipeFromClaude' }
    'PriceLists' { 'FullyQualifiedName~ImportAiListsLiveCheckTests.ThePriceListsGetARecipeFromClaude' }
    'MessyPriceList' { 'FullyQualifiedName~ImportAiListsLiveCheckTests.TheMessyPriceListGetsARecipeFromClaude' }
    'ProductLists' { 'FullyQualifiedName~ImportAiListsLiveCheckTests.TheProductListsGetARecipeFromClaude' }
    'ProductChecklist' { 'FullyQualifiedName~ImportAiListsLiveCheckTests.TheChecklistProductListGetsARecipeFromHaiku' }
    'Promotions' { 'FullyQualifiedName~ImportAiListsLiveCheckTests.ThePromotionLayoutsGetARecipeFromClaude' }
    'Sheet' { 'FullyQualifiedName~ImportAiListsLiveCheckTests.TheChosenSheetGetsARecipe' }
    default { 'FullyQualifiedName~ImportWizard.ImportAiLiveCheckTests' }
}

$json = Get-Content -Raw (Join-Path $Worktree 'caboodle\src\Hosts\API\appsettings.Development.json')
if (-not $free) {
    $match = [regex]::Match($json, '"IntelligenceSettings"\s*:\s*\{.*?"ClaudeApiKey"\s*:\s*"([^"]+)"', 'Singleline')
    $key = if ($match.Success) { $match.Groups[1].Value } else { [Environment]::GetEnvironmentVariable('ANTHROPIC_API_KEY', 'User') }
    if (-not $key) { throw 'No Claude key: IntelligenceSettings:ClaudeApiKey is empty and the user variable ANTHROPIC_API_KEY is not set.' }
    $env:IMPORT_WIZARD_LIVE_AI_KEY = $key
}
if ($DryRun) { $env:IMPORT_WIZARD_REAL_DRY_RUN = '1' }
if ($PromotionsFile) { $env:IMPORT_WIZARD_PROMOTIONS_FILE = (Resolve-Path -LiteralPath $PromotionsFile).Path; $env:IMPORT_WIZARD_SHEET_FILE = $env:IMPORT_WIZARD_PROMOTIONS_FILE }
$env:IMPORT_WIZARD_LIVE_AI_CAP = $CapUsd.ToString([Globalization.CultureInfo]::InvariantCulture)
if ($real) {
    if (-not (Test-Path -LiteralPath $Samples)) { throw "The sample files folder isn't there: $Samples" }
    $env:IMPORT_WIZARD_SAMPLES = (Resolve-Path -LiteralPath $Samples).Path
}
if ($Check -eq 'RealDeals') {
    $db = [regex]::Match($json, '"DatabaseSettings"\s*:\s*\{[^}]*?"ConnectionString"\s*:\s*"([^"]+)"', 'Singleline')
    if (-not $db.Success) { throw 'DatabaseSettings:ConnectionString not found.' }
    if ($db.Groups[1].Value -notmatch 'Server=(localhost|127\.0\.0\.1)') { throw 'Refusing: the configured host is not local.' }
    if ($Target -notmatch '^caboodle_iw') { throw 'Refusing: the real-file check plans against the worktree database (caboodle_iw) only.' }
    $env:IMPORT_WIZARD_CONNECTION_STRING = [regex]::Replace($db.Groups[1].Value, 'Database=[^;]+', "Database=$Target")
}

$mode = if ($Check -eq 'RealMarks') { 'Free count of the marks' } elseif ($DryRun) { "Free dry run of $Check (stand-in Claude)" } else { "Paid check of $Check, stopping at `$$CapUsd" }
Write-Host $mode
Push-Location $Worktree
try {
    dotnet test 'caboodle/tests/API.Test/API.Test.csproj' -nologo --filter $filter --logger 'console;verbosity=detailed' 2>&1 |
        Where-Object { $_ -match 'Passed |Failed |Passed!|Failed!|Error Message|Exception|\.cs:line|^\s*(live|real):' -and $_ -notmatch "warning|'|sk-ant" }
}
finally {
    Pop-Location
    foreach ($name in 'IMPORT_WIZARD_LIVE_AI_KEY', 'IMPORT_WIZARD_LIVE_AI_CAP', 'IMPORT_WIZARD_REAL_DRY_RUN', 'IMPORT_WIZARD_SAMPLES', 'IMPORT_WIZARD_CONNECTION_STRING', 'IMPORT_WIZARD_PROMOTIONS_FILE', 'IMPORT_WIZARD_SHEET_FILE') {
        Remove-Item "Env:\$name" -ErrorAction SilentlyContinue
    }
    Get-ChildItem -Path (Join-Path $Worktree 'caboodle\tests') -Directory -Filter TestResults -Recurse -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force
}
