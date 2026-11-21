# Import Wizard — Discovery

**Date:** 2026-11-21 · **Read from:** BE `feature/ask-caboodle` @ `5adff4792`; caboodle.web and caboodle.admin `origin/develop`; caboodle.webcrawler `feature/kehe-report-filters` (+ `origin/staging`, `origin/main`).
**Method:** read-only. Four parallel scans plus spot checks; the facts that drive decisions were re-checked by hand: header gate, `ImportJob` columns, package list, CS-1276 sections, anonymous endpoints.
BE paths are relative to `caboodle.backend/caboodle/src/`.

---

## 1. Summary

1. **Every import today is CSV only.** It is parsed with CsvHelper 30.0.1. ClosedXML (0.104.2 / 0.95.4) is used only for exports. No import reads XLSX/XLS. EPPlus, NPOI, ExcelDataReader and MiniExcel are not referenced.
2. **Each template is a C# DTO class** with CsvHelper `[Name("[*] …")]` attributes (`[*]` = required). Sample files are generated from the same DTOs, so the .NET code is already the single source of truth for every template (architecture §10).
3. **Headers are checked strictly** (`FileExportHelper.GetRecords<T>`):
   - matching is by name, case-insensitive, and column order doesn't matter;
   - a missing required column rejects the file;
   - **any column that isn't a property's first `[Name]` also rejects the file**, so extra columns are not allowed.

   A generated file must therefore carry the exact template headers and nothing else.
4. **Two families of handlers:**
   - **Background:** the file is in S3, an `ImportJob` row exists, and a Hangfire job processes it, with status polling and an error CSV in S3.
   - **Sync:** an `IFormFile` stream goes to MediatR and the error CSV comes back inline as base64.

   The background family can be fed a generated file with **zero handler changes**.
5. **`DataHub.ImportJobs` already exists**, with status, progress counts, the S3 key and an error-file key. It has:
   - no list endpoint, so there is nothing to "resume" from;
   - no idempotency key and no Hangfire job id;
   - no cleanup or retention of import files.
6. **Hangfire 1.7.28 on PostgreSQL** gives durable background jobs in .NET today.
7. **AI infrastructure exists in the Intelligence module:**
   - `AnthropicLlmClient` (Anthropic SDK 12.55.0);
   - the static `ModelPrices` table;
   - token and cost fields per call;
   - a platform monthly budget with email alerts.

   The usage and budget tables are Ask Caboodle-specific; no generic AI ledger exists.
8. **The only Python service, `caboodle.webcrawler`, is not a fit:**
   - it is a synchronous Playwright crawler with no database, no job queue and no enforced auth;
   - it runs as one container per EC2 host, and a deploy is stop/rm/run, which kills in-flight work.

   The newer Python Boilerplate (§7.1) would be a better base, but no Python service is needed (decision IW-D2).
9. **Frontend:**
   - caboodle.web has chunked upload, job polling and error-file download (`useChunkedImport`), plus `xlsx` and AG Grid;
   - neither app has a column-mapping screen, a sheet picker, a generic wizard or an import history list.
10. **DSR overlaps heavily with CS-1276.** The CS-1276 analysis (2026-11-05, untracked in the BE tree) already designs the same wizard: read, check layout, map with confidence, preview, confirm, history. It adds:
    - saved **mapping profiles**;
    - .NET reading (CsvHelper + ExcelDataReader);
    - LLM suggestions only, via the Intelligence LLM client;
    - a new `RetailSalesRecords` fact table, so shipments and shopper sales are never added together.

---

## 2. Existing import paths

`MHP` = `MustHavePermission` (platform admin). `RM` = `RequireModule`. `BID` = `[BrandIDHeader]`.

### 2.1 Background handlers (ImportJob + S3 + Hangfire) — wizard-ready

