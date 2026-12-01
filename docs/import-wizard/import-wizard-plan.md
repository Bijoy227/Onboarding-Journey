# Import Wizard (CS-1292) — Implementation Plan

**Date:** 2026-11-22 · **Status:** approved 2026-11-22, with PL-1–PL-6 as recommended (IW-D16). P0–P15 built as of 2026-11-25 (§8). P16 (the brand side) approved 2026-11-26 (IW-D59); P17 (the broker side) approved 2026-11-30 (IW-D61) and built. P18 (understanding the file, Simple promotions first) written 2026-12-01 (IW-D63), decisions P18-1–P18-12 pending. The pilot's own steps are the owner's, in the [pilot checklist](import-wizard-pilot-checklist.md).
**Builds on:** decisions IW-D1–IW-D15 in [import-wizard-decisions.md](import-wizard-decisions.md), with the answers in [import-wizard-questions.md](import-wizard-questions.md) and costs in [import-wizard-ai-cost.md](import-wizard-ai-cost.md).

**Starter prompt for a new session:**
> Read `docs/import-wizard/import-wizard-plan.md` (§0 and §8 first) in `D:\Fork\Onboarding-Journey`. The backend worktree is `D:\Fork\Caboodle BE Repository\caboodle.backend-import-wizard`, branch `feature/CS-1292-import-wizard`. Never touch the main BE tree. Start with the package marked "next" in §8: post its plan and open decisions first, then wait for my go-ahead.

---

## 0. How to execute this plan (read first)

1. **One package at a time.** Before each package, post its short plan and open decisions, then **wait for the owner's go-ahead**. "Can we do X?" is a question, not a go-ahead.
2. **Where the work happens:**
   - **BE:** only in the worktree `D:\Fork\Caboodle BE Repository\caboodle.backend-import-wizard`, branch `feature/CS-1292-import-wizard`.
   - **Never in the main BE tree** (`caboodle.backend`). The Ask Caboodle session owns it: no checkout, stash, build output or edits there.
   - **FE:** only in the worktree `D:\Fork\Caboodle FE Admin Repository\caboodle.admin-import-wizard`, branch `feature/CS-1292-import-wizard` (since P9). Never check out, pull or stash in the main caboodle.admin checkout: it is on `develop` and holds someone's untracked `.tickets/` folder.
   - **Docs:** `docs/import-wizard/` in this repo.
3. **Each package:**
   1. `dotnet build caboodle.sln` (0 errors);
   2. `dotnet test caboodle.sln` (all green);
   3. the owner reviews;
   4. **one-line commit**: `CS-1292: Import Wizard P<n> - <what changed>`. No trailer. Never push unless asked.
4. **Local database only.** The worktree uses its own copy, `caboodle_iw` (P0), so its migrations never touch the other session's `caboodle_dev`. Never connect to staging or production.
   - **Running the API from the worktree:** four settings must point at `caboodle_iw`, or the API reaches `caboodle_dev` (found in P0):
     - `DatabaseSettings__ConnectionString`;
     - `HangfireSettings__Storage__ConnectionString`, Hangfire's own setting;
     - `IntelligenceSettings__ReadOnlyConnectionString` and `IntelligenceSettings__AdminReadOnlyConnectionString`, Ask Caboodle's read-only connections, set as **user environment variables** on this machine.
   - [tools/iw-api-check.ps1](tools/iw-api-check.ps1) sets all four in-process (credentials are never printed), starts the API on port 5199, reports which database each connection uses, then stops it. P4 and P9 reuse it. It keeps the wizard's hourly cleanup job (P8a) switched off, because the local settings point at a real S3 bucket; `-CleanupJob` switches it on to check that the API registers it, and a run without it drops it again. Since P9a it passes `--no-launch-profile`, so the API really listens on `-Port` (the launch profile had put it on 5000/5001). [tools/iw-api-run.ps1](tools/iw-api-run.ps1) (P9a) starts the same API and keeps it running for the screens' browser runs.
   - **Recurring jobs run whenever the worktree API runs.** The config can't empty Hangfire's queues, because the .NET 6 binder appends to the built-in `default` queue. All 6 jobs are database-only and run against the copy: soft-delete purge, unverified-account cleanup, store-cleanup relink and scan, and the Ask Caboodle example and pin checks. None calls Claude or another service.
   - **To recreate the copy:** run [tools/iw-db-copy.ps1](tools/iw-db-copy.ps1). It refuses a non-local host or an existing `caboodle_iw`, and never drops anything.
   - **Migrations:** run [tools/iw-ef.ps1](tools/iw-ef.ps1) with `add <Name>`, `update`, `list` or `remove`. It always uses Development and `caboodle_iw`.
   - **Checking the databases:** [tools/iw-db-status.ps1](tools/iw-db-status.ps1) is read-only. It shows the migration count and the wizard tables in `caboodle_dev` and `caboodle_iw`.
   - **Opt-in database tests:** [tools/iw-dbtests.ps1](tools/iw-dbtests.ps1) sets `IMPORT_WIZARD_CONNECTION_STRING` to `caboodle_iw` in-process.
     - The M1 end-to-end import: `-Project Infrastructure.Test -Filter "FullyQualifiedName~ImportWizardEndToEndTests"`.
     - The real contacts file's brands against `caboodle_iw`: set `IMPORT_WIZARD_SAMPLES` too, then `-Filter "FullyQualifiedName~TheContactsSample"`.
5. **Migration safety** (from Ask Caboodle):
   - Always `--context MainDbContext`, and build first.
   - Set `ASPNETCORE_ENVIRONMENT=Development` and pass `--connection "<caboodle_iw>"`. Without that, `dotnet ef` loads `appsettings.Production.json` (prod RDS).
6. **Money:**
   - Tests use a stubbed Anthropic client.
   - Any paid call (a live smoke or the comparison) states its cost first and runs only after the owner's explicit go-ahead. For the comparison that is **"run the paid check"**.
7. **Don't touch Ask Caboodle files** (the Intelligence module). The only shared files this work may change:
   - `MainDbContext` (new DbSets and mappings);
   - the Migrator (new migrations and the snapshot);
   - the API host (the new controller and one adapter file);
   - DataHub `Startup.cs`;
   - `bare-endpoints-baseline.txt`, which may only shrink.
8. **House conventions** (BE `CLAUDE.md`):
   - request, validator and handler in one file; DTOs in their own files;
   - `DefaultIdType` ids; open enums start at 5 with gaps of 5;
   - no XML doc comments; full variable names; no N+1;
   - controller route = class name; exactly one authorization attribute per action;
   - C# 10: no collection expressions, primary constructors or `required`;
   - ≥ 90 % coverage on new code.
9. **Follow-ups** go to [import-wizard-followups.md](import-wizard-followups.md). No Jira tickets are created (IW-D15).

---

## 1. Facts checked (2026-11-22, BE `feature/ask-caboodle` @ `0d09ed0e3`)

