# Distributor sales data: how it gets in, and where it goes wrong

Audit of the backend's `develop` at `2805c8a53` (17 Dec 2026, same as staging), 18 Dec 2026. Covers every way distributor sales rows reach `DataUpload.DistributorSalesRecords`, everything that changes them later, and the first-sale work merged on 15 Dec (CS-1279 first sale → Banner SKU Active, stores that stopped buying; CS-1281 New Stores / New Banners / New Placements / Top Banner cards).

**Verdict.** The main path works: every way in saves the rows through one of two save cores, and every save site then runs the store-retailer step and the first-sale step. On a Postgres copy, a first sale turned a Pending Banner SKU Active and the New Placements cards counted it. But there are gaps: 8 can lose or corrupt sales data, 7 make the first-sale data wrong or incomplete, and 12 make two paths give different results for the same data. None is a crash; most are silent.

Path keys used below (all under `caboodle/src/` in the backend repo):
- `SDH` = `Modules/Shared/Modules.Shared.Infrastructure/Services/SharedDataService/SharedDataHubService.cs`
- `IJS` = `Modules/Shared/Modules.Shared.Infrastructure/Services/Import/ImportJobService.cs`
- `DSI` = `Modules/Shared/Modules.Shared.Infrastructure/Services/SharedDataService/DistributorSources/DistributorSourceIngestionService.cs`
- `DSJ` = `Modules/Shared/Modules.Shared.Infrastructure/Services/DataSync/DataSyncJobService.cs`
- `FSQL` = `Modules/DataUpload/Modules.DataUpload.Application/Helper/DistributorFirstSaleSql.cs`

"Verified" means checked by reading the code and, where marked, by running it. "Reported" means found by the code read but not re-checked by a second reading.

**Update, 18 Dec 2026: the small fixes are made (§7).** A3, A4, A5, A6, A7 and C6 are fixed on backend branch `fix/distributor-sales-upload-fixes` and web branch `fix/distributor-sales-upload-fixes`. Neither branch is pushed. The medium fixes and the decisions in §5 are still open.

---

## 1. The ways in

There are more than three. All KeHE/UNFI paths end in the same save core (`SDH.SaveKeHeWithUnmappedHandlingAsync` / `SaveUNFIWithUnmappedHandlingAsync`). Other distributors end in `DSI.SaveAsync`.

| # | Way in | Who starts it | Ends in |
|---|---|---|---|
| 1 | **Data sync** | A Caboodle admin, by hand, for one brand + month (`POST datahub/sync`) or several brands of one organization (`POST datahub/sync-batches`). Nothing runs on a schedule. | `DSJ` → save core. UNFI is wired but uses the brand's own UNFI login and the old crawler endpoint, which is why only KeHE works in practice. |
| 2 | **Distributor Sales Records page → Upload** | A brand user with DSR import. KeHE or UNFI only; other sources link to the wizard. | `distributorsalesreports/import/chunk` + `import/start` → `IJS.ExecuteDistributorReportFileUploadAsync` → save core |
| 3 | **KeHE page / UNFI page → Upload** (Reports hub cards, still live) | A brand user with the `kehe` / `unfi` module | `kehe/import/chunk`, `unfi/import/chunk` → `IJS.ExecuteKeHEImportAsync` / `ExecuteUNFIImportAsync` → save core, once per month found in the file. Its own file layout, not path 2's. |
| 4 | **Import Wizard** | A brand user, or the Caboodle team for a brand (P20) | Converts the file into the app's template, then queues the **same job as path 2** (KeHE/UNFI) or `IJS.ExecuteDistributorSourceFileUploadAsync` → `DSI` (other sources) |
| 5 | **Resolving unmapped rows later** | Admin review (`ResolveUnmappedRecordCommand`, three branches) | `SDH.ProcessResolvedKeHeRecordsAsync` / `…Unfi…` / `SharedDataHubService.DistributorSources.cs` |
| 6 | **Rebuild endpoint** `POST datahub/report-sync/distributor-sales-records` | Anyone with DataHub entity-resolution upsert. Neither app calls it. | Deletes every brand's KeHE/UNFI sales and rebuilds them from the mapped tables (see A8) |