| Target | Route | Permission | Entry point the wizard can call | Templates (DTO) |
|---|---|---|---|---|
| Master data (moduleType 2 Retailer, 3 Distributor, 4 Banner, 5 BannerSKU, 6 Contact, 7 Category, 8 PriceList, 9 ProductSpec, 11 DistributorDc, 12 Region, 13 RetailerRegion, 15 SubDistributor) | `masterdataupload/import/chunk`, status `import/{jobId}/status` | MHP(Import, MasterDataUpload, DataUpload) | `IMasterDataImportJobService.ExecuteImportAsync(jobId, userId, moduleType)` | `Modules.Shared.Application/DTOs/MasterDataUploadDTOs.cs` |
| Store List | `stores/store-list/import/chunk` | MHP(Import, Stores, Store) | `IImportJobService.ExecuteImportAsync(job, Guid.Empty, user, StoreListImport)` | `MasterDataUploadDTOs.cs:318-352`. Own reader, aliases accepted, no header gate |
| Monthly Report Actual | `tradespends/monthly-report/actual/import/chunk` | RM(MonthlyReport, Import) + BID | `IImportJobService.ExecuteImportAsync(job, brandId, user, …)` | `TradeSpend/.../DTOs/MonthlyReportDTOs.cs:174-229` |
| SPINS Stores Insight | `spins/import-stores-insight/chunk` | RM(Spins, Import) + BID | same, ModuleType 21 | `SPINSImportExportDTO.cs:202-240` |
| Category Review | `brokers/category-reviews/import/chunk`, then `/import/start` | RM(CategoryReview, …, OrganizationLevel) + BID | `ExecuteCategoryReviewFileImportAsync(...)` | `CategoryReviewImportDTOs.cs:5-30` |

Prerequisites for calling these from the wizard:
- the generated CSV is in S3;
- an `ImportJob` row exists with `S3Key` set and `Status = Pending`;
- the brand is passed explicitly, so no HTTP context is needed.

### 2.2 Sync handlers (Stream → MediatR → inline error file) — need an adapter

- Brand categories, products and price list: `categories/import`, `productspecs/import`, `pricelists/import`. RM(CategoriesProductsPricing, Import) + BID.
- Distributor APL: `brokers/apl/import`.
- SPINS Items Ranking: `spins/import-items-ranking`.
- Retailer Promo Rules: `banners/promorules/import`. **No auth attribute.**
- Brands: `brands/import`.
- Data mappings: `datamappings/import`.
- Legacy master data: per-entity routes, `[Obsolete]`.
- Legacy stores and DCs.
- DataHub unified retailer/store. **`[AllowAnonymous]`.**

To run these from a background job, an adapter has to:
1. set the brand context (`ICurrentUserInitializer.SetBrandID`), because `IAccessContext.GetActiveBrandIdAsync` reads the `BrandID` header;
2. re-check authorization, which today lives only on controller attributes;
3. move the inline error file into S3.

### 2.3 Excluded on purpose (DSR family)

- KeHE: `kehe/import`, `kehe/import/chunk`, `kehe/format`.
- UNFI: the same three.
- `distributorsalesreports/import/chunk` + `/import/start`.
- `masterdataupload/keHes`, `/unfis`.
- The crawler sync.

See §8.

---

## 3. Templates, formats, duplicates

- **Template download.** Every sample file is generated by writing an empty `List<DTO>` with CsvHelper (`FileExportHelper.ConvertToCsvFile`). None are static files.
  - `masterdataupload/sample-file?fileCategory=N`, with `FileCategory` 1–17
  - `productspecs/export-sample-file`
  - `pricelists/export-sample-file`
  - `spins/format/{isItemsRanking}`
  - `brokers/category-reviews/export?isSampleFile=true`
  - `tradespends/monthly-report/actual/import/template`
- **Same entity, different headers.** Brand-side and master-data templates differ, e.g. `[*] Unit UPC` vs `[*] UPC`, or `Per Unit Price ($)` vs `Per Unit Price`. Each target needs its own definition.
- **Values.** All values are read as strings and parsed in the handlers. Row numbers in errors are `index + 2`.
- **Dates:**
  - category review: `MM/DD/YYYY`, `M/D/YYYY`, `M/D/YY`;
  - brand price list: `TryParseExact` M/d/yyyy-style;
  - master BannerSKU and PriceList: culture-dependent `DateTime.TryParse`;
  - SPINS period: `# Week End MM/DD/YY`.

  The wizard should write one unambiguous format per target.
