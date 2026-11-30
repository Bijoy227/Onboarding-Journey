# Findings for the app team (outside Ask Caboodle)

Things found while building Ask Caboodle (October–November 2026) that sit in the app's own code. Ask Caboodle doesn't change app code (D6), so none of these were fixed. Each line says where it was found; the details are in [`ask-caboodle-be-implementation-plan.md`](ask-caboodle-be-implementation-plan.md).

Data problems in the stored rows (DI1–DI19) are a separate list: [`ask-caboodle-data-issues.md`](ask-caboodle-data-issues.md).

## 1. Security (do first)

| # | Finding | Where | Found in |
|---|---|---|---|
| S1 | A Claude API key is committed in `appsettings.Development.json` and `appsettings.Staging.json` (since `cf92952e`, 4 Mar 2026, on about 100 branches). **The owner is rotating it.** | `caboodle/src/Hosts/API/` | 2026-10-16 |
| S2 | A Google Geocoding API key is committed in the same `appsettings.Development.json`. Rotate it with S1. | `Geocoding:ApiKey` | 2026-10-17 |
| S3 | The KeHE crawler's validation errors can echo its request, KeHE login and password included, into `DataHub.DataSyncRuns."ErrorMessage"`. Redact the text before saving it (Ask Caboodle already stopped reading the column, D235). | `CrawlerClient.ToCrawlerCallExceptionAsync` | Develop sync 2 |
| S4 | The sync job sends the decrypted distributor password to the crawler over plain HTTP. | Data sync job | B10b |
| S5 | The admin's sync-run details show the full signed file URL. | Admin Sync Runs | B10b |

## 2. Wrong figures

| # | Finding | Found in |
|---|---|---|
| F1 | **Net revenue takes the allowances off twice** (question for Constance first): total revenue is already after allowances, then net = total revenue − total spend, and total spend includes TPR spend again. | C9 |
| F2 | After a back-dated distributor relink, the monthly report's actual rows for the old distributor stay beside the new ones (a refresh never removes actual rows), so actuals can count twice. | Develop sync 2 |
| F3 | The roll-up and forecast reports use older formulas than the promotion details screens. | C9 |
| F4 | On-screen velocity takes the weeks from the current page's products only, and rounds each product's units per store to 1 decimal before dividing. | C9.1 |
| F5 | KeHE's YoY % is shown as dollars. | B10b |
| F6 | The KeHE "Sales by product" screen labels units as cases. | C9 |

## 3. Behaviour that disagrees with itself

| # | Finding | Found in |
|---|---|---|
| B1 | Queued organization syncs (status 14) aren't counted by the store clean-up guard (`StoreCleanupSyncGuard.RunningSyncStatuses`), and `DataSyncJobService.ExecuteBatchAsync` doesn't re-check the guard before each queued run, so a clean-up can start between two runs of one organization sync. | Develop sync 4 (CS-1390) |
| B2 | Pushing a sandbox event whose banner has no distributor link on its start date gives it the current link's distributor, and the app then hides it. | Develop sync 2 |
| B3 | A relinked approved event with no price gets an empty price; a moved start date gives 0. | Develop sync 2 |
| B4 | A price import overwrote a price's valid-from date, unlike the edit screen. CS-1443 (PR #953/#955) appears to fix this: re-check. | Develop sync 2 |
| B5 | The KeHE sync's "connected brokerage" check accepts an inferred connection. | Develop sync 2 |
| B6 | Bulk "connect banners" can give a banner two distributors for one brand; the one-at-a-time link refuses it. | C9 |
| B7 | The older retailer-level distributor link and its markup are still read by the retailer detail, a sandbox event, broker "events with the same name" and the products report, and they block removing a distributor. | C9 |
| B8 | A bulk market overview applies the first row's banner, status and date to every product. | C9 |
| B9 | The distributor APL import checks the UPC without leading zeros but stores the raw one. | C9 |
| B10 | Rows released later from the unmapped queue keep KeHE's own region text (KeHE) or none (UNFI), unlike every other row. | C9.1 |
| B11 | One banners query hard-codes a brand id. | C9 |

## 4. Permissions and screens

| # | Finding | Found in |
|---|---|---|
| P1 | Retailer promo rules can be added, imported, exported and deleted by anyone signed in, and delete can empty the table. | C9 |
| P2 | The category-review save endpoint is labelled View (permission). | C9 |
| P3 | The Notify Brand email links to a brokerage-only screen. | C9 |
| P4 | The admin Sync Runs list calls `GET datahub/sync-runs`; the backend expects a POST. | B10b |
| P5 | The trigger labels for file uploads and "map existing data" show "Unknown". | B10b |
| P6 | The unmapped-records export polls the brand route. | B10b |

## 5. Performance (check on staging)

| # | Finding | Found in |
|---|---|---|
| R1 | Neither SPINS table has an index on the brand. Ask Caboodle's hourly check reads both whole (0.4 s locally). If staging is slow (DevOps step 8), add an index on `"DataUpload"."SPINSStoresInsight"("BrandID")`. | C6.1 |