**Shared after-save steps (verified).** All five insert sites call `KeepStoreRetailersAsync` and then `DistributorFirstSaleService.ClaimFirstSalesAsync`: `SDH:450-451`, `SDH:853-854`, `SDH:1806-1807`, `SDH:2030-2031`, `SharedDataHubService.DistributorSources.cs:65-66`, and `DSI:113-114`. The wizard therefore gets every step the page upload gets. The one insert that skips both is the rebuild endpoint (path 6).

**Replace rule.** Every path replaces one brand + distributor + month: it deletes the month's raw, mapped, unmapped and sales rows, then saves the new ones (`SDH:872-896`, SQL `SDH:2165-2231`). Other sources replace per source + month inside one transaction (`DSI:300-324`). KeHE/UNFI paths have no transaction (see A1).

---

## 2. How this was checked

- Four independent code reads (sync + save core; the three file-upload paths; the wizard hand-off; every later process that touches sales rows), then each serious claim re-read and checked before it went in here.
- Existing tests on develop: DataUpload 646, Infrastructure 1,759, DataHub 3,541. All pass, 20 skipped. None runs the first-sale SQL, New Placements or a KeHE/UNFI replace against a database: they mock it.
- CsvHelper 30.0.1 (the app's version) run on small files, for the UNFI chain columns and number formats.
- **A scenario run on Postgres:** CS-1279's real `DistributorFirstSaleService` and CS-1281's real New Placements handler, run against a throwaway copy of the local database migrated to develop (`caboodle_iw_dsr`), with synthetic 2031 data. Results are in §4.
- Counts on the local database (a copy of dev, so they show a case exists; they are not production numbers).

**Not checked:** a real data sync (needs the KeHE crawler); staging or production data; anything in a browser; whether the UNFI crawler endpoint still answers; more than one API server running jobs.

---

## 3. Gaps

### A. Sales data can be lost or saved wrong (fix first)

**A1. A failed or empty sync or upload wipes the month. Verified (sync), reported (uploads).**
- The sync deletes the month's sales before it reads the new file (`DSJ:131`, then parsing at `DSJ:155` / `:163`).
- An empty file returns early (`SDH:485-488`) and the run is marked **Succeeded**. An unreadable file throws after the delete.
- Either way the month is empty until someone syncs again.
- Paths 2-4 (KeHE/UNFI) also delete, then save, with no transaction (`IJS:512` → `:521`, `:639` → `:648`). A failure part-way leaves the month empty or half-saved.
- Other sources (`DSI:300-324`) already do this correctly: one transaction, and no replace when nothing would be saved.

**A2. Nothing stops two imports of the same brand + month at once. Verified.**
- There is no lock on any path. Retail Sales has one (`RetailSalesStore.cs:20`, `pg_advisory_xact_lock`).
- Two runs (sync + upload, wizard + page, two wizard sessions) can each delete and then each insert, which doubles the month.
- Today only `WorkerCount: 1` per API server prevents it.

**A3. UNFI page: "Chain Name" is ignored, so the retailer is saved blank. Verified by running CsvHelper. Fixed (§7).**
- The code is `Chain = record.Chain?.Trim() ?? record.ChainName?.Trim()` (`IJS:2146`).
- The template marks "[*] Chain Name" required and "Chain" optional. But CsvHelper returns a blank "Chain" cell as `""`, not null, so Chain Name is never used.
- A file without a "Chain" column fails outright (`HeaderValidationException`).
- Result: rows with no retailer, which go to Unmapped or take the store's retailer.

**A4. KeHE/UNFI pages: a row with a blank month is saved as January 2000. Verified. Fixed (§7).**
- The code is `GetKeHEImportMonthKey` → `(January, 2000)` (`IJS:1019-1023`). The validator rejects only a non-blank bad month (`IJS:1110`).
- January 2000 is then replaced with those rows, and their first sale is fixed at 2000-01.

**A5. Distributor Sales Records page: nothing catches a wrong month. Reported. Fixed (§7).**
- Month and year come only from the picker. The year defaults to the current year, and the month has no rule (`StartDistributorReportFileImportRequest.cs:21-36`).
- Example: on 5 Jan 2027 someone uploads the December file and leaves the year at 2027. The rows are saved as Dec 2027, Dec 2026 stays missing, and Dec 2027 becomes the brand's "latest month" for the New Placements cards.
- The KeHE file carries `DateRangeSelected`, but nothing compares it with the picked month. The wizard does this check; the page doesn't, and it shows no "this replaces …" confirmation.

**A6. Bracketed negatives. Verified. Fixed (§7).**
- `RemoveSpecialCharacters` strips `(` and `)`, so a credit of "(12.50)" is saved as **+12.50**. This covers KeHE cost (`SDH:804`) and UNFI dollars, on the sync and the pages.
- In a typed decimal column (UNFI Cases Shipped on paths 1-2), "(2)" makes CsvHelper fail **the whole file**. On the sync that happens after the delete (A1). "1,234" reads correctly.
- Other sources read "(12.50)" as −12.50 and skip the row.

**A7. Renaming a product renames sales rows of every brand with that UPC. Verified. Fixed (§7).**
- `SDH:2329-2347` (`PropagateProductNameChangeByUpcAsync`) updates the KeHE, UNFI and sales tables `WHERE "UPC" = @upc`, with no brand filter.

**A8. The rebuild endpoint corrupts every brand's KeHE/UNFI sales if anyone calls it. Verified.**
- `POST datahub/report-sync/distributor-sales-records` (`SyncDistributorSalesRecordsRequest.cs`) deletes all KeHE/UNFI sales rows of **all brands** and rebuilds them from the mapped tables. While rebuilding, it:
  - uses the case packs of **one** brand (the first row's, `:62-63`)
  - rounds KeHE cases to whole numbers (`:177`; the save core keeps 2 decimals)
  - leaves KeHE Region empty
  - drops the raw values that later remaps need
  - runs no store-retailer step and no first-sale step
- No screen calls it. Remove it, or at least limit it to one brand and fix the case pack lookup.

### B. First-sale work (CS-1279 / CS-1281): right for the main case, wrong around it

All of these were run on Postgres (§4) except B6 and B7.

**B1. Nothing is ever undone.**
- The first-sale table only grows. Its dates only move earlier (`FSQL:137-151`), and inserts are `ON CONFLICT DO NOTHING` (`FSQL:169`).
- A re-upload that drops a row, a corrected store, brand data clear, a KeHE page Remove or the rebuild all leave behind the first-sale record and the Banner SKU it made Active.
- New Placements still counts them: in the run below, a corrected re-upload showed **2 new banners, 2 placements and Top Banner A**, where A has no rows that month (`NewPlacementsSql.cs` LEFT-JOINs the month's rows).

**B2. Only the first-ever month activates a SKU.**
- The claim activates a Banner SKU only when the pair's earliest month is the month just uploaded (`FSQL:176-185`). Anything that gives a pair history without passing through that moment means the SKU **never** becomes Active:
  - a store moved to another banner (store edit, merge, relink)
  - a UPC remapped to another product
  - a claim that failed once (the failure is logged and swallowed, `DistributorFirstSaleService.cs:60-67`), then a later month arrives
  - a product deleted and created again
- Is "make Active on the first-ever sale only" the rule we want, or "make Active when a not-Active SKU sells in the uploaded month"? This is a decision for Ornov and the owner.

**B3. Twelve later processes move or delete sales rows without the first-sale step:** UPC remap, store remap, store edit and Issues retailer/banner change, store merge and undo, duplicate clean-up, nightly relink, store-ID backfill, confidential repair, the rebuild, brand data clear and KeHE zero-quantity clean-up. Reported, except UPC remap: verified (`PromotedRecordPropagationService.cs:323-350`, called from `UnmappedDimensionStatusByValueUpdater.cs:853`, no claim afterwards). The store-retailer step is also skipped by most of them; it catches up only through the nightly relink, which is off in `appsettings.Production.json`. Reported.

**B4. A UPC on two catalog products of a brand gets no first sale at all.**
- The claim matches a product only when exactly one live product has that normalized UPC (`FSQL:76`). The save core picks one of the two arbitrarily (`DistributorSalesLookups.cs:153`, `TryAdd`).
- **Locally: 26 such UPCs in 11 brands.**

**B5. An earlier month uploaded later moves the first sale back, but the Banner SKU's Active date stays at the later month.** By design per commit 39782e213, but the two now disagree.

**B6. Release step: the first-sale backfill must run before anyone re-uploads old months. Verified by reading the SQL.**
- Without it, re-uploading a brand's earliest month treats every pair first sold that month as new. Their SKUs are made Active, with that old month as the Active date, overriding Not Active, Pending and Declined.
- The backfill is `POST distributorsalesreports/first-sales/backfill`; it does a dry run by default. Whether it has run on staging or production is not known here.

**B7. A placeholder catalog UPC (for example "N/A") matches every distributor row whose UPC has no digits. Verified.**
- Both sides normalize to `""` (`UpcNormalizer`, `DistributorSalesRules.cs:26`).
- Locally: 1 product.

### C. Two paths give different results for the same data

| # | What differs | Verified? |
|---|---|---|
| C1 | **Manufacturer Discontinued (CS-376):** the KeHE/UNFI first save drops these rows (`SDH:184`, `:545`). Resolving the same rows from Unmapped later saves them. Other sources save them. The wizard preview counts them as "will save". | Verified |
| C2 | **Another brand's UPCs:** other sources leave them out (`DSI:147`). KeHE/UNFI put them in **this** brand's Unmapped, where someone can map them to this brand's products. | Reported |
| C3 | **Customer Number:** the wizard requires it for other sources (`DistributorSalesSourceImportTarget.cs:41-45`), but the job doesn't. Rows with a blank number are dropped (up to 10%) or block the import. KeHE/UNFI don't require theirs. | Verified (wizard side) |
| C4 | **A source file whose rows were all left out** doesn't replace the month, even though the person ticked "replace". KeHE/UNFI always replace. | Reported |
| C5 | **Row errors:** they never reach the import job. The job shows Done, errored rows count as successes, and they are not in the error file (`IJS:531-565`). The KeHE/UNFI pages mark their sync run Succeeded even with errors. The sync marks the run Failed if any one row errored, although the rest saved. | Reported |
| C6 | **A failed upload leaves its sync run "running"** (the catch fails only the job, `IJS:305-309`). Store clean-up then sees a running sync and is blocked for the guard window. **Locally: 3 UNFI upload runs stuck since 16 Sep 2026.** **Fixed (§7)** for new failures; runs already stuck stay as they are. | Verified |
| C7 | **KeHE/UNFI page "Remove"** deletes only the raw KeHE rows (`DeleteKeHeRecordsRequest.cs:40`). Distributor Sales, mapped, unmapped and first-sale rows stay, so the DSR page still shows what the KeHE page removed. | Verified |
| C8 | **A re-sync or re-upload throws away the month's Unmapped decisions** (Ignored, Review later, partly resolved); they come back as new (`SDH:2040-2060`). | Reported |
| C9 | **Ignore flags set on rows already in sales** are not read by the reports, the claim or the cards. | Reported |
| C10 | **A new store's first row waits in Unmapped, but later rows at the same address go straight into sales.** One store's sales are split until someone reviews it. | Reported, intent unknown |
| C11 | **Brand data clear** removes the sales, but not the first-sale records or the Banner SKUs the claim created. | Reported |
| C12 | **Banner text on the sales row vs the banner the first sale uses:** the row's text can be blank while the store has a banner. The claim uses the store's banner first; the reports group by the text. | Reported |

### D. Minor
- The sync summary email goes to a hard-coded `admin@caboodle.com` with brand name "Brand" (`DSJ:359-367`).
- The wizard deletes its generated file when the import ends, so the sync run's file link stops working.
- KeHE cost is read as float, then turned into decimal, which loses cents above about $100k on one row. Fixed for the sales row by the A6 change (§7); the raw KeHE tables still store a float.
- The page upload shows CsvHelper's technical text on a header mismatch.
- An unsupported provider leaves the job Processing.
- Outside this audit: `appsettings.Production.json` and `appsettings.Staging.json` in the repo hold database passwords (known: the staging pipeline passes only the environment name).

---

## 4. Scenario run on Postgres (CS-1279 / CS-1281 code, synthetic 2031 data)

Setup:
- Retailer R with banners A and B. Stores S1 and S3 on A, S2 on B.
- Products P1-P4, plus P4b: same UPC as P4 with a leading zero.
- (A,P1) already Pending.

Each "upload" runs the same replace delete as the save core, then inserts the rows, then calls the real claim.

| Step | What happened | Result |
|---|---|---|
| 1. 2031-03: S1 buys P1 | First sale (A,P1) 2031-03; (A,P1) Pending → **Active** since 2031-03. Cards: 1 new store, 1 new banner, 1 placement, Top Banner A. | Correct |
| 2. Same month again | Nothing changes | Correct |
| 3. 2031-01 uploaded later | First sale moves to 2031-01; SKU still Active **since 2031-03** | B5 |
| 4. 2031-04: S3 (A) buys P2, then 2031-04 corrected: it was S2 (B) | (A,P2) **and** (B,P2) both Active. Cards for 2031-04: **2 new banners, 2 placements, Top Banner A**, although A has no rows that month. | B1 |
| 5. S1 moved to banner B, then 2031-05: S1 buys P1 | (B,P1) recorded with first month 2031-01; **not Active, no SKU created** | B2 |
| 6. 2031-06 saved with its claim failed, then 2031-07: S2 buys P3 | (B,P3) recorded 2031-06; **never Active** | B2 |
| 7. 2031-08: S2 buys P4 (UPC on two products) | **Nothing claimed**; New Banners 0, New Placements 0 | B4 |
| Speed | Claim for the largest local brand (545,028 rows, Sep 2026): **1.9 s**. It recorded 731 pairs, made 17 Active and created 7 (no backfill on this copy, see B6). | No timeout risk at this size |

---

## 5. Suggested order

**Small, safe fixes (done 18 Dec 2026, §7):**
- Brand filter on the product rename (A7).
- UNFI Chain / Chain Name (A3).
- Refuse a blank month on the KeHE/UNFI pages (A4).
- Close the sync run when an upload fails (C6).
- Read "(x)" as negative everywhere, as the source path does (A6).
- On the page upload: no default year, and compare the month with the file's dates where the file has them (A5).

**Medium:**
- Delete after the file is read, and delete + save in one transaction, as the source path does (A1).
- An advisory lock per brand + distributor + month around every replace (A2).
- Remove or restrict the rebuild endpoint (A8).
- Make the KeHE page's Remove consistent with Distributor Sales (C7).

**Decisions first (owner, Ornov):**
- The first-sale model: recompute it from the rows (so deletes and moves are reflected) or keep it append-only. Activate on the first-ever sale only, or on any sale of a not-Active SKU (B1-B3).
- What a duplicate catalog UPC should do (B4).
- One Discontinued rule for every path (C1); other-brand UPCs on KeHE/UNFI (C2); Customer Number for other sources (C3).

**Release:** run the first-sale backfill (dry run, then real) on staging and production before any old month is re-uploaded (B6). The same counts as §2 can be run read-only on staging to see how often A4, B4, B7 and C6 occur there.

---

## 6. Left in place for this audit
- Backend worktree `caboodle.backend-dsr-audit` (detached at `2805c8a53`). It holds one uncommitted test file, `caboodle/tests/API.Test/Audit/DsrFirstSaleScenarioTests.cs`, the §4 run. Never commit it.
- Local database `caboodle_iw_dsr`: a copy of `caboodle_iw` migrated to develop (240 migrations) with the synthetic 2031 rows. Safe to drop.

---

## 7. Small fixes made (18 Dec 2026)

Backend branch `fix/distributor-sales-upload-fixes` (worktree `caboodle.backend-dsr-fixes`), from develop `2805c8a53`. Web branch `fix/distributor-sales-upload-fixes` (worktree `caboodle.web-dsr-fixes`), from develop `2c078692`. One commit per fix. Nothing is pushed. The admin app has no Distributor Sales Records upload, so it has no change.

| Gap | What changes | Commit |
|---|---|---|
| A3 | The UNFI page upload uses Chain when it has a value, otherwise Chain Name, so files with only Chain Name keep their retailer and existing alias matches stay the same. A file with no "Chain" column now reads. | BE `69187f743` |
| A4 | On the KeHE and UNFI pages, a row with a blank month or date goes to the error file ("… is required") instead of being saved as January 2000. Skipped zero-quantity rows are still counted, whatever their month. | BE `e1c3ee9b2` |
| C6 | When the delete or the save throws, the upload marks its sync run Failed with the error, so the run stops counting as running. This covers the Distributor Sales Records page, the KeHE and UNFI pages (only the month that failed; earlier months stay Succeeded) and other distributors. If the run can't be updated, the job still fails with the original error. | BE `8575e98ca` |
| A6 | "(12.50)", "$(12.50)" and "12.50-" are negative in every KeHE and UNFI save: KeHE current and prior year cost (raw, mapped, unmapped and sales rows), UNFI sales dollars (all four tables) and UNFI page cases. This uses the other distributors' rule (`DistributorSourceRowRules.TryReadNumber`) through a new `DistributorAmount`. Any value that rule can't read is read the old way, so no value that used to read is lost. A bracketed number in a typed UNFI column (Cases Shipped, Average Cases Shipped, Weight) is now read as negative instead of failing the file. KeHE sales dollars are no longer rounded through a float. | BE `37181f2ab` |
| A7 | Renaming a product updates only that brand's KeHE, UNFI and sales rows with the UPC. The old method stays, so a rename job queued before the release still runs; it can be removed after the release. | BE `c8ddd0f18` |
| A5 | The page's start request refuses an invalid month or a month after the current one (UTC). On a KeHE upload, if the file's DateRangeSelected names another month than the one picked, the job fails before anything is replaced, with: "The file's DateRangeSelected is for October 2026, not November 2026. Nothing was saved: pick the month the file is for and upload again." A value that isn't a month is ignored. A file without the column (the wizard's generated file) is not checked. UNFI's Sales Details report has no date column, so it can't be checked. | BE `ec9dd12aa`, `191ad043c` |
| A5 (web) | The upload form starts with no year. The year picker stops at the current year. Months after the current month are disabled, and changing the year clears a month that becomes a future one. Month has an info icon: "The upload replaces the sales already saved for that distributor and month." | Web `2520f0e3` |

**Tests:**
- New and updated tests for each fix.
- The backend solution builds. The changed source files have no new warnings.
- Backend test projects, all passing:

  | Project | Passed | Skipped |
  |---|---|---|
  | Infrastructure | 1,803 | 2 |
  | DataHub | 3,541 | 18 |
  | DataUpload | 650 | 0 |
  | ProductSpecs | 266 | 0 |

- Web: the five Distributor Sales suites pass (39 tests). Lint and type check are clean on the changed files.

**Not checked:** a browser run of the form, or a real upload through the API against a database. The tests mock the database for these paths.

**At release:**
- Sync runs that are already stuck stay "running": 3 locally, and staging and production are unknown. To find them, look for runs at status 0-10 with no `CompletedOn` that are older than a day, then mark them Failed. That needs the owner's go-ahead per environment.
- The frontend uses the browser's local month and the backend uses the UTC month. So for a few hours on the 1st, a user ahead of UTC can pick a month the backend refuses. The backend then shows its message.