- **Duplicates, upserts and idempotency.**
  - Within one file, the last row wins.
  - Master ProductSpec upserts by cleaned UPC **across all brands**.
  - Contacts are insert-only and reject a duplicate email or phone per brand.
  - Monthly report deletes the matching Actual rows, then inserts.
  - SPINS and promo rules are insert-only with no dedup.
  - **No import has an idempotency key or file hash.** A re-run Hangfire job imports again; only category-review start checks for Pending.

## 4. Job tracking, errors, S3

- **`DataHub.ImportJobs`** (`Modules.DataHub.Domain/Import/ImportJob.cs`).
  - Columns: `BrandID` (`Guid.Empty` for master data and store list), `ModuleType`, `Status`, `S3Key`, `S3UploadID`, `S3PartsETagsJson`, `FileName`, `ContentType`, `FileSize`, `TotalRows`, `ProcessedRows`, `SuccessRows`, `FailedRows`, `SkippedRows`, `ErrorFileS3Key`, `ErrorFileName`, `ErrorFileSize`, `ErrorMessage`, `StartedOn`, `CompletedOn`, plus the audit columns.
  - Status values: Pending 5, Uploading 7, Processing 10, Done 15, PartiallyDone 17, Failed 20, Cancelled 25.
- **Status DTO.** `ImportJobStatusDto` carries `ProgressPercent`, `Outcome` and `ErrorFileUrl`. The URL is presigned when the client polls and is valid for 6 h.
- **Error file.** A CSV of the failed rows with the original columns plus `Error Message`, stored at `imports/errors/{brandId|Guid.Empty}/…`.
- **S3 (`IFileStorageService` / `AwsS3StorageService`).**
  - It offers multipart `UploadChunkAsync`, `UploadStreamAsync`, `DownloadAsync`, presigned GET `GetFileUrl` and `CopyObjectAsync`.
  - There is no presigned PUT for browsers. Uploads go through the API in 5 MB chunks.
  - Key convention: `imports/{kind}/{guid}.{ext}`.
- **Retention or cleanup** of import files or `ImportJobs`: not found.

## 5. Background jobs

- Hangfire 1.7.28 with `Hangfire.PostgreSql` 1.9.6, queues `default` and `notdefault`. Jobs are enqueued through `IJobService.Enqueue<T>`.
- Recurring jobs are registered by hosted services (e.g. `SoftDeletePurgeJobRegistrar`, `AskPinCheckJobRegistrar`).
- Jobs take `userId` as an argument, because the activator filter that stamps the user is commented out.
- Import jobs have no `[AutomaticRetry]`. They catch exceptions and mark the job Failed.
- No outbox pattern.

## 6. AI infrastructure (Intelligence module)

- **Client.** `Modules.Intelligence.Application/Llm/AnthropicLlmClient.cs : ILlmClient`, a singleton configured from `IntelligenceSettings` (`ClaudeApiKey`, `Model`).
  - `ReplyAsync(model, system, userText, maxTokens)` makes one non-streaming call with no tools, thinking or caching.
  - `StartConversation(...)` supports tools.
- **Prices.** `Llm/ModelPrices.cs` is static code, checked at startup by `AskModelPriceCheck`.
  - Haiku 5.5: $0.10 / $0.50 per MTok.
  - Sonnet 5.5: $2 / $10.
  - Opus 5.5: $4 / $20.
  - Cache write is 1.25× input (2× for the 1-hour TTL); cache read is 0.05–0.1×.
  - `LlmUsage` holds input, output, cache read, cache write, 1-hour cache write and web search counts.
- **Usage and budgets.**
  - Per-call cost is stored on `AskMessage` and `AskPromptImprovement` (`CostUsd` + tokens).
  - `AskBudgetMonitor` warns at thresholds of `PlatformMonthlyBudgetUsd` and of each organization's budget (log + email).
  - The budget SQL sums only these two Ask tables, so **an Import Wizard call needs its own ledger and its own budget sum.**

## 7. Python service (`D:\Fork\caboodle.webcrawler`)

- **Stack:** FastAPI 0.116, pydantic v2, Python 3.11, Playwright + Chromium, boto3.
  - No database, no SQLAlchemy, no queue.
  - No openpyxl, pandas or anthropic.