| Fact | Where | What it means for the plan |
|---|---|---|
| **The Contacts template has 9 headers:** `Contact ID` (optional), `[*] Organization Name` (the brand, matched by name), `First Name`, `Last Name`, `Email`, `Phone Number`, `Business Name`, `Contact Notes`, `Title`. Only Organization Name is required by the header gate | `Modules.Shared.Application/DTOs/MasterDataUploadDTOs.cs:577` | Customer contact lists rarely carry our brand name, so Organization Name is offered as a **file-level value** (a brand picker) or a column |
| **The Contacts import rejects** a missing organization and a duplicate email or phone per brand | `MasterDataUploadService.cs:761` | Low risk for slice 1 |
| **The handoff entry point:** `IMasterDataImportJobService.ExecuteImportAsync(jobId, userId, ModuleType.Contact)`. It reads `ImportJob.S3Key`, runs `GetRecords<ContactDataUploadDTO>`, uploads the error file to `imports/errors/…` and sets the counts | `DataUpload.Application/Services/IMasterDataImportJobService.cs`; implementation in `Shared.Infrastructure/Services/Import/MasterDataImportJobService.cs` | The wizard creates the job the way the existing route does (`BrandID = Guid.Empty`, `text/csv`) and enqueues the same method. No importer change |
| **The existing master-data chunk route accepts `.csv` only** | `UploadChunkForMasterDataImportRequest.cs:44` | The wizard needs its own upload route. It reuses `IFileStorageService.UploadChunkAsync` |
| **There's a reference cycle:** Intelligence.Application → TradeSpend.Application → DataHub.Application | the csproj files | **DataHub can't reference Intelligence.Application** (`ModelPrices`, `LlmUsage`). Intelligence.Domain has no module references, so DataHub *may* reference it, e.g. to read `AskPlatformSettings.AlertEmails` |
| **Services are registered automatically** by scanning loaded assemblies for `ITransientService` / `IScopedService` | `BuildingBlocks/Infrastructure/Common/Startup.cs` | A price adapter in the API host is picked up with no startup edit |
| **Platform settings** live in a single-row entity (`AskPlatformSettings`, `ValueGeneratedNever` ID) | `Intelligence.Domain/Ask/AskPlatformSettings.cs`, `MainDbContext.cs:1670` | The wizard gets `ImportWizardPlatformSettings` in the DataHub schema |
| **`MainDbContext`** holds DbSets and `ToTable(…, SchemaNames.DataHub)` | `Modules.Shared.Infrastructure/Persistence/MainDbContext.cs` | New tables are mapped here |
| **Recurring jobs** are registered by an `IHostedService` calling `RecurringJob.AddOrUpdate` | e.g. `StoreCleanupNightlyRelinkJobRegistrar` (DataHub) | The cleanup job follows this |
| **Support access** is visible in `IAccessContext` (`IsSupportAccess`, `HasStaffSupportAccess`), the same check `AskCaboodleAccess` uses (D251) | `BuildingBlocks/Core/Application/Access` | Wizard requests are refused in support access (IW-D9) |
| **The master-data permission** is `MustHavePermission(Import, MasterDataUpload, DataUpload)` | `MasterDataUploadController.cs` | v1 wizard actions use it |
| **Email** goes through `IMailService` | used by `AskBudgetMonitor` | Budget alerts reuse it |
| **Anthropic SDK 12.55.0** is referenced only by Intelligence.Application. It contains the code execution, container upload and Files API types | csproj; package DLL | DataHub adds the same package version |
| `tests/DataHub.Application.Test` exists. ExcelDataReader is not referenced anywhere | | Tests go there; the package is new (IW-D10) |
| **Hangfire has its own connection string**, `HangfireSettings:Storage:ConnectionString`. Environment variables override the JSON settings (`Hosts/API/Configurations/Startup.cs`) | `BuildingBlocks/Infrastructure/BackgroundJobs/Startup.cs` | Found in P0. See §0 item 4 |
| **Ask Caboodle's read-only connections** come from user environment variables, not appsettings | `IntelligenceOptions.cs`; machine environment | Found in P0. See §0 item 4 |
| **Only `IRepository<>` is registered generically**, not `IReadRepository<>` | `Modules.Shared.Infrastructure/Configurations/Startup.cs:45` | Found in P1 (the API's startup validation caught it). Wizard code injects `IRepository<T>` |
| **EF Core 6's runtime model (`context.Model`) leaves out check constraints** | EF Core 6 | Found in P1. Model tests read `IDesignTimeModel` |
| **`MainDbContext` is now `partial`**, and the wizard's DbSets and mappings live in `MainDbContext.ImportWizard.cs` | P1 | Keeps merge conflicts with Ask Caboodle to two lines in `MainDbContext.cs` |
| **`MainDbRepository` ignores a specification's `Select`**: projections go through Mapster's `ProjectToType`, so a names-only spec returns one meaningless value per row | `Modules.Shared.Infrastructure/Persistence/MainDbRepository.cs` | Found in P4 (the M1 run caught it; unit tests with mocks can't). Wizard specs load whole rows and select in memory |
| **`ImportJob` takes its ID from EF when it is added**, unlike the wizard's entities, which set their own | `ImportJob : AuditableEntity` | Found in P4. Confirm reads the ID after `AddAsync`, as the master-data route does |
| **Local Development settings point at a real AWS S3 bucket**; there is no local file-store option | `appsettings.Development.json` (`AwsSettings`), `AwsS3StorageService` | Found in P4. The M1 proof keeps files in memory (P4-7) |
| **TradeSpend.Application references DataHub.Application**, so the wizard can't call the simple-promotion create request, its grid validator or its APL loader | the csproj files | Found in PR2. The APL lines come through a DataHub interface implemented in TradeSpend.Application (PR2-18); PR3's writer sits there too |
| **The simple-promotion create handler** takes the brand from the caller's active brand, checks the brand's promotion limit, and its endpoint needs the Approved Promotions module | `CreateSimplePromotionRequest`, `TradeSpendsController` | Found in PR2. PR3 needs a create-for-this-brand entry point |
| **A simple promotion has no plan-year column**: the year only sets event dates; names are unique per brand (any case) | `TradeSpendPromo`, `TradeSpendDTOBuilder.IsExistPromoName` | Found in PR2. A repeat import is caught by name in PR2b and by the wizard's own record in PR3 |
| **OI and MCB are stored as percent points** (15 for 15 %); payload values are `float`; `EventName` and `Comments` are unbounded `text` | `TradeSpendCalculator` divides by 100; the model snapshot | Found in PR2. Percentage fields read to points (PR2-23) |
| **An event's distributor** is the banner's distributor link active on the event's start date, else its first link | `SimplePromotionReferenceData.FindDistributorOn` | Found in PR2. PR2b's distributor expansion uses the same rule |

---

## 2. Architecture at a glance

```
Upload (chunked; CSV/XLSX/XLS/XLSB) ─▶ S3 imports/wizard/{session}/source/…
        │
        ▼  Hangfire: analysis job
Read (IFileTableReader) ─▶ Detect layout (ILayoutDetector) ─▶ Saved recipe matches?
        │                                                      │ yes
        │ no                                                   ▼
        ▼                                            Apply + checks ─▶ Preview
AI recipe: simple path ─(unsure / fails checks)─▶ sandbox path
        │
        ▼
RecipeReview (user edits, asks again, approves) ─▶ Apply + checks ─▶ Preview
        │
        ▼  Confirm (idempotent)
Generated CSV ─▶ ImportJob ─▶ IMasterDataImportJobService (existing, unchanged)
        │
        ▼
Completed │ CompletedWithErrors │ Failed     (+ Cancelled / Expired before Importing)
```

**Code layout (DataHub module, IW-D12):**

| Project | Folder | Holds |
|---|---|---|
| `Modules.DataHub.Domain` | `ImportWizard/` | `ImportWizardSession`, `ImportWizardSessionEvent`, `MappingProfile`, `MappingProfileVersion`, `ImportAiCall`, `ImportWizardPlatformSettings`, enums |
| `Modules.DataHub.Application` | `ImportWizard/Targets` | Target registry, DTO reflection, overlays (Contacts) |
| | `ImportWizard/Reading` | File sniffing, limits, CSV and Excel readers, the grid model |
| | `ImportWizard/Detection` | Layout detector |
| | `ImportWizard/Recipes` | Recipe model, schema validator, engine, operations, plain-sentence renderer |
| | `ImportWizard/Checks` | Reconciliation checks |
| | `ImportWizard/Sessions` | Requests: upload, get, list, cancel, edit recipe, preview, approve, confirm |
| | `ImportWizard/Handoff` | Generated file, `ImportJob`, enqueue |
| | `ImportWizard/SavedRecipes` | Signature, matching, versions |
| | `ImportWizard/Ai` | Claude client, prompts, sandbox, ledger, budget, caps |
| | `ImportWizard/Operations` | Cleanup job, usage, settings |
| `Hosts/API` | `Controllers/Modules/DataHub/ImportWizardController.cs` | Endpoints, route `api/v1/importwizard/…` |
| `Hosts/API` | `ImportWizard/ImportAiPriceAdapter.cs` | Implements the wizard's price interface with Ask Caboodle's `ModelPrices`, which works around the cycle |
| `Database/Migrator` | migrations | One migration per package that adds tables |
| `tests/DataHub.Application.Test` | `ImportWizard/` | All wizard tests |
| BE `docs/` | `ImportWizard-FE.md` | The API contract for the screens (written in P4) |

---

## 3. Packages

Each package lists what it builds, the tests that prove it, and when it's done. Every package costs **$0** unless it says otherwise.

### P0 — Setup (no product code) · size S

- **Worktree:** `git -C "D:/Fork/Caboodle BE Repository/caboodle.backend" worktree add -b feature/CS-1292-import-wizard "D:/Fork/Caboodle BE Repository/caboodle.backend-import-wizard" feature/ask-caboodle`, at `feature/ask-caboodle`'s HEAD that day. This doesn't change the main tree's checkout.
- **Own local database:**
  - Restore a `pg_dump` of `caboodle_dev` into a new `caboodle_iw`. The dump only reads `caboodle_dev`.
  - The worktree runs with the environment variable `DatabaseSettings__ConnectionString` pointing at `caboodle_iw`, so no config file changes are committed.
  - P0 checks that the API really picks up the variable.
- **Baseline:** build and test in the worktree and record the test count.
- **Done when:** the worktree, the database and a green baseline exist.

### P1 — Foundation: tables, states, settings, target registry · size M

**Entities** (DataHub schema, one migration `AddImportWizard`):

- **`ImportWizardSession`:**
  - target key, status;
  - source file name, size, SHA-256, S3 key and multipart upload state;
  - detected layout (jsonb);
  - current recipe (jsonb) and recipe version;
  - the saved recipe used (id and version);
  - file-level values (jsonb);
  - counts (written, skipped, rejected) and check results (jsonb);
  - generated file key, `ImportJobID`;
  - AI totals (calls, cost);
  - last activity, expiry, failure reason;
  - audit columns.
- **`ImportWizardSessionEvent`:** session, from and to status, actor, time, recipe version, note.
- **`MappingProfile`** (saved recipe; CS-1276's table name, IW-D11):
  - name, target key, header signature;
  - `OrganizationID`, `CreatedBy`;
  - current version, use count, last used, archived;
  - nullable `BrandID`, reserved for CS-1276's system profiles.
- **`MappingProfileVersion`:** profile, version, recipe (jsonb: Layout / Columns / FileValues), creator, time. FileValues holds *which* file-level values are needed, never their values (IW-D4).
- **`ImportAiCall`:** the ledger in [cost doc §3](import-wizard-ai-cost.md#3-what-we-record-one-row-per-claude-call).
- **`ImportWizardPlatformSettings`** (single row):
  - `Enabled` (default **off**), per-target `EnabledTargets`, `AiEnabled`, `SandboxEnabled`;
  - `PlatformMonthlyBudgetUsd` 25, `WarningPercentages` 50/80/100.
  - Alerts go to Ask Caboodle's `AlertEmails` (IW-D8), read through Intelligence.Domain.

**States** (`ImportWizardSessionStatus`): Uploading 5, Analyzing 10, RecipeReview 15, Preview 20, Importing 25, Completed 30, CompletedWithErrors 35, Failed 40, Cancelled 45, Expired 50.

`ImportWizardStateMachine` is the only place a status changes. It writes an event row each time.

**Options** (`ImportWizardOptions` in appsettings): the limits (IW-Q12), retention days (IW-Q13), model ids per path, sandbox caps, the session cap.

**Target registry:**
- `ImportTargetDefinition` holds key, `ModuleType`, scope, permission, fields, file-level parameters and handoff kind (`TemplateFile`; `CanonicalRows` is reserved for CS-1276).
- Fields come from the DTO by reflection: header, required (`[*]`), order, type.
- The overlay adds a description, examples, ID fields (kept as text), totals fields and date formats.
- **Contacts** is registered as `MasterData.Contact`:
  - `Organization Name` can come from a column or a brand picker (file-level value).
  - `Contact ID` is never set by the wizard in v1.

**Tests:**
- state machine: every allowed and refused transition;
- reflection over `ContactDataUploadDTO`;
- drift test: overlay ↔ DTO headers;
- a DB mapping round trip for each new table.

**Done when:** the migration applies to `caboodle_iw`, and the registry lists Contacts with 9 fields.

### P2 — Upload, reading, detection · size L

- **Packages:**
  - `ExcelDataReader`;
  - `System.Text.Encoding.CodePages`, which ExcelDataReader needs for `.xls` (registered once at startup).
  - CSV encoding is detected without a new package: BOM, then strict UTF-8, then Windows-1252.
- **Upload route** `POST importwizard/sessions/upload/chunk`:
  - The first chunk creates the session for a target. Chunks work like today's route.
  - On completion:
    1. the file type is checked by its content (zip/xlsx, ole/xls, csv);
    2. size limits are checked and the SHA-256 recorded;
    3. the status moves to Analyzing and the analysis job is queued.
- **Readers** (`IFileTableReader` → `WorkbookGrid`): sheets, cells (text plus typed value: date, number or string), merged ranges.
  - Limits are enforced while reading: uncompressed XLSX size is checked from the zip entries before any parsing, plus caps on sheets, columns and rows.
  - CSV: delimiter detection (comma, semicolon, tab, pipe) and quotes.
- **Detector** (`ILayoutDetector`). Per sheet, it finds:
  - candidate header rows (one or several), the first data row and where data ends;
  - repeated headers, notes and footers.

  It returns candidates with a confidence and reasons, and decides **clean vs messy**, which picks the AI path in P6/P7.
- **Added after the sample review (IW-D20):**
  - The reader records **hidden rows and hidden columns**, and the detector reports rows hidden inside a table as "probably filtered: include them?".
  - Sheets that look like a **form or calendar** (repeated labelled blocks, several month rows) are reported as such, with no header guessed.
  - When several sheets hold tables, the user is asked to choose and the best one is suggested.
  - The owner's sample files are covered by the opt-in test `ImportWizardSampleFilesTests` (`IMPORT_WIZARD_SAMPLES`).
- **Analysis job** (Hangfire, `IImportWizardAnalysisJob`): reads, detects, stores the layout and moves to RecipeReview with a recipe skeleton. P5–P7 plug into this job.
- **Endpoints:** list targets, get session, list sessions (own by default, all for admins), cancel.
- **Fixtures:** messy workbooks are generated in test code with ClosedXML (already present): multi-row headers, merged cells, notes, footers, several tables, repeated headers. The owner's real files stay outside the repo and are read only by opt-in tests through an environment variable (IW-D14).
- **Tests:** readers per format, limits (including a zip bomb), type sniffing, delimiter and encoding, the detector on every fixture.

### P3 — Recipe engine and checks (the core, no AI) · size L

- **Recipe model and validator:**
  - The JSON shape is in decisions [The recipe](import-wizard-decisions.md#the-recipe-iw-d1).
  - The validator accepts only real source columns, real target fields and listed operations.
  - Required fields must be covered by a column or a file-level value.
- **Engine:** applies a recipe to the grid row by row, giving each source row one outcome: written, skipped (rule) or rejected (reason). It is built to handle 200,000 rows within memory limits. The operations are the IW-D4 list:
  - where the table is: sheet, header rows, data start and end;
  - skip rules, fill down, month columns into rows, appending same-layout sheets;
  - copy, combine, split, constant, default;
  - trim, case, value map, explicit dates and Excel serial dates, number formats, IDs as text.
  - **Added from the samples (IW-D19):**
    - split stacked cells into one row per line, checking that the lines line up;
    - column groups to rows;
    - columns to rows with the header split into values (distributor + region);
    - UPC and phone cleanup (dashes, prefixes such as "Cell:");
    - blank markers ("n/a", "N/A", "-").
- **Typed records at the centre (IW-D18):**
  - The engine outputs records keyed by target field, with each row's outcome.
  - A **writer** per handoff kind saves them. P3 builds the CSV-template writer; the command writer comes with promotions (PR3), and canonical rows with CS-1276.
- **Checks** (decisions [Checks](import-wizard-decisions.md#checks-that-keep-bad-data-out)):
  - row accounting, totals, round trip through `FileExportHelper.GetRecords<T>`;
  - IDs as text, damaged IDs, UPC leading zero rejected for now;
  - dates worked out from the whole column, with Excel date cells taken as dates;
  - required fields, the 10 % threshold.
- **Writer:** CsvHelper with the target DTO, so the headers are exactly the template's.
- **Plain-sentence renderer** for the review screen (IW-Q52).
- **Endpoints:**
  - `PUT sessions/{id}/recipe` (user edit → new recipe version);
  - `POST sessions/{id}/preview` (apply + checks → Preview with 50 rows, counts and the rejected list);
  - `POST sessions/{id}/back-to-review`.
- **Tests:**
  - each operation;
  - golden files (fixture + recipe → expected CSV);
  - **deliberately broken recipes that the checks must catch**;
  - a 200,000-row run within time and memory bounds.
- **Done when:** a hand-written recipe turns every fixture into the exact expected Contacts CSV.

### P4 — Handoff to the existing importer · size M

- **`POST sessions/{id}/confirm`**, idempotent:
  1. write `imports/wizard/{session}/generated/{guid}.csv`;
  2. create the `ImportJob` as the master-data route does;
  3. enqueue `IMasterDataImportJobService.ExecuteImportAsync`;
  4. store `ImportJobID`.

  A repeated or concurrent confirm returns the same job (row lock + unique key).
- **Status:** the session reads the job:
  - Done → Completed;
  - PartiallyDone, or rows rejected by the wizard → CompletedWithErrors;
  - Failed → Failed.

  The terminal state is saved when first seen.
- **Results:** the importer's counts and its error file (link re-signed on each request), plus the wizard's own skipped and rejected rows.
- **Access:** platform admins with the master-data import permission. Support access is refused (IW-D9). The wizard's switches are checked on every request.
- **FE contract:** BE `docs/ImportWizard-FE.md`, covering endpoints, payloads, statuses and error texts.
- **Regression:** no edits to existing import files (shown in the package diff), and existing tests stay green.
- **Tests:** idempotency, job fields, status mapping, permission, support-access refusal, switches off.
- **Milestone M1:** an end-to-end Contacts import with a hand-written recipe, before any AI.

### PR — Simple (brand-approved) promotions, the first new-import target after M1 (IW-D22) · size L in total

Analysis in [the sample review §3](import-wizard-sample-files-review.md#3-promotions-in-detail). Where these packages sit relative to P5–P9 is confirmed at PR0.

| Package | What it adds |
|---|---|
| **PR0 — Rules discussion** (no code) | With the owner: how a retailer's deal maps to APL lines (all of the brand's lines at that retailer?), how a distributor-wide deal ("KeHE National OI") reaches retailers, the deal grammar, plan year and dates, what "Submission status" maps to |
| **PR1 — Block and calendar layouts** | A second layout family in the recipe: blocks found by an anchor label, each block flipped (months into rows), values taken from the block title |
| **PR2 — Deal parser and matching** (IW-D30) | **PR2a:** the promotions target and the deal reader, with no database. **PR2b:** name matching (brand, retailer or banner, distributor), the APL lines through a TradeSpend-side adapter, spreading deals over APL lines, conflicts, the per-brand preview and the stored plan |
| **PR3 — Command writer** (IW-D32) | **PR3a:** saves the stored plan through the simple-promotion create path, shared with the screen (`SimplePromotionCreator`, brand and user passed in); the save checks in the preview and at confirm (module, limits, names, repeat rule, grid); a background job per import; results per promotion. **PR3b:** typed values and leave-out for single deals, and a paged list of the deals not imported. AI suggestions for held deals come with P6 |

### P5 — Saved recipes (platform-wide) · size M

- **Saving:** after approval the user can save the recipe under a name.
  - The header signature is the normalized header texts in order, plus the sheet structure.
  - `CreatedBy` and `OrganizationID` are recorded.
  - File-level values are not saved, nor answers for single deals (PR3-13).
- **Matching:**
  - Platform-wide on target + signature.
  - Order: the newest from the user's own organization, then the most used platform-wide.
  - The user can switch to another match.
- **Another organization's value maps** are flagged for confirmation in review (IW-D4).
- **Analysis job:** a match is applied and checked, then the session goes straight to Preview (still one confirm click). A failed check goes back to RecipeReview.
- **Versions:** editing creates a new version. Each session records the profile and version it used, and use count and last used are updated.
- **Endpoints:** list and search, get with versions, rename, archive.
- **Tests:** signature stability (case, spaces), matching order, versioning, cross-organization flags, Preview reached with no AI call.

### P6 — AI, simple path · size M

- **Price adapter** (works around the cycle):
  - DataHub defines `IImportAiPricing` and its own `ImportAiUsage` record.
  - `Hosts/API/ImportWizard/ImportAiPriceAdapter.cs` implements them with Ask Caboodle's `ModelPrices`. There is one price list, and no Intelligence file changes.
- **Claude client** (`ImportAiClient`, IW-D6):
  - Anthropic SDK 12.55.0 added to DataHub.Application.
  - It uses Ask Caboodle's key, read from configuration (`IntelligenceSettings:ClaudeApiKey`).
  - It retries with back-off on rate limits.
- **Prompt:**
  - Rules, and the sheet treated as untrusted data.
  - The target's fields, the detected layout, the headers, and up to 20 sample rows (cells cut to 200 characters).
  - Output: a recipe as JSON. Structured outputs are used if the model supports them; the validator runs either way, with one retry on invalid output.
- **Ledger:** one row per call, including failures, plus session totals.
- **Budget:**
  - The month's ledger total is compared with the setting.
  - Alerts go out once at 50 / 80 / 100 % through `IMailService`.
  - At 100 % AI is off for the month, and the fallback is name/synonym matching with FuzzySharp (already in DataHub). The same fallback applies when `AiEnabled` is off.
- **Caps and "ask again":** `POST sessions/{id}/ask-again` with a note, within the session cap (IW-Q43).
- **Tests:**
  - a stubbed Anthropic HTTP client (`AnthropicClient` has a settable `HttpClient`);
  - refused outputs (invented columns, unknown operations, missing required fields);
  - budget thresholds and the stop at 100 %;
  - caps, the fallback, the ledger on failure.
- **Optional live smoke:** one real call, about $0.01–0.07, only with the owner's go-ahead.

### P7 — AI, sandbox path · size L

- **Trimmed copy:** **only the chosen table**, never the whole workbook (IW-D21): its first 200 and last 50 rows, with merged ranges and header rows kept. **Columns that look like credentials** (password, credential, token, secret, login) are blanked out before upload.
  - XLSX is written with ClosedXML from our grid; CSV is cut by lines.
  - Cell formatting such as bold isn't carried over (the reader doesn't expose it). Values and merges are what Claude needs.
- **Sandbox call:**
  - The copy is uploaded through the Files API.
  - The code execution tool (`CodeExecutionTool20260521`) runs with a container-upload block, at most 10 turns and 3 minutes, with paused turns handled.
  - The final answer is the recipe, run through the same validator.
  - Usage is summed over the turns.
- **Deletion:** the file is deleted right after the AI step, recording `AnthropicFileId` and `FileDeletedOn`. Cleanup (P8) retries failed deletions.
- **Path choice:** the sandbox runs when the detector says messy, or once as a step-up when the simple path's recipe fails the checks. `SandboxEnabled` turns it off.
- **Check during the package:** can a container be deleted before Anthropic's 30-day window ends (follow-up L8)?
- **Tests:** stubbed multi-turn exchanges, caps, step-up, deletion and its retry, the ledger.
- **Live smoke:** one real messy file, about $0.10–0.30, only with the owner's go-ahead. It also confirms code execution works on our key (IW-D7).

### P8 — Operations: cleanup, settings, usage · size M

Approved 2026-11-23 as two commits (IW-D43).

- **P8a, cleanup job** (hourly, registered at startup; `CleanupEnabled`, `CleanupCron`). It is idempotent and records its state on the session (`InputFilesRemovedOn`, `FilesRemovedOn`).
  - Importing sessions follow their finished jobs; no progress for 6 hours → Failed, saying how far it got (L20).
  - An analysis that stopped → back to RecipeReview with its recipe, else Failed, after 60 minutes.
  - Inactive sessions → Expired after 14 days.
  - A finished import's input files (source, importer's file, promotions plan) at once; the rest, the importer's error report included, 7 days after it ended. Cancelled and Expired: everything at once.
  - ~~Failed Anthropic file deletions are retried~~: nothing is uploaded to Anthropic since IW-D41.
- **P8b, admin endpoints** (platform admins with the wizard's import permission, never in support access; they work while the wizard is off):
  - **Settings:** get and update the switches and budget.
  - **Usage:** this month against the budget; spend by day, organization, brand, user, target, model and path; sessions by AI path, saved recipe or manual; average cost.
  - **Session detail:** the session with its AI calls.
- **Tests:** each cleanup rule (time is injected), settings validation, usage sums.

### P9 — Frontend in caboodle.admin · size L

- **Approved 2026-11-24 (IW-D45)** as P9a (Contacts end to end), P9b (saved recipes), P9c (simple promotions), P9d (admin), one commit each.
- **Branch:** `feature/CS-1292-import-wizard` from caboodle.admin's `origin/develop`, in the worktree `caboodle.admin-import-wizard` (the main checkout is left alone).
- **Screens:**
  - **Entry:** pick the target (Contacts).
  - **Upload:** chunked, CSV/XLSX, reusing the patterns of `StoreImportUpload` / `useStoreImport`.
  - **Analyzing:** polling.
  - **Recipe review:**
    - the plain sentences and the mapping table;
    - skip rules, formats, file-level values (brand picker);
    - "ask Claude again";
    - switching saved recipe;
    - confirming another organization's value maps.
  - **Preview:** 50 rows, counts, the rejected list, and the block over 10 %.
  - **Results:** counts and the error file.
  - **Session list** with resume.
  - **Admin:** usage and settings.
- **Tests:** whatever caboodle.admin uses, checked at the start of P9.
- **Run:** against the local API from the worktree.

### P10 — Real-file comparison · size S + paid

**Re-scoped 2026-11-24 (IW-D50).** The sandbox ("option 2") is gone (IW-D41), and the models were chosen on synthetic files (IW-D38, IW-D40, IW-D42). The real files were read and their operations built earlier (IW-D18–D23, P3). What was left: Claude on the real files.

1. **Free (built):**
   - opt-in checks in the BE's API.Test (`ImportAiRealFileCheckTests`) and `iw-live-ai.ps1 -Check RealContacts | RealDeals | RealMarks`, with a free `-DryRun`;
   - the contacts file's expected records are the P3b recipe's (94 contacts from 24 rows), compared field by field;
   - the held deals go into a review workbook for the owner to mark (`Sample Files\expected`, ignored by git).
2. **Paid, on "run the paid check"** (about $0.20, caps $0.20 + $0.30):
   - the contacts file the wizard's way (simple path, Haiku 5.5 twice, Sonnet 5.5 twice as reference, step-up included), plus one messy-path call on Sonnet 5.5;
   - the 125 held deals on Haiku 5.5 and Sonnet 5.5.
3. **Output:** whether the model choices hold on real data, measured real-file costs in the cost doc, the owner's marks counted, and whether to teach Claude shapes (P10b).

### P11 — Pilot readiness · size S

- A checklist for the owner:
  - the feature flag is off by default;
  - the S3 lifecycle rule (DevOps, L7);
  - a short admin guide;
  - a review of the follow-ups;
  - the release coupling with Ask Caboodle (IW-D12).
- Enabling it in an environment is the owner's step.

### P12 — Four more master-data imports · size M (BE) + S (FE)

**Approved 2026-11-25 (IW-D55), all recommendations.** The second slice (L4) starts with the four master-data lists that run on the importer Contacts uses: Retailers, Distributors, Regions and Categories.

- **Found:** each importer matches a row to an existing record by name (trimmed, any case; a category within its brand) and overwrites its second column (Image URL, or a region's Address), **blank when the file has none**; a new name is added, for every brand to see except categories.
- **P12a (BE):** four import definitions; an "already in Caboodle" check in the preview, reading the records as each importer does: rows that would change nothing or only blank a value are left out (P12-2); changes are kept and named; new names that differ from another only in case, spaces or punctuation are warned about (P12-3); names repeated in the file are left out or warned about (P12-4); `preview.existing` counts them.
- **P12b (FE):** the upload dialog offers the six imports; the preview's "In Caboodle" line.
- **P12c (paid, on "run the paid check"):** Claude on synthetic messy lists for each, about $0.05.
- **Next:** P13 (below); P14 price lists; product specs and the brand-facing imports after the pilot.

### P13 — Matching names to Caboodle records, then five more master-data imports · size M × 4 + paid

**Approved 2026-11-25 (IW-D56), all recommendations.** The matching step (L11) first, then the master-data lists whose importers need a name to match: Banners, Delivery methods (sub-distributors), Distributor DCs, Retailer regions and Banner SKUs. All run on the background importer Contacts uses.

- **Found:** every importer finds a name trimmed, in any case, exactly one; otherwise it refuses the row. Some names can't be matched at all, on the existing upload too (L28–L30): distributor names shared with a delivery method (DCs), UPCs that lose a leading zero or prefix another, banner names alike across retailers (Banner SKUs).
- **P13a (BE), the matching step:** a field that names a record is matched by the person's answer, then the importer's own rule, then an approved DataHub retailer alias (retailer fields only); otherwise the preview asks, with up to 5 suggestions. The file gets the record's current name. Answers live in the recipe (`names`), are kept in saved recipes, and survive asking Claude again. The preview's `names` part; a pick list endpoint. Contacts and Categories use it for their brand (L17).
- **P13b (BE):** Banners, Delivery methods, Distributor DCs, Retailer regions, with the "already in Caboodle" check widened to keys of several fields, several values or none, scoped by a matched parent.
- **P13c (BE):** Banner SKUs: the importer's UPC and banner rules, status, dates and slotting; existing SKUs loaded for the file's brands only.
- **P13d (FE):** a Names card on review and preview; eleven imports in the upload dialog.
- **P13e (paid, on "run the paid check"):** Claude on synthetic lists for the five, about $0.02–0.03, cap $0.08. The matching step uses no AI. **Done 2026-11-25:** $0.0185, Haiku 5.5 12 of 12 recipes exactly right, the messy list right on Sonnet 5.5.

### P14 — Price lists · size M + S × 2 + paid

**Approved 2026-11-25 (IW-D57), all recommendations.** The master-data price list (`ModuleType.PriceList`), on the background importer the other master-data imports use; the brand-facing `pricelists/import` comes after the pilot (P14-1).

- **Found:** the importer finds the brand, the category within the brand, the product by name within the brand (it must be in that category) and the distributor among those linked to the brand. A price already there (brand, category, product, distributor) is overwritten, a blank clearing a value; a new price with a per-unit price and a valid-from date re-prices the product's promotions at that distributor. Its limits (L31, L32): products it can't price, and prices with no category it can't match.
- **P14a (BE):** the target; the product by name, else by UPC, within the brand (P14-2); the category taken from the product (P14-3); the distributor among the brand's linked ones (P14-4); the existing-prices check with the no-category warning (P14-5); the re-pricing note (P14-6).
- **P14b (BE):** Claude writes columns-to-rows shapes (P14-7). **COMMITTED `4e6793c2e` 2026-11-25.**
- **P14c (FE):** twelve imports in the upload dialog; the preview's notes; shapes in the JSON view (P14-8). **COMMITTED caboodle.admin `abc6045` + BE `8a937e210` 2026-11-25.**
- **P14d (paid, on "run the paid check"):** four synthetic price lists, Haiku 5.5 twice each and Sonnet 5.5 once each, and one messy list; about $0.05–0.07, cap $0.10 (P14-9). **Run 2026-11-25:** $0.0914; simple path 12 of 12 exactly right (Haiku 8 of 8, Sonnet 4 of 4); the messy list's answer refused (1 problem, not printed). Messy list again through the wizard's step: $0.0155, exactly right on the first answer. **P14 done.**

### P15 — Product specs · size M + S + paid

**Approved 2026-11-25 (IW-D58), all recommendations.** The master-data product specs (`ModuleType.ProductSpec`), on the background importer of P12–P14, before the pilot with the safeguards below (P15-1; the plan had them after it).

- **Found:** the importer finds a product by its UPC (dashes, $, commas and % taken out, compared as text) **across all brands**, and a match overwrites every column, brand and category included, a blank clearing a value: a product of another brand is moved to the file's brand. A new product gets an empty price for every distributor and delivery method linked to its brand and a Not Active SKU at every banner in Caboodle. Its limits (L33, L34): UPCs matched across brands, and compared as text.
- **P15a (BE):** the target; a product found by its UPC digits, leading zeros ignored, across all brands, the file getting the stored UPC (P15-2); blanks keep Caboodle's value (P15-3); a UPC of another brand's product refused (P15-4), a UPC two products share refused (P15-5); the category within the brand, answerable or for the whole file (P15-6); a new product named like another of the brand's warned about (P15-7); the preview note on new products (P15-8); Case UPC written as digits (P15-9). **COMMITTED `9dc28b311` 2026-11-25.**
- **P15b (FE):** thirteen imports in the upload dialog; the "In Caboodle" line and notes for products. **COMMITTED caboodle.admin `652e77c` 2026-11-25.**
- **P15c (paid, on "run the paid check"):** four synthetic product lists on Haiku 5.5 twice each, the three-UPC list on Sonnet 5.5 once, and a messy list through the wizard's step; about $0.05–0.07, cap $0.10 (P15-10). **Run 2026-11-25:** $0.0773; Haiku 6 of 8 exactly right (both misses: the checklist list's case dimensions left unmapped), Sonnet 1 of 1, the messy list right. Case dimensions re-described: Haiku 2 of 2, $0.0050. **P15 done.**

### P16 — The brand side: every import on the brand pages · size L overall

**Approved 2026-11-26 (IW-D59), all recommendations.**

**Asked 2026-11-26:** every import that exists on the brand pages goes through the wizard, for the people who use those pages. The broker pages' imports come next (P17). Follow-ups L4 and L6.

**Found** (caboodle.web `origin/develop` `6323d59`, BE worktree `d3eef8376`):

- **Access.**
  - The wizard is open to platform admins only.
  - Every import checks the admin import permission (`Import / MasterDataUpload / DataUpload`), which only the ADMIN role has.
  - Brand pages are gated by the modules switched on for the organization (`[RequireModule]`, `AccessContext`). The brand comes from the request and is checked against the brands the person may work for. A brokerage's people reach a brand's pages the same way.
  - Ask Caboodle's G2 is the model: a platform switch (off), the organization's module, support access refused.
  - Imports and saved recipes already store an organization and a brand.
- **AI.** The per-organization daily cap is in the gate but never applies, because every call is treated as an admin's. It is one number (20) for everyone. There is no per-organization AI switch.
- **The brand pages have 12 row imports**, plus 5 uploads that only store files (documents, logos, photos, task attachments). The plain file uploads stay as they are.

| Import (page) | Brand importer | What it writes | In the wizard today |
|---|---|---|---|
| Products | `productspecs/import`, in the request | Adds or updates by UPC **within the brand**. A new product gets empty prices and banner SKUs | Product specs (master data), which matches UPCs across all brands |
| Categories | `categories/import`, in the request | Adds a category, or updates its image, by name within the brand | Categories (master data): same matching, brand by name |
| Price lists (Pricing) | `pricelists/import`, in the request | **Adds only.** A price for the same product, distributor and valid-from date is refused | Price lists (master data), which overwrites the price and re-prices promotions |
| Promo rules (a banner's Rules tab) | `banners/promorules/import`, in the request, **no permission check** (F2) | Adds retailer rules shared by all brands; no duplicate check | none |
| SPINS stores insight | chunked, background | Adds rows | none |
| SPINS item ranking | in the request | Adds rows; no duplicate check | none |
| Monthly report actuals | chunked, background | Replaces per distributor, retailer, banner, product, year and type. Always into the sandbox today (the screen's switch is commented out) | none |
| Category reviews | chunked, background | Adds; duplicates refused | none |
| KeHE | chunked, background | **Replaces the brand's month** of KeHE and distributor sales rows | none (IW-D11: CS-1276's) |
| UNFI | chunked, background | The same, for UNFI | none (IW-D11) |
| Distributor sales report | chunked, background; reads KeHE's and UNFI's own report files, no template | Replaces the brand's month, in the same tables as KeHE and UNFI | none (IW-D11) |
| Simple entries (approved promotions) | none: the Excel file fills the grid in the browser | The screen's own save | Simple promotions (the same create path, PR3) |

- **Seven of these show Import to anyone who can open the page** (KeHE, UNFI, both SPINS, Distributor sales, Promo rules, Simple entries). The wizard checks each import's own permission (table below).
- **The screens.** Brand pages are in caboodle.web (Next 14), not caboodle.admin (Next 16). Both use antd 5, react-query 4 and the same service pattern.
  - About 5,450 lines of the wizard's screens are what a brand user needs; 1,200 of them are promotions.
  - About 1,500 lines are admin-only and stay in caboodle.admin.
  - caboodle.web lacks a few colour tokens and three shared components, and names its folders differently.

**Packages** (each with its own short plan first, as always):

| | Size | What |
|---|---|---|
| **P16a** BE | M | **COMMITTED 5df7d732e.** **Access.** An "Import Wizard" module, a platform switch "Brands can import" (off) and a per-import "Open to brands" switch (all off). A person on a brand's pages needs the module and the import's own permission on that brand, and is refused in support access. An import is tied to the brand it started on; lists and saved recipes show only that organization and brand |
| **P16b** BE | M | **COMMITTED b1277f7b4.** **The brand is the page's brand.** It is never picked, and a brand column naming another brand rejects the row. Names, suggestions and search come only from the brand and the shared lists. A refusal never names another brand's data |
| **P16c** BE | S | **COMMITTED ff037d4a4.** **AI for brands.** Two per-organization settings: AI on or off (off) and AI imports a day (20, set by admins only). A brand's calls count against the cap. Nothing a brand sees carries cost, model or dollars |
| **P16d** BE | M | **COMMITTED 213ff1983.** **Importers that run in the request** (Q20, L4). The wizard's job runs them as the person who confirmed, on the import's brand, with the permission checked again; their error file is kept with the import |
| **P16e** BE | M | **P16e1 COMMITTED 4451ea065: Categories and Price lists; P16e2 COMMITTED 04c91cefa: Products. P16e done.** **Products, Categories and Price lists** on the brand's own importers (P16-4) |
| **P16f** BE | M | **COMMITTED c13230c13.** **Monthly report actuals**, into the sandbox as today. The preview says how many rows it replaces |
| **P16g** BE | M | **COMMITTED 3e5061a15.** **SPINS stores insight and SPINS item ranking.** Rows already there are left out (P16-7) |
| **P16h** BE | M | **P16h1 COMMITTED 666d2e1bd: Category reviews; P16h2 COMMITTED afc2bb157: Promo rules, closed to brands until F2. P16h done.** **Category reviews and Promo rules** (P16-6) |
| **P16i** BE | L | **Left for now (IW-D60, 2026-11-29).** **KeHE and UNFI sales** (P16-5). The preview names the months it replaces and how many rows each holds now |
| **P16j** admin | S | **COMMITTED BE 7d01a6e9e + caboodle.admin fc1e722.** Settings: "Brands can import" and the per-import switches, and each organization's AI (on or off, imports a day; P16c's endpoints). Imports and Usage: an organization column and filter |
| **P16k** web | L | **P16k1 COMMITTED caboodle.web b3c63577: the screens; P16k2 COMMITTED caboodle.web eb423521: menu, entry points, browser run.** **The wizard on the brand pages** in a caboodle.web worktree (P16-13): upload with the one-line AI notice, the import page, recipe review, names, preview, results and saved recipes. A menu item, and "Use the Import Wizard" beside each existing upload |
| **P16l** web | M | **P16l COMMITTED caboodle.web e88dafc9.** **The promotions screens** (questions, deals, calendar) |
| **P16m** paid | S | Claude on synthetic files for the ten new imports: Haiku 5.5 twice each and one messy file. About $0.04–0.06, cap $0.10, on "run the paid check" |

**Each import's own permission (P16-4):**

| Import | Module · action |
|---|---|
| Products, Categories, Price lists | `categories-products-pricing` · Import (as their uploads today) |
| Promo rules | `retailers` or `distributors` · Import (what its handler asks) |
| KeHE / UNFI / SPINS (both) | `kehe` / `unfi` / `spins` · Import |
| Monthly report actuals | `monthly-report` · Import |
| Category reviews | `category-review` · Import |
| Simple promotions | `approved-promotions` · Create |

**Decisions (recommendation first):**

- **P16-1 Timing:** build now and ship switched off. Open to brands once the pilot is proven, one brand first.
- **P16-2 Who:** everyone on a brand's pages: the brand's people, and a brokerage's people working in that brand. The same check on the brand covers both. The broker pages are P17.
- **P16-3 Which imports:** the 12 above. Contacts and Banner SKUs have no upload on the brand pages, so they stay admin-only. The 5 file uploads stay as they are.
- **P16-4 Products, Categories and Price lists go through the brand's own importers**, not the master-data ones.
  - The importer takes the brand from the request, so nothing can reach another brand even if the wizard went wrong.
  - Results match today's uploads: prices are added with their date, not overwritten, and products are matched within the brand.
  - It costs the adapter (P16d) and three brand targets.
  - The alternative is the master-data targets with the brand fixed. They are built already, but they overwrite prices, re-price promotions and match products across brands.
- **P16-5 KeHE and UNFI: include them**, which reverses IW-D11. CS-1276 hasn't started (L9).
  - They are wizard targets on today's importers. CS-1276 can later switch the handoff to its own pipeline (IW-D11's seam).
  - The Distributor sales report upload already reads the distributors' own report files as they come, and fills the same tables, so it stays as it is.
  - **Alternative:** leave all three to CS-1276.
- **P16-6 Promo rules:** build the target, with the banner checked within its retailer and rules already there left out. Keep it off for brands until F2 is decided: today any signed-in person can change the rules every brand shares.
- **P16-7 Imports that only add rows** (both SPINS, Category reviews, Promo rules): the wizard leaves out rows already there and says how many, so the same file imported twice doesn't double the data. The importers themselves don't change.
- **P16-8 Monthly report actuals:** into the sandbox, as the screen does today.
- **P16-9 Simple entries:** on the brand pages, the wizard's Simple promotions import (calendar or table to promotions) is the promotions import. The grid's own Excel fill stays.
- **P16-10:** a brand user never sees another brand's names or records.
- **P16-11 AI:** off per organization by default, 20 AI imports a day, the AI notice on upload, no dollars. Messy files follow the platform switch.
- **P16-12 Saved recipes:** shared within the organization for that brand. Admins' recipes stay admin-only.
- **P16-13 caboodle.web worktree:** `D:\Fork\Caboodle FE Repository\caboodle.web-import-wizard`, branch `feature/CS-1292-import-wizard`, from `origin/develop`.
  - Never touch the main checkout (someone's CS-1601 branch).
  - Checks: `npx tsc --noEmit`, ESLint on the changed files, `yarn build:dev`, Jest for new helpers, and a browser run with a local brand account and a brokerage account.
  - No new packages; the missing colour tokens go into caboodle.web's Tailwind config.
- **P16-14 The existing uploads stay** until the wizard is proven on the brand pages. Removing them is a later decision.
- **P16-15:** admins see brand imports in Imports and Usage but can't change them.

**Risks:**

- **KeHE, UNFI and Monthly report actuals replace data.** A wrong recipe could replace good rows. The preview names what will be replaced and how much, and confirming says so.
- **Large sales files** may pass the wizard's limits (50 MB, 200,000 rows). The real sizes are checked in P16g and P16i; the brand's own upload size setting still applies. P16g: a one-period SPINS file fits (L40).
- **The module list is shared with Ask Caboodle's branch** (`ModuleSlugs`, the module catalog seed): expect small merge conflicts. The catalog is loaded by an admin-run setup action, which adds a release step.
- **Release order:** the caboodle.web PR goes after the backend, as caboodle.admin's does.

**Proposed commits:** `CS-1292: Import Wizard P16a - …` (BE, admin and web alike); docs `Update - Import Wizard docs - …`.

### P17 — The broker side · approved 2026-11-30 (IW-D61, all recommendations)

**Asked 2026-11-30:** the imports on a brokerage's own pages (no brand chosen). Inside a connected brand a brokerage already has everything P16 built. A brokerage's own pages upload in two places: **Category reviews** (the brokerage's own) and **Distributor APL** (one file for many brands). The file repository holds documents, not records.

**What is new for the engine:** a third level beside the platform and one brand: a brokerage's own imports (its organization, no brand). Today an import with no brand counts as a platform import (lists and saved recipes), and the AI gate checks an organization's AI switch and daily cap only when the import has a brand; both must tell a brokerage's own imports apart.

| | Size | What |
|---|---|---|
| **P17a** BE | M | **P17a COMMITTED BE 985e3df2c.** **The brokerage level.** Imports, lists, saved recipes and admin views keep platform, brokerage and brand apart. The Import Wizard module for brokerages (a broker module in the catalog; the seed runs again, L36), a platform switch "Brokerages can import" (off) and a per-import "Open to brokerages" (off). On the brokerage's own pages a person needs the module on the brokerage and the import's own permission; refused in support access. The organization's AI switch and daily cap apply as for brands. **Category reviews** for the brokerage: the brand pages' target with the brokerage's own catalog, no brand, its existing reviews checked, the same import job as its upload |
| **P17b** BE | M | **P17b COMMITTED BE a876ad8f0.** **Distributor APL** through its importer, run in the request as the person who confirmed (as P16d). The preview says what it will do: the warehouse by name; the UPC must be a product of the brokerage's brands; item code and both costs required, above 0; a warehouse and UPC already listed is changed, otherwise added; the last row of a warehouse and UPC wins. The wizard writes the UPC so the importer finds the product and the row already there (L45) |
| **P17c** web, admin | M | **P17c COMMITTED 2026-11-30 (web `12c3fc09`, admin `de1b9b1`).** caboodle.web: the wizard's pages at the brokerage's own level (`/{brokerage}/import-wizard`, which the brand-route rewrite already sends to the wizard's pages; the page tells a brokerage from a brand by the organization's type), the broker menu item, and "Use the Import Wizard" under both uploads. caboodle.admin: the Brokerages switches in Settings (Imports and Usage already show the organization). Browser run as a brokerage<br>**P17c COMMITTED 2026-11-30 (web `12c3fc09`, admin `de1b9b1`):** caboodle.web: on a brokerage's own pages (its own address, or doubled by the rewrite) the wizard sends no brand and offers the brokerage's imports; the broker menu's Management has "Import Wizard" (company module); "Use the Import Wizard" under the Distributor APL upload and the Category Review upload (company module there, the brand's import on brand pages); icons for both imports. Fixed on the way: the workspace route resolver sent `/{brokerage}/import-wizard/…` to the dashboard (the wizard joins Pipeline as a doubled brokerage page); the wizard waits for `/me/access` before asking (until then the doubled address read as a brand: 403); the upload hook kept the brand of its first render. caboodle.admin: a Brokerages group in Settings ("Brokerages can import", one switch per import that can be opened to brokerages, "Brokerage pages only" notes, the turning-off prompts); the Imports list's For column shows the organization for brokerage imports. **Checks:** web eslint clean, tsc 2,123 (baseline), 90 + 1 suites / 1,851 tests green, `yarn build:dev` passes; admin tsc and eslint clean, `yarn build:dev` passes. **Browser run as heather** (local API, caboodle_iw, $0): the menu item 1; the APL upload's entry 1, the wizard opened with Distributor APL picked, a 2-row file reviewed (5 of 5 fields), previewed (2 to import, 2 new), cancelled; a category reviews file the same (1 to import), cancelled; the Category Review upload's entry 1, linking to the brokerage's import; in a brand the wizard still sends the brand (8 imports offered); no page errors, no failed calls. Admin screens not yet seen in the browser (the admin profile's sign-in expired). |
| **P17d** paid | S | Optional: Claude on the two files, on "run the paid check" with the cost stated<br>**P17d RUN 2026-11-30 ($0.0013 of a $0.10 cap):** the two brokerage files through the running wizard as heather (local API, caboodle_iw), Claude on for the demo (platform AI and messy files on; AI on, 20 a day, for the two demo brands and the brokerage; scratchpad `iw-demo-ai-on.ps1` / `iw-demo-ai-off.ps1`). 2 recipe calls on Haiku 5.5, both OK: Distributor APL 5 of 5 fields, preview 2 to import (2 new); category reviews 4 of 8 (the 4 the file has), preview 1 to import; both cancelled. The review shows "Recipe by Claude" with its reasons. No page errors, no failed calls. |

**Each import's own permission (P17-2):** Category reviews: `category-review` · Import on the brokerage (as its upload); Distributor APL: `distributor-apl` · Import (as its upload, across the brokerage's brands).

**Decisions (recommendation first):**
- **P17-1 APL rows for another brand:** a UPC that isn't a product of the brokerage's brands is refused with the importer's reason, as today.
- **P17-2 Who:** the Import Wizard module on the brokerage and the import's own permission; nobody in support access.
- **P17-3 Switches:** "Brokerages can import" off; each import off for brokerages until switched on.
- **P17-4 Saved recipes:** shared within the brokerage at its own level, apart from those kept per brand.
- **P17-5 AI:** the brokerage organization's AI switch (off by default) and daily cap, as for brands.
- **P17-6 The APL importer's limits (L45, L46):** the wizard works around the UPC matching; the shared APL list is reported, not changed.

**Not included:** L14 (the onboarding checklist's broker sheet: people and invitations, not an import); KeHE, UNFI and Distributor sales (P16i, left for now).

### P18 — Understanding the file: many sheets and layouts for one import, Simple promotions first · plan written 2026-12-01, decisions pending

**Asked 2026-12-01 (owner, IW-D63):**
- A brand user picks **one** import and drops a file. The wizard works out the file's structure (its sheets, where each table is, how the sheets and columns relate) and maps it to that import's template.
- **Several sheets feed one import.** Examples: one sheet per product; each product as a block of columns, with the same columns under each product's name.
- **Cover as many layouts as we can**, by design rather than by collecting sample files.
- **Say what the wizard understood.** The Recipe step gets an explanation, closed by default.
- **Start with Simple promotions.**
- **Every import's fields are named exactly as its template, or the page that creates the data** (L47). On the demo the promotions import showed "Account" and "Account type"; brand users don't know those words.
- **Not in P18:** several imports from one file (Categories + Products + Price lists from one workbook). Left for now.

**Found** (BE `a876ad8f0`, caboodle.web worktree `feature/CS-1292-import-wizard`):

- **The Simple Entries page** (caboodle.web `components/simple-entries`):
  - **The grid:** one row per banner × product, from the brand's banner SKUs (APL).
  - **Read-only columns:** Retailer, Banner, Category, Product Name, UPC, Item Status.
  - **EDLP (all year):** Y/N, Event Name, Everyday Allowance.
  - **Twelve month groups** (Jan–Dec), each with Event Name, Start Date, End Date, OI%, MCB %, Scan $, TPR $, Ad/TPR Fees $, Comments.
  - **Above the grid:** **Promotion Title** (required) and **Plan year**.
  - **The page's own Excel round trip** (export, fill in, import back by a hidden row key) stays as it is. The page's export is itself a "month blocks" layout: a merged month row above the column row.
  - A flat upload template (`SIMPLE_ENTRY_TEMPLATE_COLUMNS`: Promotion Title, Banner, UPC, Event Name, Start Date, End Date, Fee or Notes) is declared in the model but unbuilt and unused.
  - **An EDLP row** saves one all-year event per banner × product, with Everyday Allowance required.
- **The wizard's Simple promotions target** (`TradeSpend.SimplePromotion`) has **25 fields of its own**, most of them not on the page: Brand, Plan Year, **Account**, **Account type**, Month, Month year, Month note, Deal, Event name, Start/End date, OI/MCB/Scan/TPR, Ad/TPR fees, Fees, Status, Submitted on/by, Dates running, Slotting fees, Deadline, Notes, Product UPC.
  - They were made for reading calendars (PR0–PR3).
  - EDLP deals are held for review, never saved as EDLP events.
  - Distributor accounts make a separate "distributor promotions" promotion, which the page doesn't have.
- **The recipe reads one table on one sheet** (`Layout = Table`), or calendar blocks down each sheet (`Layout = Blocks`, one calendar's shape, PR1).
- **The layout detector (P2b) already recognises** two-row headers, totals, repeated headers, hidden rows, forms, calendars and several table sheets. The recipe can't run most of these.
- **Claude's notes:** up to five short sentences ("Recipe by Claude"), about the column choices only.

**The layout catalog** (what "as many as we can" means). Each layout is a named shape the engine runs, so Claude picks a layout and fills in its parts; it never describes the file in free text. Layouts combine (one messy sheet per product = 5 + 2).

| # | Layout | Today | In |
|---|---|---|---|
| 1 | Plain table | ✅ | — |
| 2 | Messy table: titles, two-row or merged header, totals, repeated headers, hidden rows, grouped rows (fill down) | ✅ | — |
| 3 | Column headers are values (a price per distributor) | ✅ columns to rows | — |
| 4 | Repeated column groups side by side (main contact + team) | ✅ column groups | — |
| 5 | **One sheet per product** (or per retailer, month…): the same table on each sheet; the sheet's name or a title cell gives a field | ❌ | P18b |
| 6 | **Column blocks:** a (merged) row above the header names each block (a product, a month), and the same columns repeat under each (L48; the page's own export) | ❌ | P18c |
| 7 | The same table split across sheets by month, retailer or region | ❌ | P18b (as 5) |
| 8 | Section lines inside a table ("Kroger" alone on a line, then its rows) | ❌ (fill down covers part) | P18d |
| 9 | A value in a title cell for the whole sheet ("Effective 1/1/2027") | ❌ only a typed value | P18b |
| 10 | Sideways table: one record per column, fields down the rows | ❌ | P18d |
| 11 | Form or card: one record per sheet or block, label and value pairs | ❌ | P18d |
| 12 | Calendar blocks (promotions) | ✅ one calendar's shape | kept |

A layout outside the catalog gets a plain **"The wizard can't read this layout"**, never a guess. The person can map a sheet by hand or fix the file.

**Packages** (each with its own short plan first, as always):

| | Size | What |
|---|---|---|
| **P18a** BE | L | **P18a COMMITTED 2026-12-01: BE `ec6283ea4` + `7a285f155`, web `9f898547`, admin `ced68e8`.** **Simple promotions on the page's own fields (L47).** The fields become, with the page's labels exactly: **Retailer, Banner, Category, Product Name, UPC, EDLP (Y/N), EDLP Event Name, Everyday Allowance, Event Name, Start Date, End Date, OI%, MCB %, Scan $, TPR $, Ad/TPR Fees $, Comments**. **Promotion Title** and **Plan year** are given once for the import, as on the page. **Month** comes from the Start Date or from a month block, not from a field. **No Account, Account type, Deal, Status or Fees fields:** the file's reading aids become **steps** on the page's fields: "read from deal text" for OI% to Ad/TPR Fees $ ("15% OI + $0.50 scan"), "dates from text" for Start/End Date ("5/1-5/14", "all month"), Combine into Comments (notes, slotting, deadline), and a skip rule for statuses. **EDLP rows** save one all-year event, as the page does. The calendar files of PR1–PR3 are read again under the new fields (regression). **A free check for every import:** its field names equal its template's columns, or its page's labels |
| **P18b** BE | M | **P18b COMMITTED 2026-12-01: BE `7b216f08c`, web `9789f45f`, admin `99211c4`.** Source kinds `SheetName` and `Cell` (a cell above the data, read on each sheet; validator: a cell such as B1, above the first data row; not in block recipes); the detector gives each table sheet its `SameTableSheets` (same header rows, same column headers), prefers a sheet whose table repeats, and asks for a choice only when the suggested table doesn't repeat; proposed recipes (Claude's, ask-again, the starter) read those sheets (`AlsoSheets`); the preview's `RecordsBySheet`. Screens: "The sheet's name" and "A cell on each sheet" sources, "Also read these sheets" in the table drawer, "+ N more sheets with the same columns" on the table line, "From each sheet" in the preview. Checks: BE 11,648 green; web tsc 2,123 (baseline), wizard Jest 51 + 1 suites green; admin tsc 0. **Several sheets, one import** (layouts 5, 7, 9). The recipe lists the sheets it reads, all with the same table. New sources: **the sheet's name** and **a cell** (the same cell on each sheet, such as B1). Sheets with another layout are listed as left out, each with its reason. The preview counts rows per sheet |
| **P18c** BE | M | **P18c COMMITTED 2026-12-01: BE `5fba7f179`, web `fec596c2`, admin `619f701`.** Shape `ColumnBlocks` (`NameRow`, `FirstColumn`, `BlockWidth`, `BlockCount`, `Roles`): each filled block of a row is one record; `group` is the block's name (merged cells read from their first cell), `groupMonth` its month when it is one (Jan, January, Sept, February 2027); empty blocks make none; checked (name row above the data, roles distinct, within 200 columns) and described. Promotions: a product name the APL doesn't have as written is a **Product question** with suggestions (answer kind Product), not held. Screens: the shape chip names the blocks; the product question picks a suggested product or leaves it out. Tests: the page's own month-block export and the owner's product-block layout both read right. **Column blocks** (layout 6, L48). The block row sits above the header. Each block makes its own record, and the block's name feeds a field (Product Name, or the month). Merged cells are spread across their block. Product names that aren't written as Caboodle writes them go to the Names step, with suggestions (P13a) |
| **P18d** BE | M | **The rest of the catalog** (layouts 8, 10, 11): section lines, sideways tables, forms. Built after P18g shows they hold up, or put off |
| **P18e** BE + AI | M | **Understanding, then mapping.** For a plain one-sheet file nothing changes (the detector + Haiku, about $0.001). For several sheets or a messy file, Sonnet sees every sheet's samples (first 30 and last 10 rows each, up to 20 sheets) and answers in one call: **the layout** from the catalog (sheets, header, blocks, sources), the field mapping, its **reasons** and what it is **not sure of**. An answer outside the catalog comes back as "can't read this layout". The explanation is built from two parts. **What the wizard reads** is written by the wizard from the recipe itself, so it always says what will run: sheets used and left out, where the table is, what one record is, how many. **Claude's reasons and doubts** are Claude's |
| **P18f** web + admin | M | **The screens.** "**How the wizard reads your file**" in the Recipe step, **closed by default**, with the explanation above. The sheets line (used / left out, with reasons). The block row on the table line. The new promotions fields and the Promotion Title / Plan year inputs. In caboodle.web (brand pages) and caboodle.admin |
| **P18g** free | M | **The layout test suite.** A generator makes files for every layout in the catalog × Simple promotions (then each other import), plain and messy, with the answer known. The engine must read each exactly right (no AI). Built alongside P18a–P18c, one layout at a time |
| **P18h** paid | S | Claude on the suite: Haiku and Sonnet on each layout for promotions, plus the owner's promotions file from demo day (L48) as the one real check. About $0.10–0.20, cap $0.25, on "run the paid check" |

**Approved 2026-12-01 with all recommendations (IW-D64); the owner asked for P18 to be built in one go, piece by piece, each committed when green.**

**P18a short plan (2026-12-01):**
- **Fields, as the page labels them:** `[*] Brand` (admin only, as P18-2), `[*] Plan year`, `[*] Retailer`, `Banner`, `Category`, `Product Name`, `UPC`, `EDLP Y/N`, `EDLP Event Name`, `Everyday Allowance`, `Event Name`, `Start Date`, `End Date`, `OI%`, `MCB %`, `Scan $`, `TPR $`, `Ad/TPR Fees $`, `Comments`. Promotion Title is the existing promotion name setting, shown as "Promotion Title".
- **"Read from the file" inputs** (the reading aids: Month, Month year, Month note, Deal, Fees, Status, Dates running, Submitted on/by, Slotting fees, Deadline, Notes) stay in the engine. They are marked `readsInto` with the page fields they fill, and the screens show them under the page fields as "Read from the file", never as fields of their own. Account and Account type go.
- **Matching:**
  - Retailer is matched as Account was (a banner name is accepted). A distributor there is not imported (P18-3).
  - Banner is matched within the retailer. Category and Product Name narrow the APL lines, and UPC comes first.
  - A name that isn't on the brand's APL holds the deal with its reason.
- **EDLP:** a row with EDLP Y/N = yes and an Everyday Allowance above 0 saves one all-year event per line, as the page's rows do (`IsEdlp`, `EverydayAllowance`, the row's event name). The same EDLP given twice for a line is kept once; two different ones clash. A row with only EDLP values is not held as "nothing to read".
- **Comments** from the page field come first, then what the file's other notes add.
- **Checks:** the existing promotions tests under the new names; new tests for Banner, Category, Product Name, EDLP, a distributor left out, and the field-name check for every import.
- **Not in P18a:** Claude for promotions recipes (P18e); the local "Demo promotions" saved recipes are archived by a local script (P18-6).

**Order:** P18a → P18b → P18c → P18e → P18f → P18h, with P18g growing alongside. P18d after P18h shows the rest holding up. Once promotions pass, the layouts are open to every import (they're the engine's, not the target's), each import with its own small paid check.

**Decisions (recommendation first):**

- **P18-1 Promotions fields:** exactly the Simple Entries page's labels (above).
  - Item Status is not imported, because the page reads it from the APL.
  - Promotion Title and Plan year are given once per import. The Promotion Title is typed or taken from the file's title cell, and the wizard suggests "{year} promotions (imported)".
- **P18-2 Brand:** on brand pages it's the page's brand (as P16b). The admin's import keeps **Brand**, picked for the whole file or taken from the sheet name. It is the one field that isn't on the page, because the admin has no Simple Entries page.
- **P18-3 Distributor deals:** the page has none. Rows whose retailer is a distributor are left out, with the reason "Simple Entries holds retailer deals". Alternative: keep distributor promotions as an admin-only extra.
- **P18-4 Blanks, as the page's rows:**
  - Retailer is required.
  - A blank Banner means every banner of that retailer on the brand's APL.
  - A blank Product Name and UPC means every product at those banners, in the Category when one is given.
  - A banner × product not on the APL is left out with its reason (the page shows only APL rows).
- **P18-5 Reading aids are steps, not fields:** deal text, date text, status filter, comments from several columns.
- **P18-6 Saved promotions recipes made before P18a** (only the local "Demo promotions" ones) are archived. The new fields would not fit them.
- **P18-7 A fixed catalog of layouts plus the explanation.** The wizard writes the structure lines; Claude writes only its reasons and doubts.
- **P18-8 Unknown layout:** say so plainly. The person maps a sheet by hand or fixes the file.
- **P18-9 Sheets:** one import reads every sheet with the same table. Sheets with another layout are listed as left out. Up to 50 sheets.
- **P18-10 What Claude sees for several sheets:** the first 30 and last 10 rows of each, up to 20 sheets, credential-looking cells blanked (as today). About 3–6 cents a file on Sonnet. The organization's daily cap and the monthly budget apply.
- **P18-11 Several imports from one file:** left for now (IW-D63).
- **P18-12 Testing:** the generated suite (P18g) instead of collected samples; the owner's L48 file as the real check.

**Risks:**

- **P18a changes the fields of a target that is already built and tested** (about 800 promotions tests). The PR1–PR3 calendar files are the regression: they must read the same deals under the new fields.
- **Several sheets multiply rows.** The 200,000-row limit counts all sheets together.
- **A wrong block or sheet guess moves values to the wrong product.** The explanation, the per-sheet counts and the preview's records are how a person sees it before Import.

---

## 4. Order and milestones

| Milestone | After | What you can see |
|---|---|---|
| **M1** | P4 | A Contacts file imported end to end through a hand-written recipe. Engine, checks and handoff proven, no AI |
| **M1b** | PR3 | Simple promotions imported from a calendar file, the first target with no existing importer (IW-D22) |
| **M2** | P6 | Clean files get an AI recipe |
| **M3** | P7 | Messy files get an AI recipe from the sandbox |
| **M4** | P9 | The admin screens |
| **M5** | P10 | Measured quality and cost, then the pilot |
| **M6** | P16 | Every import on the brand pages through the wizard, for brand users and brokerages working in a brand |
| **M7** | P17 | The broker pages' imports (outline) |
| **M8** | P18 | Simple promotions on the Simple Entries page's own fields, read from files with one sheet per product or products as column blocks; "How the wizard reads your file" in the Recipe step |

The plain code comes first (P1–P5), so most of the work is tested before any AI money is spent. Sizes S / M / L are relative effort, not time estimates.

---

## 5. Risks and how they're handled

| Risk | Handling |
|---|---|
| DataHub ↔ Intelligence reference cycle | Price adapter in the API host (P6). No Ask Caboodle file changes |
| The other session's database | Own `caboodle_iw` (P0) |
| Migration conflicts when `feature/ask-caboodle` moves | Few wizard migrations. On a merge the snapshot is regenerated; the owner manages merges, as for Ask Caboodle |
| Large files and memory | Readers stream; the engine works row by row; limits are checked before parsing |
| `.xls` needs the code-pages encoding provider | Registered once in P2 |
| The SDK on net6 (System.Text.Json 10 warnings) | Already known from Ask Caboodle; no new risk |
| Code execution or the Files API not enabled for our key | Found by the P7 live smoke. The simple path works without it |
| Wrong brand name in Organization Name | A brand picker offers the value; the importer still rejects unknown names |
| AI answers differ from run to run | The recipe is saved and reused. Checks catch a bad recipe. AI never approves |

---

## 6. Decisions in this plan (approved 2026-11-22, all as recommended)

| # | Decision | Recommendation |
|---|---|---|
| PL-1 | Database for the worktree | Own copy `caboodle_iw`, so the other session's database is never touched |
| PL-2 | Commit message format | `CS-1292: Import Wizard P<n> - <what changed>`, one line, no trailer, matching develop's `CS-xxxx: …` style |
| PL-3 | How the wizard reaches the shared price list | Adapter in the API host. The alternative, moving `ModelPrices` to a shared project, changes Ask Caboodle files |
| PL-4 | Contacts `Organization Name` | A brand picker as a file-level value, or a column when the file has it |
| PL-5 | When the screens come | After P8 as listed. **Alternative:** right after P5, so you can click through M1 and saved recipes before the AI packages |
| PL-6 | Session list | Your own sessions by default, with an "all" filter for platform admins |

---

## 7. Docs to keep current

- **This plan:** §8 status after each package.
- **The decisions log:** new IW-D… for anything decided during a package.
- **The follow-ups file:** anything found along the way.
- **BE `docs/ImportWizard-FE.md`:** from P4.

---

## 8. Status

| Package | Status | Commit |
|---|---|---|
| P0 Setup | **done 2026-11-22.** Worktree on `feature/CS-1292-import-wizard` at `0d09ed0e3` (clean). `caboodle_iw` is a 4.6 GB copy (164 tables, 213 migrations, last `20261121143848_AddAskCaboodleSyncBatchGrants`). Baseline: build 0 errors (3,405 existing warnings, 96 s); tests **10,525 passed** in 17 projects, 0 failed (54 s). The API check against `caboodle_iw` passed (7 connections, none to `caboodle_dev`) | none (no BE changes) |
| P1 Foundation | **Done 2026-11-22** (IW-D17). Six tables in migration `20261122143458_AddImportWizard`, applied to `caboodle_iw` only (`caboodle_dev` untouched). Session states and their allowed moves; settings with defaults (wizard off); options; target registry with Contacts (9 fields) plus a drift check. **10,682 tests green** (157 new); new-code coverage 98.1 %; no new warnings. The opt-in database round trip passes on `caboodle_iw` | `163441e58` |
| P2 Upload, reading, detection | **Done 2026-11-22.** P2b committed `ace3b0822`: the layout detector (tables, two-row headers, totals, repeated headers, content below, hidden or filtered rows, hidden columns, forms and calendars, several table sheets) and the preview. Layout schema v2. Checked against the owner's 5 samples: every fact asserted in the opt-in sample test. **10,792 tests green**, wizard coverage 97.2 %. **P2a committed `225323642`** (2026-11-22); owner sample files reviewed the same day, before P2b. P2a: Covers endpoints, upload with its size guard, type checks, the ExcelDataReader reader (CSV too), the workbook scan and the analysis job (ends in RecipeReview with a sheet summary). It also makes the session status a concurrency token (empty migration `ImportWizardSessionStatusConcurrency`, applied to `caboodle_iw` only). **10,766 tests green**, wizard-code coverage 97.1 %, no new warnings. P2b (detector and preview) follows the P2a commit | — |
| P3 Recipe engine and checks | **Done 2026-11-23.** **P3b committed `638d68c17`** (IW-D25, IW-D26). Covers:<br>• row shaping: column groups, stacked cells with the line-up check (phone and title may be left blank with a warning, Q56 option B), columns to rows with the header split, fill down, same-layout sheets, distinct records<br>• the plain-sentence description and a strict recipe reader<br>• three endpoints: save recipe, preview (stores the generated file and its hash), back to review<br>**10,952 tests green**, wizard coverage 98.0 %, no new warnings; the API starts on `caboodle_iw`. On the real contacts sample, a hand-written recipe writes 22 of 24 rows (94 contacts) and rejects 2.<br>**P3a committed `80c0fdedd`** (IW-D24): recipe model, validator, engine core, typed records, the template writer with its round-trip check, and the core checks | `80c0fdedd`, `638d68c17` |
| P4 Handoff (M1) | **Done 2026-11-23, committed `ac2c32f24`** (IW-D27). **Milestone M1 reached.** Covers:<br>• `POST sessions/{id}/confirm`: an `ImportJob` as the master-data route makes it, then the importer's background job; safe to repeat, and two confirms at once start one import<br>• the session follows the job to Completed, CompletedWithErrors or Failed, with the importer's counts, message and error-file link<br>• the preview checks brand names as the importer does, and stores a CSV of every skipped, rejected or warned row<br>• BE `docs/ImportWizard-FE.md`<br>**M1 passed** on `caboodle_iw`: a synthetic contacts file went through save recipe → preview → confirm → the real importer. 3 contacts imported, the duplicate email refused, the session ended CompletedWithErrors, and every row was removed afterwards. **10,980 tests green**, wizard coverage 98.0 %, no new warnings, no migration, no existing import file changed; the API starts on `caboodle_iw`. The real contacts file against `caboodle_iw`'s brands: 9 of 24 brand names not found | `ac2c32f24` |
| PR0–PR3 Simple promotions (IW-D22) | **PR0 done 2026-11-23**: rules agreed, all as recommended (IW-D28, [sample review §5](import-wizard-sample-files-review.md#5-promotion-import-rules-pr0-iw-d28)); PR1–PR3 come before P5.<br>**PR1 done 2026-11-23, committed `809d1b9f4`** (IW-D29):<br>• a second recipe layout, `"layout": "Blocks"`, with the `BlockValue` source<br>• the block reader: rows matched by label, one record per block × month with a deal, every record pointing at its cell<br>• checks and notes (a month twice, header notes, blocks without months, unread labels, cells beside the months, hidden sheets)<br>• the detector reports calendar blocks; layout schema v3<br>• the FE contract updated<br>On the owner's file: 360 blocks on 30 visible sheets, 861 deals read. **11,001 tests green**, wizard coverage 98.2 %, no new warnings.<br>**PR2 plan approved 2026-11-23** (IW-D30), in two commits.<br>**PR2a done 2026-11-23, committed `3143d9110`:**<br>• the promotions target `TradeSpend.SimplePromotion` (24 fields, handoff `Command`; confirm refuses it until PR3; `canConfirm: false` in the targets list)<br>• the deal reader (grammar, fees row, dates, status groups, event name, comments) and value columns that must agree with the text<br>• percentage fields and the `Percent` step; block `titleCells`; the detector's `titleRow`; `fileNameYear` from the file name<br>• a sheet over the column or row limit is left out instead of refusing the file (the second sample file was refused before)<br>• the opt-in sample test no longer writes sheet names, and checks the second file's shapes<br>• the FE contract updated<br>On the owner's promotions file: 853 deals made into records (7 blocks without a title and 1 month twice rejected); **315 read (37 %)**, 538 held (largest: a number left unread 258, "% TPR" 42, EDLP 42, "% scan" 30, dates starting outside their month 29). Titles sit two rows above the anchor; column A of that row says Retailer (772 deals) or Distributor (81). **11,113 tests green** (112 new), new and changed lines 98.2 % covered, no new warnings, no migration; the API starts on `caboodle_iw`.<br>**PR2b committed 2026-11-23 as `cf436c6e4`** (IW-D31):<br>• brand and account names matched by rule (answers, distributor prefix with parents, banner then retailer, note trimmed, DataHub retailer aliases) or asked once with suggestions; a pick list endpoint<br>• deals spread over the brand's APL lines in a retailer and a distributor promotion per brand; clashes held; status switch; name templates and names already used<br>• the plan stored as JSON with its hash; the preview's `promotions` part; the rows file lists every deal not imported<br>• TradeSpend.Application: the APL adapter on the save path's own query, and the plan → create-path rows mapping, proven against its validator<br>• the FE contract updated; the database launcher shows the new counts<br>**On `caboodle_iw` with the owner's file** (read only): 14 of 25 sheet brand names matched, 11 asked; titles matched by name 40, distributor 13, DataHub alias 11, note trimmed 4; 48 asked; 20 with no APL lines; 97 deals planned into 18 promotions for 10 brands (6,334 lines, 16,161 events). **11,149 tests green** (36 new), new and changed lines 99.7 % covered, no new warnings, no migration; the API starts on `caboodle_iw`.<br>**PR3 plan approved 2026-11-23** (IW-D32), in two commits.<br>**PR3a committed 2026-11-23 as `26b8634b5`:**<br>• the create path shared by the screen and the wizard (`SimplePromotionCreator`); the wizard's writer in TradeSpend.Application<br>• the save checks in every promotions preview and again at confirm; a refusal saves nothing<br>• confirm for promotions, then a background job saving one promotion at a time as the person who confirmed; results in `savedPromotions`<br>• table `ImportWizardSavedRecords` (migration `20261123095838_AddImportWizardSavedRecords`, on `caboodle_iw` only) for the results and the repeat rule<br>• the FE contract updated; the database launchers show the new table and counts<br>**Milestone M1b reached** on `caboodle_iw` (in-process, files in memory): a synthetic calendar for one brand (a retailer and a distributor block, 3 deals) previewed into 2 promotions with 238 lines and 252 events, confirmed and saved; the database held 2 promotions and 252 events, stamped with the confirming user; the repeat rule then refused both; everything was removed afterwards. **On the owner's file** (read only): all 18 planned promotions pass the save checks; no brand refused. **11,192 tests green** (43 new), new and changed lines 98.2 % covered; one new warning, the generated migration's CA1505 (as on 107 other migrations); the API starts on `caboodle_iw`.<br>**PR3b plan approved 2026-11-23** (IW-D33). **PR3b committed 2026-11-23 as `5c06c4d51`:**<br>• answers for single deals in the recipe (`promotions.deals`): typed values, checked as any deal, or leave-out<br>• a deals file with every preview, and `GET sessions/{id}/promotion-deals` to page through it<br>• the FE contract updated<br>**M1b again** on `caboodle_iw`: the calendar gained a deal the wizard holds ("BOGO"), answered with typed values; 4 deals planned, 266 events saved (14 from the typed deal), all removed afterwards. **On the owner's file** (read only): with the 125 held deals left out, all 125 become LeftOut; with them typed as 1 % OI, 113 become Planned and 12 NotImported (status), none held, events 16,161 → 18,386; no answer problems; the deals list holds all 853 deals. **11,207 tests green** (15 new), new and changed lines 97.8 % covered, no new warnings, no migration; the API starts on `caboodle_iw`.<br>**PR0–PR3 done. Next: the P5 plan** | `809d1b9f4` (PR1), `3143d9110` (PR2a), `cf436c6e4` (PR2b), `26b8634b5` (PR3a), `5c06c4d51` (PR3b) |
| P5 Saved recipes | **P5 plan approved 2026-11-23** (IW-D34), in two commits.<br>**P5a committed 2026-11-23 as `0a060be2e`:**<br>• the layout signature (table: sheet, header rows and texts; calendar: anchor, label column, labels)<br>• saving a recipe for reuse after a clean preview, and new versions (same layout and organization)<br>• list, get with versions, rename, archive and restore<br>• use count at confirm<br>• the FE contract updated<br>**On `caboodle_iw`:** M1 now runs the real analysis job; after the import, its recipe was saved for reuse (version 1, one version stored, listed) and removed afterwards. **11,226 tests green** (19 new), new and changed lines 97 % covered, no new warnings, no migration; the API starts on `caboodle_iw`.<br>**P5b committed 2026-11-23 as `3575066f2`** (IW-D35):<br>• a saved recipe that fits an uploaded file is applied and previewed during the analysis; the session goes straight to Preview when it can import, or to RecipeReview with what is left to do<br>• the preview's work shared by the preview request and the analysis job; the job runs as the uploader (L22 fixed)<br>• the matches list and switching; another organization's value maps checked before any preview; the session's `savedRecipe` part<br>• the FE contract updated<br>**M1 extended on `caboodle_iw`:** after the first import saved its recipe, a second contacts file with the same header found it at upload and reached Preview on its own (recipe version 1, 4 records); confirmed, 3 contacts imported, the saved recipe's use count 1; everything removed afterwards. M1b unchanged and green. **Sample files** (read only): all 6 have a signature that is the same when read again; the two onboarding checklists (one template) share one, the other four are distinct. **11,240 tests green** (14 new), new and changed lines 98.5 % covered, no new warnings, no migration; the API starts on `caboodle_iw`.<br>**P5 done. Next: the P6 plan (AI, simple path)** | `0a060be2e` (P5a), `3575066f2` (P5b) |
| P6 AI simple path (M2) | **P6 plan approved 2026-11-23** (IW-D36), in two commits, then P6c (held-deal suggestions) with its own short plan.<br>**P6a committed 2026-11-23 as `bccb23ee8`:** the Claude client (Anthropic SDK 12.55.0 in DataHub, Ask Caboodle's key), the gate (AI switch, key, priced model, session caps, monthly budget, organization's daily cap), the ledger with session totals, the 50/80/100 % alerts to Ask Caboodle's alert list, and the host adapters for prices and alerts. Nothing calls it yet: no change users can see.<br>**On `caboodle_iw`:** the gate's two ledger queries ran on the real table (the month's spend leaves out deleted and last month's calls; the organization's count is of sessions with a call today). **11,258 tests green** (18 new), new and changed lines 100 % covered, no migration; the API starts on `caboodle_iw`. No new warnings: the SDK's framework notice is switched off in `Directory.Build.props` (L23, owner's B), and the build total fell from 3,408 to 3,388.<br>**P6b committed 2026-11-23 as `9530e5841`** (IW-D37): a clean contacts file with no saved recipe opens in RecipeReview with recipe version 1 from Claude, or by name when Claude isn't used; ask again with a note; the session's `ai` part; migration `AddImportWizardAiSummary` on `caboodle_iw`; the FE contract updated.<br>**On `caboodle_iw`:** M1 with AI switched off: recipe version 1 by name (1 of 4 columns, the missing required field named), no ledger row; then preview, import (3 of 4) and the saved-recipe second upload as before; M1b unchanged and green; the migration rolls back and forward. **Sample files** (read only, nothing sent): 5 of 6 have a table the prompt could carry, 1 of them clean; up to 20 rows and about 2,400 to 9,700 characters each; the checklists' credential-like columns aren't on the sheet sent. **11,302 tests green** (44 new), new and changed lines 99.1 % covered, build warnings 3,389 (the 3,388 baseline plus the new migration's CA1505); the API starts on `caboodle_iw`.<br>**Paid check run 2026-11-23 (IW-D38):** 6 synthetic Contacts files, 40 of 40 fields right on both Haiku 5.5 ($0.0044, no retry) and Sonnet 5.5 ($0.0823, one retry); ask-again followed its note on both; total $0.0867. **Haiku 5.5 stays.** The check (`ImportAiLiveCheckTests`, launcher `iw-live-ai.ps1 -Confirm`) committed as `2b4528be9`.<br>**P6c committed 2026-11-23 as `5b1223a6f`** (IW-D39): Claude's suggestions for a promotions import's held deals, on request after a preview; shown next to each deal; accepted as typed answers in a new recipe version; the FE contract updated.<br>**On `caboodle_iw`:** M1b now runs it: the first preview held 1 deal, a run (stubbed client, real gate and ledger) suggested its values (1 ledger row), they were accepted as recipe version 2, the second preview planned all 4 deals, and the save wrote 2 promotions with 266 events (14 typed); all removed afterwards. M1 unchanged. **The owner's promotions file** (read only, nothing sent): a run would send 125 held deals in 5 batches of about 4,600–6,600 characters. **11,330 tests green** (28 new), new and changed lines 97.7 % covered, build warnings 3,389 (unchanged), no migration; the API starts on `caboodle_iw`.<br>**Paid check run 2026-11-23 (IW-D40):** 30 synthetic held deals, 28 of 30 right on both Haiku 5.5 ($0.0019) and Sonnet 5.5 ($0.0216), nothing dropped or unanswered; total $0.0235. **Haiku 5.5 stays.** The check now names the deals it gets wrong (`3f68c2dc5`).<br>**P6 done. Next: the P7 plan (AI, sandbox path)** | `bccb23ee8` (P6a), `9530e5841` (P6b), `2b4528be9` (paid check), `5b1223a6f` (P6c) |
| P7 AI for messy files (M3) | **P7 approved 2026-11-23** (IW-D41): **rows as text instead of the code-execution sandbox** (P7-1 B; L8: containers can't be deleted).<br>**Committed 2026-11-23 as `3fc641ef2`:** messy contacts files get recipe version 1 from Claude, placement included (header rows, first data row, end, skips, hidden rows, fill-down); a clean file whose answers fail twice steps up once; ask again on messy files; the `SandboxEnabled` switch; `ai.path`; the FE contract updated.<br>**On `caboodle_iw`:** a new M1 variant (a title, a two-row header, a totals line; stubbed client): Claude placed the table (2 header rows, 4 fields, 1 ledger row with path Messy), the preview read 3 records and 3 contacts were imported; removed afterwards. M1 and M1b unchanged. **Sample files** (read only, nothing sent): 5 messy files could go the messy path, 8 to 211 rows and about 4,400 to 64,000 characters each; no cell with a credential word would be sent. **11,345 tests green** (15 new), new and changed lines 98.2 % covered, build warnings 3,389 (unchanged), no migration; the API starts on `caboodle_iw`.<br>**Paid check run 2026-11-23 (IW-D42):** six synthetic messy workbooks, each recipe run over its file: Sonnet 5.5 read all 6 right ($0.0680), Haiku 5.5 5 of 6 (it kept filtered rows; $0.0050); total $0.0730. **Sonnet 5.5 stays.**<br>**Next: the P8 plan (operations)** | `3fc641ef2` (P7) |
| P8 Operations | **P8 approved 2026-11-23** (IW-D43, all recommendations), in two commits.<br>**P8a committed 2026-11-23 as `6149c2aac`:** an hourly cleanup job: importing sessions follow their finished jobs, and an import with no progress for 6 hours fails saying how far it got (L20 closed); a stopped analysis goes back to review or fails after 60 minutes; sessions idle for 14 days expire; a finished import's input files go at once and the rest 7 days later, a cancelled or expired session's at once; nothing outside the session's folder except its importer's error report. Migration `AddImportWizardCleanup` (two dates on the session, `MessyEnabled`, four sandbox columns dropped); the session's `filesRemovedOn`; the FE contract updated.<br>**On `caboodle_iw`:** the migration applied (218 migrations) and its Down checked; a run over 12 back-dated synthetic sessions, one per case (rolled back, files in memory, never S3): 2 expired, 1 analysis back to review, 1 failed, 2 stopped imports failed, 1 finished import followed, input files removed from 7 sessions and all files from 5, no failures; a second run did nothing. **11,367 tests green** (22 new), new and changed lines 99.7 % covered, build warnings 3,390 (last time's 3,389 plus the migration's CA1505, as for every migration); the API starts on `caboodle_iw` and registers the job.<br>**P8b committed 2026-11-24 as `a3740ba30`** (IW-D44): `GET`/`PUT admin/settings`, `GET admin/usage?month=`, `GET admin/sessions`, `GET admin/sessions/{id}`, for platform admins outside support access, also while the wizard is off; the FE contract has an "Admin" section.<br>**On `caboodle_iw`:** the admin handlers with their real SQL over synthetic sessions and AI calls in March 2026 (rolled back; names checked, never printed): 4 calls, $0.10, 3 imports with AI, 2 days, 2 top organizations, brands and users, 5 imports started (one per recipe source), imports holding files +7 and overdue +1 as seeded; the list found the 3 imports with AI, 1 promotions import and today's cancelled one; one import showed 2 state changes and 3 AI calls; settings saved and read back. **11,392 tests green** (25 new), new and changed lines 98.9 % (the 5 left are closing lines after a throw and a constant) covered, build warnings 3,390 (unchanged), no migration; the API starts on `caboodle_iw`.<br>**P8 done. Next: the P9 plan (the screens in caboodle.admin)** | `6149c2aac` (P8a), `a3740ba30` (P8b) |
| P9 Frontend (M4) | **P9 approved 2026-11-24** (IW-D45, all recommendations): P9a to P9d, one commit each, in a caboodle.admin worktree (`caboodle.admin-import-wizard`, branch `feature/CS-1292-import-wizard`).<br>**P9a committed 2026-11-24 as caboodle.admin `6fb691e14`:** the list, the new-import dialog, and one import page following its status (reading, recipe review, preview, import, results), for Contacts.<br>**Checks:** `tsc` and ESLint clean, `yarn build:dev` builds both routes. **Browser run** (Playwright in Chrome, the owner signed in; the local API on `caboodle_iw`, AI off, synthetic files): a clean contacts file uploaded, name-matched (5 of 8 fields), edited, previewed (4 to import) and imported (4 of 4); a messy file reached review with one required field left and was cancelled; the list showed all three; no page errors; light and dark looked at. Afterwards the 4 contacts, the 3 imports, their importer job and the settings row were removed from `caboodle_iw`; the three uploads' files stay in the S3 bucket of the API's local settings (`imports/wizard/{id}/`).<br>**P9b committed 2026-11-24 as caboodle.admin `1dd25cf8c` (IW-D46):** saved recipes on an import (a one-line strip with Switch, another organization's value maps to confirm, Save recipe as a new one or a version) and `/import-wizard/saved-recipes` (list, a drawer with the versions, rename, archive, restore).<br>**Checks:** `tsc`, ESLint and `yarn build:dev` clean; a browser run on `caboodle_iw` ($0, details in IW-D46); its rows were removed, 7 session folders stay in S3.<br>**P9c plan approved 2026-11-24 (IW-D47, all recommendations)** as P9c1 and P9c2.<br>**P9c1 committed 2026-11-24 as caboodle.admin `5da218be9`:** Simple promotions from file to saved promotions: a starter recipe from the layout (calendar or table), the calendar line and drawer, block values as sources, the brand and plan year for the whole file, the Promotions and Questions cards, the plan preview, saving and the results.<br>**Checks:** `tsc`, ESLint and `yarn build:dev` clean; a browser run on `caboodle_iw` ($0, details in IW-D47): 1 promotion saved with 28 events, a refused brand left out, a table to its questions; its rows were removed (counts back to the snapshot), 8 session folders stay in S3.<br>**P9c2 committed 2026-11-24 as caboodle.admin `73fe22c06` (IW-D48):** the Deals drawer (filters, typed values, leave out, Preview from the drawer, read-only from Preview with Back to recipe) and Claude's suggestions (ask, progress, accept one or all, then preview).<br>**Checks:** `tsc`, ESLint and `yarn build:dev` clean; a browser run on `caboodle_iw` with AI off ($0, details in IW-D48); nothing saved, its rows removed, 3 session folders stay in S3. Claude's suggestions themselves wait for the paid check (about $0.03, on "run the paid check").<br>**P9d approved 2026-11-24 (IW-D49, all recommendations), committed as caboodle.admin `4cbf82f33`:** `/import-wizard/admin` with Usage (a month of AI spend against the budget, by day and by stage, model, path, outcome, import; top spenders; recipe sources; files held), Imports (everyone's imports with recipe source and AI cost, filters, one import as a drawer with its state changes and AI calls) and Settings (the wizard and each import, Claude, messy files, budget, warnings; a confirm before turning anything off); names from the existing user and organization lookups (L26 closed).<br>**Checks:** `tsc`, ESLint and `yarn build:dev` clean; a browser run on `caboodle_iw` with AI off ($0, details in IW-D49), with 6 synthetic AI-call rows for the usage screens; its rows and the settings row removed, 2 session folders stay in S3. Found: the settings row records nobody (L27, backend).<br>**P9 done. Next: P10 (real-file comparison), plan first** | caboodle.admin `6fb691e14` (P9a), `1dd25cf8c` (P9b), `5da218be9` (P9c1), `73fe22c06` (P9c2), `4cbf82f33` (P9d) |
| P10 Real-file comparison (M5) | **P10 approved 2026-11-24** (IW-D50, all recommendations): Claude on the two real files with a v1 target.<br>**Free part committed 2026-11-24 as BE `42de8f94b`:** three opt-in checks in the BE's API.Test (test code only) and `iw-live-ai.ps1 -Check RealContacts \| RealDeals \| RealMarks`. **Dry run** ($0, nothing sent): the P3b recipe's 94 contacts from 24 rows; a recipe without a shape gives at most 24 of them (the stacked team members need one); 125 held deals planned and batched; the mark counter checked.<br>**Found:** the contacts file is a clean table, so the wizard takes it the simple path (Haiku 5.5); the check follows that.<br>**Paid run 2026-11-24 ($0.2010):** contacts: Haiku 5.5 and Sonnet 5.5 wrote the same recipe (24 of 94 contacts: no shape); held deals: Haiku 5.5 left 20 of 125 unanswered, Sonnet 5.5 none (details in IW-D50).<br>**P10b approved 2026-11-24 (IW-D51), committed as BE `c49660ec4` and caboodle.admin `fef722bf2`:** Claude can answer with column groups (a main contact and a stacked team) on both paths, asking again keeps them, and the review's table line shows them as a "Rows" chip. BE 11,402 tests green; FE checks clean; a browser run on a synthetic file read 3 rows into 6 contacts ($0).<br>**P10b paid check 2026-11-24 ($0.2459):** on the real contacts file, Claude now gives 90–94 of the 94 contacts on the simple path (Haiku 5.5 and Sonnet 5.5 alike), against 24 before. Synthetic clean and messy files: no regression, no shapes (details in IW-D51).<br>**P10b.1 committed 2026-11-24 as BE `e1ebbf1ce` (IW-D52):** emails lower-cased and phones cleaned by rule in both prompts; its paid check (about $0.07) on "run the paid check".<br>**P10b.1 paid check 2026-11-24 ($0.0772):** 4 of 5 recipes give the real file's 94 contacts with every value equal; one Haiku 5.5 run gives 90 (a main contact group not marked stacked).<br>**P10b.2 committed 2026-11-25 as BE `f3671ffd9` (IW-D53):** groups with the same roles stacked alike, by rule in both prompts.<br>**P10b.2 paid check 2026-11-25 ($0.0765):** all 5 recipes give the real file's 94 contacts with every value equal, and all have the hand-written recipe's groups. The contacts file is done.<br>**Next: the owner's 69 deal marks, then the deal-suggestion model; then P11** | `42de8f94b` (P10), `c49660ec4` + `fef722bf2` (P10b) |
| P11 Pilot readiness | **Approved 2026-11-25 (IW-D54, all recommendations); committed as BE `82167d76c` and caboodle.admin `361f567`.** L27 fixed (the settings record who saved them and when); [pilot checklist](import-wizard-pilot-checklist.md) (how it ships after Ask Caboodle, steps per environment, the DevOps request for L7, when the pilot is proven); [admin guide](import-wizard-admin-guide.md); follow-ups sorted for the pilot. BE 11,402 tests green; browser run clean ($0).<br>**Next: the owner pushes, opens the PRs after Ask Caboodle's next `develop` merge, sends the DevOps request, and switches the wizard on; the 69 deal marks still decide the deal-suggestion model** | `82167d76c` + `361f567` |
| P12 Four more master-data imports | **Approved 2026-11-25 (IW-D55, all recommendations); committed as BE `476bb4adf` and caboodle.admin `7b72424`.** Retailers, Distributors, Regions and Categories, with the "already in Caboodle" check: rows that would change nothing or only blank a value are left out, changes and look-alike names are named. BE 11,417 tests green; the database test imports all four against `caboodle_iw` and Caboodle ends as the preview said. FE: six imports in the upload dialog, the preview's "In Caboodle" line. Browser run clean ($0): imported 5 of 5 synthetic retailers as the preview said; a list Caboodle already has can't be confirmed (nothing to import).<br>**P12c paid check 2026-11-25 ($0.0155; check committed as BE `84b5b9660`):** Haiku 5.5 wrote 10 of 10 recipes exactly right on five synthetic lists; the messy path (Sonnet 5.5) placed a messy retailer list and mapped it right.<br>**Next: P13** | `476bb4adf` + `7b72424` |
| P13 Name matching and five more imports | **Approved 2026-11-25 (IW-D56, all recommendations):** P13a the matching step, P13b Banners, Delivery methods, Distributor DCs and Retailer regions, P13c Banner SKUs, P13d the screens, P13e the paid check.<br>**P13a committed 2026-11-25 as BE `abbc54532`:** the matching step. A field that names Caboodle records is matched by the person's answer, then the importer's rule, then an approved DataHub retailer alias (the Retailer kind, ready for P13b); otherwise its row is rejected with the importer's reason and the value is listed in the preview's `names` part with up to 5 suggestions (DataHub's similarity, shared with the promotions matcher). The generated file gets the record's stored name. Answers live in the recipe's `names` (record ID or leave out), are described in the recipe's sentences, kept in saved recipes and flagged for another organization, and kept when asking Claude again (Claude never sees them). New `GET sessions/{id}/name-records?field=&search=` pick list; the FE contract updated. Contacts and Categories use it for their brand (L11, L17).<br>**Checks:** build 0 errors, no warnings in the changed files; **11,437 tests green** (18 new); new and changed lines 99.2 % covered (3 left: a decimal constant and two closing lines after a throw); no migration; the API starts on `caboodle_iw`. **Database test on `caboodle_iw`** (synthetic, removed afterwards): a contacts file with a misspelt brand previewed with 4 of 4 rows rejected and the name asked (the brand among 3 suggestions and found in the pick list); answered, it previewed 4 records with the stored name and the real importer saved 3 contacts (the repeated email refused, as in M1). The retailer lookup on the real tables: 303 retailers the importer can find by name; 3,893 approved aliases give 3,675 alias texts (3,590 matched by alias, 85 equal to a retailer name). M1, M1b and the P12 lists unchanged and green.<br>**P13b committed 2026-11-25 as BE `6d142142e`:** Banners (`MasterData.Banner`), Delivery methods (`MasterData.SubDistributor`), Distributor DCs (`MasterData.DistributorDc`) and Retailer regions (`MasterData.RetailerRegion`), each off until an admin switches it on. New lookups: top-level distributors, any distributor (delivery methods too, with the P13-5 hint when a name is shared), regions, and a banner within the row's retailer (the importer's "Selected banner does not belong to the specified retailer."). Answers and the pick list take `within` for the banner. The existing-records check compares a name within the records its row names, treats DCs and retailer regions as links (one already there is left out), and allows a blank name (a retailer region without a banner). A target can say a text column's type (door count, a whole number) and refuse 0. The FE contract updated.<br>**Checks:** build 0 errors, no warnings in the changed files; **11,447 tests green** (10 new); new and changed lines 99.7 % covered (1 left: a closing line after a throw); no migration; the API starts on `caboodle_iw`. **Database test on `caboodle_iw`** (tagged rows, removed afterwards): each of the four lists went through the matching step and the check to the real importer, 2 rows written and 1 left out each, and Caboodle ended as the previews said (banners 3 with the changed door count, delivery methods 3 with the kept image, warehouses 3, retailer regions 3 of which 2 with a banner). M1, M1b, P12 and P13a unchanged and green.<br>**P13c committed 2026-11-25 as BE `c7eec6720`:** Banner SKUs (`MasterData.BannerSKU`), off until an admin switches it on. The brand by name; the banner by letters and digits across all retailers (the importer's words when it isn't found, P13-5's hint when names collide); the product by the importer's UPC rule within the brand, the file keeping the UPC as written, misses rejected and never answered (P13-7), with a plain reason when the rule itself is in the way (a leading zero, a UPC another starts with). Status one of the importer's seven, written as listed. The check compares a SKU by its matched brand, banner and product on status, the dates the importer keeps and slotting: unchanged or blank-only rows left out, changes named with what they blank. The SKUs are loaded for the file's brands only: the preview reads the file once to find them. The FE contract updated.<br>**Checks:** build 0 errors, no warnings in the changed files; **11,464 tests green** (17 new); new and changed lines 99.7 % covered (1 left: a closing line after a throw); no migration; the API starts on `caboodle_iw`. **Database test on `caboodle_iw`** (a tagged retailer and banner, two products whose UPCs the rule reaches; removed afterwards): 2 rows written and 1 left out; the real importer changed the active date, blanked the slotting as the preview warned, and added the new SKU as Pending. Banner SKUs not deleted: 384,774 before and after. M1, M1b, P12, P13a and P13b unchanged and green.<br>**P13d committed 2026-11-25 as caboodle.admin `3f04916`:** a **Names** card on the review (each unmatched name with the server's suggestions, Caboodle's list searched on the server, or Leave it out; answers into the recipe's `names`, with `within` for a banner's retailer; answers no longer asked shown as chips to take back); a whole-file value for any field that names records picked from Caboodle's list; a status picked from its allowed values; the preview's amber line when names didn't match, with **Match them**; "already there" in the "In Caboodle" line for links; 11 imports in the upload dialog.<br>**Checks:** `tsc`, ESLint and `yarn build:dev` clean. **Browser run** (Playwright in Chrome, the local API on `caboodle_iw`, AI off, synthetic files tagged "P13 Demo", $0): the dialog listed 11 imports; a retailer-regions file with a misspelt retailer and region previewed with 2 of 3 rows rejected and both names asked; each answered from its suggestion; the preview read 2 to import, 1 already there; imported 2 of 2. A banners file without a retailer column took its retailer from the list by typing and previewed "1 new · 1 to change". An 11-row banners file with one misspelt retailer reached Preview with the amber line, and Match them went back to the Names card. Light and dark looked at; no page errors, no console errors. Rows removed, counts match the snapshot; 4 session folders stay in the S3 bucket of the API's local settings.<br>**P13e paid check 2026-11-25 ($0.0185 of the $0.08 cap; the owner's "run the paid check"; check committed as BE `ca30478e5`, `iw-live-ai.ps1 -Check P13Lists`, free `-DryRun`):** six synthetic lists (banners with and without a retailer column, delivery methods, distributor DCs with city and state columns, retailer regions with blank banners, banner SKUs with a product description and no disco date) on Haiku 5.5 twice each, and one messy banners list on the messy path's Sonnet 5.5. **Haiku 5.5: 12 of 12 recipes exactly right**, 42 of 42 fields on the right column, none extra, every file's names exact; the file without a retailer column got the retailer as a whole-file value both times; no retries. **Messy path:** header on row 3, first data row 4, stopped at the totals line, 3 of 3 fields right. Cost: Haiku 5.5 $0.0005–0.0009 a recipe, the messy call $0.0114.<br>**P13 done. Next: P14 (price lists), plan first** | `abbc54532` (P13a), `6d142142e` (P13b), `c7eec6720` (P13c), caboodle.admin `3f04916` (P13d), `ca30478e5` (P13e) |
| P14 Price lists | **Approved 2026-11-25 (IW-D57, all recommendations):** P14a price lists (BE), P14b Claude writes columns-to-rows (BE), P14c the screens (caboodle.admin), P14d the paid check.<br>**P14a COMMITTED `06aa54802` 2026-11-25:** Price lists (`MasterData.PriceList`), off until an admin switches it on. The product by name among the brand's products, else by its UPC within the brand (dashes, spaces and leading zeros ignored), the file getting its stored name; the category taken from the product, checked when the file has one, and a product the importer can't price rejected with a plain reason; the distributor among those linked to the brand, by name, per brand; a wide list's distributor headers all asked at once. The existing-prices check by the matched records, on case price, per-unit price and valid-from date, loaded for the file's brands only, with a warning beside a price with no category; the preview's notes count new prices that re-price promotions and those beside a price with no category. `takenFrom` on the targets' fields; `byUpc` in `preview.names`; the FE contract updated.<br>**Checks:** build 0 errors, no warnings in the changed files; **11,495 tests green** in 17 projects (30 new); new and changed lines all covered (313; a 2-line guard that changed nothing was removed); no migration; the API starts on `caboodle_iw` (218 migrations). **Database test on `caboodle_iw`** (a tagged category, two products, a distributor and its delivery method linked to one brand, three prices; removed afterwards): 3 rows previewed as 1 new (it re-prices, and sits beside a price with no category), 1 changed, 1 left out; the real importer left the 4 prices as the preview said and was asked once to re-price promotions (a stand-in, so none were touched). The other ten wizard database tests green; the four that write sessions now run one after another. **The owner's two price sheets** (read only, counts only, against `caboodle_iw`): products 5 of 5 and 9 of 9 found by name, and the same by UPC; the first sheet's brand found, its 4 price-column headers asked at once (none a linked distributor's name); the second sheet's brand not found (1 name, with a suggestion) and no distributor named. With each name answered from its first suggestion, and one of the brand's linked distributors for the second sheet: the first gives 19 prices, 10 new and 9 repeated (its East and West columns landed on one distributor, which holds one price); the second 9 new prices, 7 of which re-price promotions and 7 sit beside a price with no category<br>**P14b COMMITTED `4e6793c2e` 2026-11-25:** Claude may answer with `columnsToRows` (columns, header separator, header parts, keep blank values; all required, empty when unused), a property of its own beside `shape`, so the column groups' schema is unchanged and each request stays within the API's 24 optional properties (simple path 14, messy path 21). One shared rule on both paths: columns to rows when a row holds one value per column of distributors, regions or dates; column groups instead when each distributor has two or more columns. The reader keeps each column once (one of the table's), header parts in lower case and the separator only with parts; an empty `columnsToRows` beside groups counts as not given, and both given is refused with a problem for the retry; on the messy path its columns need a header. Asking again sends the shape back as `currentColumnsToRows` (simple path) or `columnsToRows` (messy path). The checks refuse a header part named `value` or `header`. No paid call. Checks: build 0 errors, no warnings in the changed files; **11,504 tests green** in 17 projects (9 new); changed lines all covered (72); no migration, no database change. Claude's answers on price lists are P14d's paid check.<br>**P14c COMMITTED caboodle.admin `abc6045` + BE `8a937e210` 2026-11-25:** caboodle.admin: the upload dialog lists 12 imports (Price lists added); a field taken from another's record (a price's category) shows "Taken from Product Name" when unmapped; a price's distributor for the whole file is picked from those linked to the file's brand ("Pick the brand first" until it is chosen; typed when the brand comes from a column); the Names card counts products matched by UPC; columns-to-rows fields read "Shape · cell" and "Shape · column header"; the "In Caboodle" line's hovers read for prices. **Found in the browser run:** the API's name-records endpoint dropped `within` (since P13b), so a pick list for a field looked up within another was always refused; fixed in the BE worktree (the controller passes it; an API test calls the action). Checks: caboodle.admin `tsc`, ESLint on the changed files and `yarn build:dev` clean; BE: no warnings in the changed files; API tests 73 green (1 new, the endpoint); the other projects unchanged since P14b's full run (11,504). Browser run in Chrome on `caboodle_iw`, AI off, synthetic files and a brand tagged "P14 Demo": a long list with the brand and distributor picked for the whole file (3 linked distributors offered), 1 product asked (2 matched: 1 by name, 1 by UPC), answered; preview 3 to import, 2 new · 1 to change, both notes; imported 3 of 3. A wide list with the shape written in the JSON view: both headers asked under the brand, answered; preview 1 new · 2 to change. Light and dark; no page or console errors. Rows removed; table counts match the snapshot.<br>**P14d run 2026-11-25 (paid, $0.0914 of the $0.10 cap, 15 calls; check COMMITTED `63709e2fa`):** the simple path exactly right on every run, Haiku 5.5 8 of 8 and Sonnet 5.5 4 of 4: the wide list turned into rows over its three price columns, the distributor from each column's header and "-" left blank (10 of 10 prices); one row per price (4 of 4); the distributor for the whole file (3 of 3); dotted dates read as MM.dd.yyyy (3 of 3). Two first answers (Haiku on the wide list, Sonnet on the whole-file list) failed the checks, and the retry was right. **The messy list's one Sonnet 5.5 answer was refused with 1 problem**, which the check doesn't print; the check asks once, where the wizard would retry with the problem. The cost was above the $0.05–0.07 estimate: the Sonnet 5.5 calls cost $0.013–0.026 each. A free test checks the scoring itself: a hand-written recipe for each list scores as exactly right. **Messy list again 2026-11-25 (paid $0.0155, cap $0.05; check COMMITTED `0ee033440`):** through the wizard's own recipe step (the messy path with its one retry), each answer's problems printed: Sonnet 5.5's first answer exactly right (header row 4, data from row 5, ends at the closing line, 6 of 6 fields, 3 of 3 prices), so no retry. The first run's refusal didn't recur and its cause stays unknown; the wizard retries such an answer once with its problems. P14d total $0.1069. P14 done. | — |
| P15 Product specs | **Approved 2026-11-25 (IW-D58, all recommendations):** P15a product specs (BE), P15b the screens (caboodle.admin), P15c the paid check.<br>**P15a COMMITTED `9dc28b311` 2026-11-25:** Product specs (`MasterData.ProductSpec`), off until an admin switches it on. A product found by its UPC's digits, leading zeros ignored, across all brands; the file gets the stored UPC. Blanks keep Caboodle's values, written into the file. Another brand's product and a UPC two products share refuse the row. The category matched within the brand (`ImportLookupKind.BrandCategory` 55), answerable or for the whole file. A new product named like another of its brand's is warned about; the preview's note on new products' empty prices and Not Active SKUs; UPC and Case UPC written as digits; Case Pack 0 refused. **Found while building:** the importer requires a category, a name and a case pack on every row, so a file that only updates products (one sample workbook has no category column) would be refused row by row: those three are asked of the file for a new product only, and one already in Caboodle takes its own when they're blank (P15-3); a row is refused when neither the file nor Caboodle has one the importer can find (a category deleted, another brand's, or named twice in the brand). A UPC repeated in the file gets the same (the importer keeps the last row, which would otherwise clear values). The owner's sample sheets (counts only): the two checklists' 5 and 9 products all found by UPC: 3 left out unchanged, 10 changed, 1 category not found (with a suggestion); the third workbook's 29-row sheets: 4 products in Caboodle changed (their rows repeat with other values, so the import keeps the last), 15 rows of new products refused for want of a category, 25 hidden rows on one sheet. Checks: build 0 errors, no warnings in the changed files; **11,514 tests green** in 17 projects (6 new); changed lines all covered (337); no migration; the API starts on `caboodle_iw` (218 migrations). **Database test on `caboodle_iw`:** a tagged category and distributor linked to one brand, three products and another brand's: the preview read 1 changed, 1 left out, 1 refused, 1 new; the real importer then changed the product in place (stored UPC kept, its blank UOM and item height kept), left the other brand's product alone, added the new one with an empty price at the linked distributor, and asked once for its banner SKUs (a stand-in, so none were made). Tagged rows removed.<br>**P15b COMMITTED caboodle.admin `652e77c` 2026-11-25:** caboodle.admin: the upload dialog lists 13 imports (Product specs added); a product's category is looked up within its brand (kind 55): the Names card asks it under the brand, and the whole-file picker offers the brand's categories. **Found in the browser run:** a preview with more rejected rows than allowed keeps the import on the recipe, where the last preview shows the counts and the problem but not the rejected rows' reasons (every import; L35). Checks: `tsc`, ESLint on the changed files and `yarn build:dev` clean. Browser run in Chrome on `caboodle_iw`, AI off, synthetic files and two brands tagged "P15 Demo": 13 imports in the dialog; a 3-row list with the brand for the whole file asked its misspelt category under the brand, answered; preview 2 to import, 1 skipped, 1 new · 1 to change · 1 stays as it is, the note on new products; imported 2 of 2: the product changed in place (stored UPC, UOM and item height kept), the new one with an empty price and 433 Not Active banner SKUs (the banners not deleted). A list with no category column: the whole-file category list offered the brand's 2 categories; the other brand's UPC rejected (1 of 2). Light and dark; no page or console errors. Rows removed; table counts match the snapshot.<br>**P15c run 2026-11-25 (paid, $0.0773 of the $0.10 cap, 11 calls; check COMMITTED `3f39c53ce`):** Haiku 5.5 exactly right on 6 of 8 runs, Sonnet 5.5 on 1 of 1, and the messy list through the wizard's step exactly right on Sonnet 5.5's first answer (header row 4, data from row 5, ends at the closing line). Every run's products were the file's (3, 3, 4 and 3 of each). The template-like list, size and its unit in one cell (split into Size and UOM) and the brand and category for the whole file: 2 of 2 each. The checklist-like list: Haiku picked the unit UPC and the master case UPC right both times but left the three case dimensions unmapped (the file says master case, the template individual case), so 15 of 18 fields; Sonnet mapped all 18 (its first answer failed the checks, the retry was right). A free test checks the scoring: a hand-written recipe for each list scores as exactly right. **Case dimensions re-described and re-checked 2026-11-25 (paid $0.0050, cap $0.02; COMMITTED `d3eef8376`):** the three Individual Case fields now say they are the master case's when a file has a master case and an inner case; the checklist-like list on Haiku 5.5: 2 of 2 exactly right (18 of 18 fields, 3 of 3 products). P15 done. | — |
| P16 The brand side | **Approved 2026-11-26 (IW-D59), all recommendations.** **P16a COMMITTED 5df7d732e (2026-11-26):** the Import Wizard module (`import-wizard`, a top-level brand module); the platform switch "Brands can import" and the imports opened to brands, both off (migration `20261126055118_ImportWizardBrandAccess`, two columns, on `caboodle_iw` only, Down checked). A person on a brand's pages needs the module with Import on that brand, and each import's own module there (Simple promotions: `approved-promotions` Create, the only import that can be opened to brands so far); a brokerage working in the brand uses the brand's grant; support access is refused. The endpoints carry a new `[ImportWizardAccess]` rule (24 actions; the 5 admin ones keep the permission; platform admins are the ADMIN role, as before). Imports and saved recipes stay in their scope: platform admins' have no brand, a brand's belong to the organization and the brand; another scope's is "not found"; saved recipes are matched and named within the scope. Admin settings: `brandsCanImport`, `brandTargets` (left out, kept), each target's `canOpenToBrands`. BE `docs/ImportWizard-FE.md` updated. **Found:** Ask Caboodle's guide cites the module catalog file in 3 entries (`module`, `reports-and-dashboards`, `ask-caboodle`), so adding the module failed its drift test; the entries' text still holds, and the checks were recorded again with its free tool (3 fingerprints in `guide-checks.json`, a file of Ask Caboodle's test project; L36). Checks: build 0 errors; no new warnings in the changed files but the migration's CA1505; **11,534 tests green** (18 new); changed lines 97.1 % covered (5 left: closing lines after a throw); database tests 12 + 3 green on `caboodle_iw` (new: the brand columns and the scope filters on the real tables, rolled back); the API starts on `caboodle_iw` (219 migrations). **P16b COMMITTED b1277f7b4 (2026-11-26):** the brand is the page's brand. A target names its brand field (Simple promotions: `[*] Brand`); on a brand's pages it is never picked: blank or unmapped it holds the page's brand, the brand's own name in any case is kept as stored, another name rejects the row ("Brand 'X' isn't Y, the brand this import is for."), and saving a recipe doesn't require it. Everything a brand owns is loaded for that brand only (the brands, products, categories, distributor links, promotions, records already there); shared lists stay whole; so names, suggestions, pick lists and refusals never come from another brand ("not found", never "another brand's"). The promotions planner matches the page's brand only and ignores brand answers; `promotion-accounts` for another brand is 404. A brand deleted since the import started stops the preview (409); confirming or saving a plan that holds another brand saves nothing. `GET targets` marks the field `fromPageBrand` and not required. A start-up check: a target that can be opened to brands must name a field naming brands as its brand field, and a template-file one can't have a brand field until the AI's recipe step knows the page's brand (L37). No migration; no Ask Caboodle file touched. BE `docs/ImportWizard-FE.md` updated. Checks: build 0 errors; no warnings in the wizard's files; **11,549 tests green** (14 new); changed lines 98.1 % covered (2 left: closing lines after a throw); database tests 4 + 12 green on `caboodle_iw` (new: the brand filters on the real tables, read only); the API starts on `caboodle_iw`. $0. **P16c COMMITTED ff037d4a4 (2026-11-26):** each organization's AI, set by platform admins: a new table `DataHub.ImportWizardOrganizationSettings` (migration `20261126100352_ImportWizardOrganizationAi`, one table, on `caboodle_iw` only, Down checked). An import with a brand is a brand user's: the AI gate needs its organization's AI switched on (off until an admin switches it on) and counts it against that organization's own number a day (20 unless set; an import counts once a day); platform admins' imports are held to neither. The platform's own reasons (switch, key, model, budget) reach a brand's import as "AI isn't available for imports right now." only, and a brand's import never shows the model. Admin endpoints: `GET admin/organizations/ai`, `GET`/`PUT admin/organizations/{id}/ai` (on or off, 1 to 1,000 a day, today's count; 404 for an unknown organization). `GET ai` tells the caller whether Claude would read a file uploaded now, and a brand user the imports left today, for the notice at upload. Shared files touched: the database context, the migrator, the controller and DataHub's startup only; no Ask Caboodle file. BE `docs/ImportWizard-FE.md` updated. Checks: build 0 errors; no warnings in the wizard's files but the migration's CA1505; **11,558 tests green** (9 new); changed lines 98.9 % covered (2 left: a closing line after a throw, and a property only the database test reads); database tests 5 + 12 green on `caboodle_iw` (new: the table, one row an organization, and the admin query, rolled back); the API starts on `caboodle_iw` (220 migrations). $0. **P16d COMMITTED 213ff1983 (2026-11-26):** the adapter for importers that run in a request: a new handoff kind `RequestImporter` and `IImportWizardRequestImporter` (one per target, named by its key; P16e adds the three). Confirming records an import job under the import's brand and queues the wizard's own job, which sets the current user, organization and brand before anything reads the access, checks the wizard's rule again, runs the importer on exactly the previewed file (size and SHA-256), keeps the refused rows as the import's error file (under the job's ID, in the session's folder), and ends the job Done, PartiallyDone or Failed with plain words; the session follows it as for the master-data importers. Such targets are for a brand's pages only (hidden from platform admins, confirm refuses without a brand) and need a module type and a brand permission. **Found:** on `caboodle_iw` (read only), a real brand member's access context built inside the job gives the importer the person and the brand, and a brand the person can't use is never active, so the job stops. No migration; shared file: DataHub's startup only. BE `docs/ImportWizard-FE.md` updated. Checks: build 0 errors; no warnings in the wizard's files; **11,568 tests green** (10 new); changed lines 98.8 % covered (2 left: closing lines after a throw); database tests 5 + 13 green on `caboodle_iw` (new: the real access context in the job); the API starts on `caboodle_iw`. $0. **P16e1 COMMITTED 4451ea065 (2026-11-27):** Brand categories and Brand price lists, on the brand's own importers (split from Products, P16e2, for size). Two targets with the wizard's copies of the importers' files (API.Test checks them against the importers' classes, and reads a written file back through the importers' own reader and parsers); the importers in the API host, registered for the job. Categories by name within the page's brand. Prices only added: the product by name or UPC (PageProduct), the distributor by letters and digits written as the importer compares it (PageDistributor), the date as MM/DD/YYYY (a field's date format now goes into the file), a price already there or repeated left out (a new "only adds" existing check). **Found and fixed (P16d's job):** setting the user again throws when a job already runs as its user, which Hangfire's activator does when the job filter that records the user is on (it is switched off in this codebase today; the end-to-end test runs that way), so such a job would have failed; the job now keeps that user and refuses another. (Corrected 2026-11-27: the first report said every brand import would have failed.) **End to end on `caboodle_iw`** (API.Test, tagged records removed): through the preview, the job and the real brand importers, 1 price added with its date and 1 left out, 1 category image changed and 1 category added. Shared files: the API host's module start-up (two registrations, as P6). No migration. Checks: build 0 errors; no warnings in the wizard's files; **11,578 tests green** (10 new); changed lines 100 % covered; database tests 5 + 13 + 1 green on `caboodle_iw`; the API starts. $0. **P16e2 COMMITTED 04c91cefa (2026-11-27):** Brand products on the brand's own product importer: the importer's columns (checked against its class), a product found by its UPC's digits within the page's brand (the page's products only), blanks keeping Caboodle's values (the importer clears them), the category among the brand's (PageCategory), name, category and case pack needed for a new product, a UPC two products share refused, and a product whose stored UPC the importer can't find (leading zeros or dashes) refused since it would add a second (a new "stored name found" check); twins among the brand's products warned about (the page's brand as their owner); the new-products note. **End to end on `caboodle_iw`** (with P16e1's, tagged records removed): the product found by its UPC written with dashes, its size changed, its UOM and case pack kept; a new product added with an empty price at the linked distributor. No migration. Checks: build 0 errors; no warnings in the wizard's files; **11,580 tests green** (2 new, the end-to-end test widened); changed lines 100 % covered; database tests 5 + 13 + 1 green; the API starts. $0. **P16f COMMITTED c13230c13 (2026-11-27):** Monthly report actuals, through the import job the brand page's upload queues (a new handoff kind `BrandImportJob`: confirming makes the import job under the brand and queues `IImportJobService` with module type 24), so the figures go where that upload puts them (the brand's monthly report actuals; the upload's sandbox flag isn't read by the server). The wizard's copy of TradeSpend's template (checked in API.Test, read back with the service's reader settings); names matched as the service finds them and written as stored; the type with its other words ("Case" is Actual Case: allowed values may now have aliases); a year from 2000 to ten years ahead (a new year rule); months not below 0, a blank one 0. The preview compares each row with the brand's figures for its key: changed rows kept and named, unchanged ones left out, and of two rows of a key only the first kept (the service would add both). **End to end on `caboodle_iw`** (API.Test, the real import job service, tagged records removed): January changed from 10 to 12, the revenue row added, the repeat left out. No migration, no shared file. Checks: build 0 errors; no warnings in the wizard's files; **11,585 tests green** (5 new); changed lines 100 % covered; database tests 5 + 13 + 2 green; the API starts. $0. **P16g COMMITTED 3e5061a15 (2026-11-27):** SPINS item ranking (on the brand's own importer, run by the wizard's job with the file's size) and SPINS stores insight (through the import job the brand page's upload queues, module type 21), both on the importers' own classes. A time period is read as weeks and the date they end and written as "52 Weeks End 01/28/24", which both importers take (a new period rule); figures may be blank, as the importers take them; changes and shares are percentages; UPC and ZIP code kept as written. Both importers only add, so rows already in Caboodle are left out (P16-7), compared within the file's periods only (a new step: in the local copy a brand holds up to 1.9 million stores insight rows), and of two in the file the first is kept. Confirming checks the brand's largest data upload, as the SPINS upload does. The item ranking importer has no module type of its own, so its import is recorded as SPINS (21); importer quirks in L40. **End to end on `caboodle_iw`** (API.Test, the real importers, tagged rows in an unused period removed): for each, one row added and two left out; the same files again leave every row out. No migration; one shared file (ModuleStartup, the importer's registration). Checks: build 0 errors; no warnings in the wizard's files; **11,602 tests green** (17 new); changed lines 100 % covered; database tests 5 + 13 + 3 green; the API starts. $0. **P16h1 COMMITTED 666d2e1bd (2026-11-27):** Category reviews, through the import the brand page's category review upload starts (a new handoff kind `CategoryReviewJob`: confirming makes the import job under the brand, module type 32, and queues the import job service's category review import as the page's start step does, with the catalogs the page shows), on the importer's own class. Region, retailer and category free text, as the importer takes them; the month one the importer knows ("Mar", "Sept" and "Open" read as March, September and Open Review); dates written as MM/DD/YYYY. The importer refuses a review already there, so the preview leaves it out: the same region, retailer and category (letters and digits, any case), month and dates among the brand's reviews and the catalogs the page shows (a brand's own people: the brokerages connected to the brand; a brokerage's people: its own catalog, as Broker's CategoryReviewArea finds them; worked out in the API host from the import's organization and brand, so a background preview finds the same; in the local copy 25,204 of 25,205 reviews are brokerage catalog reviews); of two in the file the first is kept. **End to end on `caboodle_iw`** (API.Test, the real import job service and catalogs lookup, tagged reviews of a connected brand and brokerage removed): one review added, three rows left out (one with the retailer written another way); the same file again leaves every row out. No migration; one shared file (ModuleStartup, the catalogs lookup's registration). Checks: build 0 errors; no warnings in the wizard's files; **11,608 tests green** (6 new); changed lines 100 % covered; database tests 5 + 13 + 4 green; the API starts. $0. **P16h2 COMMITTED afc2bb157 (2026-11-29):** Promo rules, on CRM's own importer (run by the wizard's job), the wizard's copy of its class checked in API.Test; **closed to brands in code until F2 is decided** (a new reason on the target: it never shows, the admin settings can't open it, and it is listed as not openable). The retailer matched by name (or an approved DataHub name), the region by name, the banner within the row's retailer, and refused when another banner anywhere has its name, since the importer takes the first of that name across all retailers (a new lookup kind); OI, MCB and Scan as Yes or No. A rule Caboodle already has exactly is left out, and a repeat; a new rule for a banner and region that already has one is kept with a warning, since the import adds another (messages name a rule by its banner, retailer and region). Importer quirks in L41. **End to end on `caboodle_iw`** (API.Test, CRM's real importer, tagged retailers, banners, region and rule removed): one rule added with its warning, two rows left out, the shared banner name refused; the same file again adds nothing. No migration; one shared file (ModuleStartup, the importer's registration). Checks: build 0 errors; no warnings in the wizard's files; **11,614 tests green** (6 new); changed lines 100 % covered; database tests 5 + 13 + 5 green; the API starts. $0. **P16h done.** **P16j COMMITTED BE 7d01a6e9e + caboodle.admin fc1e722 (2026-11-29):** the admin screens for the brand side (caboodle.admin) with a small backend part. **Settings:** a Brands group with "Brands can import" and a switch for each import that can be opened to brands ("Needs the import on" when it is off; Promo rules shown closed, with F2 as the reason); the brand pages' own imports marked "Brand pages only"; closing imports to brands asks first. **Organizations' AI:** the organizations an admin has set, each on or off with its imports a day and today's, and "Set for an organization" (P16c's endpoints; saved one organization at a time, apart from the platform settings). **Imports:** a For column (the organization, with the brand when it differs; "Platform" for an admin's import) and an organization filter. **Usage:** an organization filter; its spend is shown against the platform's budget. **Backend:** the admin list and one import name the organization and brand (read in one query); usage takes an organization; each target says whether it runs on the brand pages only and why it is closed to brands. No migration; one shared file (DataHub Startup, one registration). Checks: build 0 errors; no warnings in the wizard's files; **11,616 tests green** (2 new); changed lines 100 % covered; database tests 5 + 13 + 5 green (one organization's March usage: 3 calls); the API starts; caboodle.admin `tsc`, ESLint and `yarn build:dev` clean. **Browser run** (Playwright in Chrome, the local API on `caboodle_iw`, $0): Brands can import and Brand categories opened, saved, read back and closed again; Promo rules' switch disabled with "Closed for now"; an organization's AI set on at 5 a day, listed, then off; Imports filtered to one organization (empty); Usage for one organization with the platform's budget; no page or console errors. The run's settings row and organization row were removed, so `caboodle_iw` is as before (no imports there, so the For column was seen empty). **P16k split: P16k1 COMMITTED caboodle.web b3c63577 (2026-11-30):** the wizard's screens on the brand pages, in a new caboodle.web worktree (`caboodle.web-import-wizard`, branch `feature/CS-1292-import-wizard` from develop `74c4bc7a`; the main checkout untouched). Every non-admin screen ported from caboodle.admin (29 components: the list, upload, recipe review, fields, names, AI, preview, results, saved recipes, and the promotions screens P16l will check), with its service, hooks, types and helpers; under `/{brand}/import-wizard` (or `/{brokerage}/{brand}/…`), `…/{import}` and `…/saved-recipes`. Every request carries the page's brand (`BrandID` from the route) and every cached answer is kept per brand. The upload lists the brand pages' own imports (the server lists only those open to the person) and says in one line whether Claude reads the file's first rows (P16c's `GET ai`, with the imports left today). No cost, tokens or models anywhere. The route is gated by the `import-wizard` module, and the brand route list in `next.config.js` has the new segment (its test asks for it). Web's older antd and icons took a few renamed props and two icons; web's existing colour tokens stand in for the five it lacks (no global CSS or Tailwind change); people's names are left out (the admin reads `GET users/{id}`, which brand users may not; L42). Checks: `tsc` no errors in the new files (web's own baseline has errors in its tests); ESLint clean; `yarn build:dev` passes (the three routes built); Jest 4 new cases green, the rest of web's suite as on develop (3 style suites and one link-scan suite fail on Windows paths, none touching these files; 5 slow suites pass alone). No new packages. **P16k2 COMMITTED 2026-11-30 as caboodle.web `eb423521`:** "Import Wizard" in the brand menu under Management (after Product Specs, gated by the module); "A file in another layout? Use the Import Wizard" under seven existing uploads (categories, products and prices in the Product Spec upload dialog, through a new optional `uploadExtra` slot of the shared ActionButtons; SPINS stores insight and item ranking; the brand's category reviews; monthly report actuals). The line shows only when the brand has the Import Wizard module (no request otherwise) and the server lists that import for the person; it opens the wizard with that import picked (`?upload=`). Promo rules (closed until F2) and simple entries (P16l) have none. The Product Spec pages upload through `app/…/(product-specs)` and ActionButtons; the older `components/productSpecs` tables no page imports were left as they were. **Checks:** ESLint clean; `tsc` no new errors (2,123, all web's test-matcher baseline); `yarn build:dev` passes; Jest: 3 new cases (7 wizard cases), the 66 suites touching ActionButtons and the Product Spec pages green, the full suite as on develop (2 style suites and the link scan fail; the 5 slow suites pass alone). **Browser run** (Chrome, the owner signed in; local API on `caboodle_iw`, Claude off, $0; a synthetic two-row categories file): a brokerage account on a directly connected brand and a Brand company's own account each saw the menu item and the line under Upload Categories, opened the wizard with Brand categories picked (7 imports offered), uploaded, reviewed, previewed (2 to import, 2 new) and cancelled, and saw the list under the brand; on a brand without the module: no menu item, no line, and the wizard's address goes to the brand's dashboard. No page errors. Only the categories line was clicked; the other six use the same component. Found: the brand imports get no name matching on a clean file (L44). Afterwards the catalog row, three module assignments, the settings row and the 4 imports were removed from `caboodle_iw`; the 4 uploads stay in the API's S3 bucket (`imports/wizard/{id}/`).<br>**L44 fix COMMITTED 2026-11-30 as BE `cc21423fe`:** the recipe step helps every import whose rows are written in its template's columns (`ImportHandoffKinds.WritesTemplateRows`: a template file or a brand page importer), so the brand pages' imports get Claude (for the brand, behind the organization's AI switch) or name matching, on clean and messy files and on Ask again; simple promotions still get none. Confirm's save check and the start-up brand-field check (L37) use the same rule. **Checks:** build 0 errors, no warnings in the changed files; **11,618 tests green** (2 new step tests, the prompt test covers all 8 brand imports); database tests on `caboodle_iw`: the 5 brand-page end-to-end tests, contacts (3) and the request import (its test target is now Brand categories: a Contacts-based one needs a brand field, which the check now refuses), all green. $0.<br>**P16l COMMITTED 2026-11-30 as caboodle.web `e88dafc9`:** the promotions screens ported in P16k1 work on the brand pages as they are; the one change is "Use the Import Wizard" under the Simple Entries screen's Excel fill (its own Export/Import stay, P16-9), opening the wizard with Simple promotions picked. **Checks:** ESLint clean; `tsc` no new errors; the 30 Simple Entries suites green (847 tests); `yarn build:dev` left until the demo servers stop (it shares their `.next`). **Browser run** (local API on `caboodle_iw`, Claude off, $0, a synthetic two-deal table, recipe written in the JSON box since simple promotions get no recipe help): the Brand company's account and the brokerage account each went from the line to the wizard (8 imports offered), uploaded, previewed; the made-up account was asked once under the page's brand; answered with a record (brand account: 1 promotion, 232 events, 2 deals planned, "Save 1 promotion") or left out (brokerage: every deal listed with why); the deals drawer opened; cancelled, nothing saved, the 3 test imports removed. No page errors or failed calls. Calendar-layout files need the messy path (Claude) or blocks set by hand; not run.<br>**P16l fix COMMITTED 2026-11-30 as caboodle.web `08874470`:** the wizard's address with `?upload=` opened the upload on the first render, so a page loaded there (a reload) logged React hydration errors; it now opens just after. Found while saving the demo's promotions recipe ("Demo promotions", one for the Brand company's account and one for the brokerage in its brand, kept in `caboodle_iw` for the demo; a second upload of the layout starts from it, its account answered). ESLint clean; the wizard's Jest cases green; 0 page errors after.<br>**P16l entry fix COMMITTED 2026-11-30 as caboodle.web `5c8a4d7e`:** "Use the Import Wizard" only on pages with a brand in their address; on a brokerage's own pages (its Category Review) the line asked the server with the brokerage as the brand (a 403) before hiding. ESLint clean; 13 related Jest cases green; `tsc` no new errors.<br>The 12 imports on the brand pages, for the brand's people and brokerages working in the brand; P16a–P16m; decisions P16-1 to P16-15 | — |
| P17 The broker side | **Approved 2026-11-30 (IW-D61, all recommendations)** (§3: P17a–P17d, P17-1 to P17-6). **P17a COMMITTED 2026-11-30 as BE `985e3df2c`:** a third level, the brokerage's own, beside the platform and a brand: imports and saved recipes carry it (migration `ImportWizardBrokerageLevel`: a `Level` column on both, rows with a brand backfilled as the brand's, the rest the platform's; one with a brand is always a brand's), and lists, saved recipes, recipe matching and 404s keep the three apart. A brokerage's person who sends no brand works at its own level: "Brokerages can import" and the per-import "open to brokerages" (both off; admin settings gain them, and each import says whether it can be opened to brokerages or runs on their pages only), the Import Wizard module on the brokerage (a broker module in the catalog: the seed runs again, L36; Ask Caboodle's recorded hashes of the catalog file updated, IW-D62), and the import's own permission there. The AI gate holds a brokerage's own imports to its organization's AI switch and daily cap, as a brand's. **Category reviews** for the brokerage (`Brokerage.CategoryReview`): the brand pages' file and rules, compared with the brokerage's own reviews (no brand), confirmed into the same import job with no brand and the brokerage as the owner; its permission `category-review` Import on the brokerage. Admin lists show each import's level. **Checks:** build 0 errors, no new warnings (3,392; the migration's CA1505 and the catalog file's SA1117s as before); **11,630 tests green** (12 new: levels, brokerage access, targets offered and refused, upload, handoff, admin switches, the reviews loader); database tests on `caboodle_iw`: 17 green, with a new one running a brokerage's own category reviews through the real import job (written, left out, saved with no brand and the brokerage, the same file again adds nothing). The migration's Down checked. $0.<br>**P17b COMMITTED 2026-11-30 as BE `a876ad8f0`:** **Distributor APL** (`Brokerage.DistributorApl`) on a brokerage's own pages, through Broker's APL importer (`ImportDistributorAPLRequest`), run in the wizard's job as the person who confirmed with no brand (the job now runs a brokerage's own import on its brokerage). The preview checks the person's brands for Distributor APL Import (read from their access by user, so a background preview finds the same as the importer): the warehouse by name among all distribution centers, the product by the importer's UPC rule (leading zeros then dashes dropped, the stored UPC exactly; a product stored with leading zeros is not found, with why); item code and both costs above 0; lines already listed for the warehouse and the stored UPC (changed: item code, case cost, unit cost) or new; a repeated warehouse and UPC keeps the last row. The wizard writes the stored warehouse and UPC, so the importer finds both (L45). The template matches the importer's own class (API.Test). **Checks:** build 0 errors, no new warnings (3,392); **11,635 tests green**; database tests on `caboodle_iw`: 18 green, a new one running an APL file through the real importer (a tagged center: one line changed from a UPC written with a leading zero and dashes, one added, a repeat's last row kept, an unknown warehouse and a zero-led product left out; the importer refused none; the center and its lines removed). $0. | — |
| P18 Understanding the file | **Plan written 2026-12-01 (IW-D63), decisions P18-1 to P18-12 pending** (§3). Simple promotions first: P18a the page's own fields (L47), P18b several sheets, P18c column blocks (L48), P18d the rest of the layout catalog, P18e understanding then mapping with the explanation, P18f the screens, P18g the free layout suite, P18h the paid check. **Approved 2026-12-01 (IW-D64), built in one go.** **P18a COMMITTED** (BE `ec6283ea4` + `7a285f155`, web `9f898547`, admin `ced68e8`): the target's fields are the Simple Entries page's (19 incl. Brand and Plan year) plus 12 reading aids marked `ReadsInto`; Retailer replaces Account (a banner's name taken too); Banner, Category and Product Name narrow the APL lines (UPC first); EDLP rows save one all-year event per line (`PlannedLine.Edlp` → the save path's `IsEdlp`, `EverydayAllowance`), the same EDLP twice is one, two different clash; distributor deals not imported (P18-3); a file with no status at all imports (the page has none); the page's Comments first; questions say "retailer name". Screens: page fields first, "Read from the file" below with "Fills …"; Promotion Title; Retailer columns. Checks: BE 11,644 green, Import Wizard 1,052; DB test (promotions E2E: 42 events saved through the save path, distributor block left out) and M1 green; new `PromotionPageFieldsTests` incl. every import's fields = its template's columns; web tsc 2,123 (baseline), wizard Jest 51 suites / 1,027 green, eslint clean; admin tsc 0, eslint clean. Local "Demo promotions" recipes archived (P18-6). **P18b COMMITTED** (BE `7b216f08c`, web `9789f45f`, admin `99211c4`): several sheets with the same table, the sheet's name and a cell as sources, records per sheet. **P18c COMMITTED** (BE `5fba7f179`, web `fec596c2`, admin `619f701`): column blocks, product questions. **Next: P18e** (P18d after P18h, as planned). |