- **Execution:** every call blocks. At most 2 browsers run at once. Durability comes from BE Hangfire jobs, each making one blocking HTTP call with a 10-minute timeout.
- **Auth:** none enforced. The JWT helpers exist but no route uses them. Port 8000 is published, and the BE sends no auth header (`CrawlerClient`, `CrawlerSettings:BaseUrl`).
- **Deploy:** Bitbucket pushes to ECR, then SSH `docker stop/rm/run` on EC2. `main` (prod) is 6 months behind `staging`, and staging/prod read `.env.development` (known bug).
- **Verdict:** if Python is used, it should be a **new, separate service**: its own container, auth, job/checkpoint tables or BE-driven steps, and presigned S3.

### 7.1 Python Boilerplate (`D:\Fork\Python Boilerplate`, reviewed 2026-11-22)

**What it has:**
- FastAPI 0.116.1, pydantic 2.11.7, SQLAlchemy 2.0.41 async (asyncpg) with alembic;
- Redis cache, S3/MinIO storage services, python-dateutil, charset-normalizer;
- JWT (HS256 with a shared `SECRET_KEY`), roles and audit logs;
- a two-stage Dockerfile that runs as a non-root user (python:3.11-slim), and docker-compose with Postgres and Redis.

**What it doesn't have:**
- **No durable job queue.** It has APScheduler 3.10.4 with an in-memory job store, which runs cron-style tasks; jobs are lost on restart or deploy.
- **The JWT check verifies only the signature**, with no issuer or audience check. It would need a dedicated service token for .NET → Python calls.
- **Its own identity tables**, which a Caboodle service wouldn't use.
- No openpyxl, pandas or anthropic packages.
- `requirements.txt` is UTF-16.

**Outcome:** it would make a new Python service much quicker to start. The crawler's Docker and Bitbucket setup could also be reused. **But the recipe approach (decision IW-D1) needs no Python service** (IW-D2): Claude studies messy files with Python in Anthropic's sandbox, and .NET applies the recipe.

## 8. Distributor Sales Records and CS-1276

**`DataUpload.DistributorSalesRecords`:**
- `Source` (`Provider` UNFI=1, KEHE=2, SPINS=3), `BrandID`, `StoreListEntryId`, `ReportDate` (1st of the month);
- store and retailer text, `UPC`, product fields, `CasesShipped`, `SalesDollars`, `Units`, `Pack`;
- raw values and ignore flags.

What it doesn't have:
- no FKs, no unique constraint, and no index on `BrandID` / `ReportDate` / `Source`;
- no distributor, week or period columns.

**Today's flows.** KeHE and UNFI each have four ways in:
1. crawler sync (UNFI is blocked by hCaptcha);
2. raw portal CSV;
3. Caboodle template;
4. legacy raw-only endpoints.

Each flow writes four tables (raw, mapped, unmapped and DSR) plus mapping suggestions and store-matching rows. Re-upload **hard-deletes** brand × month × source, with no transaction, lock or hash check.

**Downstream consumers:**
- 15 report endpoints;
- promotion velocity (which picks the source by distributor name);
- TradeSpend plan vs actual;
- Ask Caboodle (catalog hard-codes `Source` 1/2; row security on `BrandID`);
- a full-rebuild endpoint that deletes **all** DSR rows and rebuilds them from the mapped tables;
- store tools and rename propagation.

**What this means for the wizard:**
- A wizard that wrote DSR rows directly would see them wiped by the rebuild.
- Its rows would skip review, relink and propagation.
- Ask Caboodle couldn't interpret them.
- They would conflict with CS-1276's `DataSources`.

**CS-1276** (`caboodle/docs/business/CS-1276-generic-dsr-upload-analysis.md`):
- §5.2 pipeline: read → map (profile) → normalise → validate → resolve → commit.
- §7.1 wizard; §8.2 `MappingProfiles` (Layout / Columns / FileValues jsonb, `HeaderSignature`, versions, system profiles).
- §8.5 components: `IFileTableReader`, `ILayoutDetector`, `IMappingProfileMatcher`, `IMappingSuggester`, `ISalesFactWriter`.
- Phase 5: LLM suggestions via the Intelligence client.
- Option D (AI maps everything automatically) is rejected.
- Planned routes: `/salesuploads`, `/datasources`, `/mappingprofiles`.

## 9. Frontend

- **caboodle.web:** Next 14.2 App Router, AntD 5 + PrimeReact + Tailwind, React Query v4, axios, Zustand; also `xlsx` and AG Grid 31.
  - Brand pages live under `[organizationID]/[brandID]/`.
  - Gating uses `useModuleAccess().can(slug, "import")`.
  - Reusable pieces:
    - `useChunkedImport` and `chunked-import.service.ts` (add an entry to `PROVIDER_BASE_PATH`);
    - `BulkUploader`;
    - error-file helpers;
    - antd `Steps`.
- **caboodle.admin:** Next 16, AntD 5, React Query v4. There is no xlsx library and no client permission gate; the server's 403s drive the UI.
  - The CRM Data Upload grids use the sync multipart `UploadComponent`.
  - The Stores import (`StoreImportUpload` / `useStoreImport`) has chunked upload, a 3 s poll and resume through `?importJobId=`, which is the closest thing to resume today.
- **Common job contract:** status 5/7/10/15/17/20/25, `progressPercent`, row counts and `errorFileUrl`.

## 10. Answers to architecture §20

| # | Question | Answer |
|---|---|---|
| 1 | Importable entities and templates | §2. 12 master-data types, Store List, Monthly Report Actual, SPINS ×2, Category Review, brand Categories/Products/Price list, APL, Promo Rules, Brands, Data mappings, plus the DSR family. Each template is a DTO class. |
| 2 | Handlers callable without a controller | Background family (§2.1), through the job services. The sync family through `ISender`, but it needs brand context and an authorization re-check. |
| 3 | Best shared boundary | Generated CSV in S3 + `ImportJob` row + the existing job service method. |
| 4 | Existing session/job/audit tables | `DataHub.ImportJobs` can be reused for the importer step. No session or wizard concept exists. `AuditableEntity` columns only. |
| 5 | DSR fields, keys, duplicate rules | §8. No unique key. Replace = hard delete of brand × month × source. Owned by CS-1276. |
| 6 | Reuse the existing error report | Yes for background targets: the error CSV is written in the generated template layout. A report in the user's *original* layout would be extra work (CS-1276 wants that). |
| 7 | File, stream or S3 key | Background: S3 key on `ImportJob`. Sync: `Stream`. |
| 8 | File sizes / row counts | Not defined today. SPINS legacy caps at 30 MB; chunked uploads have no limit. Proposal in decisions IW-Q12. |
| 9 | Error-report retention | Not defined. Links expire after 6 h, files are never deleted. Proposal in IW-Q13. |
| 10 | Session inactivity window | Not defined. Proposal in IW-Q13. |
| 11 | First entities | Decision IW-Q3. |
| 12 | Durable worker in Python | No (§7, §7.1). Hangfire in .NET is durable. Decided: no Python service (IW-D2). |

## 11. Found along the way (outside this ticket)

- **`datahub/import/unified/retailer` and `/store` are `[AllowAnonymous]` and write data** (`Hosts/API/Controllers/Modules/DataHub/DataHubController.cs:54-74`). Verified by hand.
- **`banners/promorules/import` has no auth attribute** (`BannersController.cs:419`). It is already in `tests/API.Test/Authorization/bare-endpoints-baseline.txt`.
- **The Brand sample file uses `BrandExportDTO` headers**, which `GetRecords<BrandImportDTO>` would reject (`ExportSampleFileRequest.cs`, Brand case). Reported by the scan, not re-checked.
- **The webcrawler** has committed `.env.*` files with AWS key-like values, returns public-read S3 URLs, and the BE calls `api/v1/kehe/supplier-brands`, which exists only on crawler `origin/staging`. It is not on `main` (prod), `origin/develop` or the checked-out feature branch.
- **`appsettings.*.json`** in the BE holds plain-text secrets (`CredentialSettings`, connection strings). This is already known.
