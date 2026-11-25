# Import Wizard — Follow-ups

**Started:** 2026-11-22 · Things deliberately left for later, and issues found outside this ticket.

**Rule (IW-D15):** issues outside CS-1292 become separate tickets, but **no Jira tickets are created from here**. They are tracked in this file. Whoever raises a ticket adds its key in the "Ticket" column.

---

## 1. Issues found outside this ticket (Q55)

Found during discovery on 2026-11-21. Details in [discovery §11](import-wizard-discovery.md#11-found-along-the-way-outside-this-ticket).

| # | Issue | Where | Risk | Verified | Ticket |
|---|---|---|---|---|---|
| F1 | `datahub/import/unified/retailer` and `/store` are `[AllowAnonymous]` and **write data** | BE `Hosts/API/Controllers/Modules/DataHub/DataHubController.cs:54-74` | High: anyone can write retailer and store data | By hand | — |
| F2 | `banners/promorules/import` has no auth attribute | BE `BannersController.cs:419`, already listed in `tests/API.Test/Authorization/bare-endpoints-baseline.txt` | High | Listed in the baseline | — |
| F3 | The Brand sample file uses `BrandExportDTO` headers, which `GetRecords<BrandImportDTO>` would reject | BE `ExportSampleFileRequest.cs`, Brand case | Low: users get a sample they can't import | Scan only; recheck first | — |
| F4 | The webcrawler has committed `.env.*` files with AWS key-like values | `caboodle.webcrawler` | High: rotate keys and remove the files from history | Scan | — |
| F5 | The webcrawler returns public-read S3 URLs | `caboodle.webcrawler` | Medium | Scan | — |
| F6 | The BE calls `api/v1/kehe/supplier-brands`, which exists only on crawler `origin/staging`, not on `main` (prod) | BE `CrawlerClient`; crawler branches | Medium: fails in prod if the BE side ships first | By hand | — |
| F7 | Crawler staging and prod read `.env.development` | crawler deploy | Medium | Scan | — |
| F8 | `appsettings.*.json` in the BE hold plain-text secrets | BE | Already known | — | — |
| F9 | Hangfire jobs carry no user: `CaboodleJobFilter`, which would pass the caller's ID to the job, is commented out, so a job saving through EF stamps `CreatedBy` with an empty ID unless it sets the user itself (the master-data importer and the wizard's promotions save do) | BE `BuildingBlocks/Infrastructure/BackgroundJobs/Startup.cs:40` | Low: wrong audit columns on rows background jobs write | By hand (PR3a) | — |
| F10 | Ask Caboodle's ledger keeps no Anthropic request id, though the AI cost doc (§6) planned both ledgers to keep one for tracing a call. The SDK gives it on the raw response (`HttpResponse.RequestID`), as the wizard's client now reads it | BE `Modules.Intelligence.Application/Llm/` | Low: a single Ask Caboodle call can't be traced in Anthropic's console | By hand (P6a) | — |

## 2. Deferred inside the Import Wizard

| # | Item | Why it waits | Revisit when |
|---|---|---|---|
| L1 | UPC with a lost leading zero: pad or reject (Q30) | Rejecting is safe; padding is a guess | After real files show how often it happens |
| L2 | Admin-only escape hatch: a Claude-written script run in the sandbox for files the recipe can't express (Q23) | Not needed until real files show it | The "couldn't express" log shows repeated cases |
| L3 | Error report in the user's own layout (Q21) | The importer's error file is enough for v1 | Brand rollout, or CS-1276 |
| L4 | Sync-importer targets (Brand Products and others) need an adapter (Q20) | Not in v1 | Second slice. **Started in P12 (IW-D55)** with the background master-data lists Retailers, Distributors, Regions and Categories; P13 done (IW-D56): name matching (L11), then Banners, Delivery methods (sub-distributors), Distributor DCs, Retailer regions and Banner SKUs; next P14 price lists; Brand Products and product specs after the pilot |
| L5 | Merge the wizard's Claude client with Ask Caboodle's `ILlmClient` into a shared building block (Q34) | The other session is working in those files | Ask Caboodle work settles |
| L6 | Brand rollout: "Import Wizard" IAM module, per-organization AI switch, AI notice on the upload screen, per-organization daily cap (Q41, Q43, Q46, Q47) | v1 is platform admins only | Pilot proven |
| L7 | S3 lifecycle rule on `imports/wizard/` as a safety net (Q13) | Needs DevOps | Before production |
| L8 | ~~Can a sandbox container be deleted before Anthropic's 30-day reuse window ends (Q42)?~~ **Answered in P7: no.** The SDK we pin (12.55.0) has the Files API, `code_execution_20260521` and the container-upload block, but no way to delete a container; a file copied into one stays until it expires (30 days per Anthropic's docs). So P7 sends rows as text instead (IW-D41) | — | Only if the sandbox is ever built |
| L9 | CS-1276 §8.2: one line saying saved recipes live in the shared `MappingProfiles` (Q49) | The owner's document | Before CS-1276 starts |
| L10 | KeHE "Brand Item Location" import: which Caboodle table takes KeHE item × DC data (IW-D23) | Skipped by the owner for now | The owner brings it back |
| L11 | ~~Name → ID matching step (retailers, banners, distributors, products), reusing DataHub's entity-resolution aliases~~ **Closed by P13a (IW-D56):** names are matched by answer, rule, then approved retailer alias, and asked with suggestions; banners and products follow with their imports in P13b and P13c | — | — |
| L12 | "Packet" mode: one workbook feeds several targets (e.g. the onboarding checklist: product specs + price list) | v1 is one target per session; the user can upload the same file again | After v1 |
| L13 | Meaning carried by font colour (e.g. "red name = cc on all emails") isn't read | ExcelDataReader doesn't expose font colour, and Contacts has no such field | If a target ever needs it |
| L14 | Broker users (the onboarding checklist's broker sheet) have no importer; they're IAM users and invitations | Outside the wizard's targets | If the owner wants it |
| L16 | Duplicate emails or phones for the same brand, within the file or against existing contacts, are found only by the importer, after the import (its error file) | P4-5: the importer's error file lists them | Real runs show many |
| L17 | ~~Brand names in a file that don't match Caboodle's spelling are rejected by the preview (P4-3). The real contacts file had 9 of 24 unmatched against `caboodle_iw`. Today a `ValueMap` on Organization Name fixes it by hand; a helper could suggest the closest brands or remember aliases~~ **Closed by P13a (IW-D56):** the preview lists brand names that don't match with up to 5 suggestions; an answer in the recipe's `names` fixes them once, and a saved recipe keeps it | — | — |
| L18 | Title → retailer, banner or distributor answers stay in the recipe (PR2-16). Writing them back as DataHub aliases would let other imports reuse them, but approved aliases also drive DSR retailer matching platform-wide | Changes DSR matching for everyone; needs the owner and the DSR side | PR2b is in use and the same titles come back often |
| L19 | Undo an import: delete the promotions one import saved (the saved-records table lists them) | Not asked for; deleting promotions has its own screen | A wrong import reaches a brand |
| L20 | ~~A promotions save that stops half way (the server stops) leaves the session Importing; the promotions saved so far are recorded~~ **Closed by P8a (IW-D43):** the hourly cleanup job ends an import with no progress for 6 hours as Failed, saying how many were saved | — | — |
| L21 | The Simple Entries screen's own create saves the promotion, then its events, not in one transaction: an events failure leaves an empty promotion. The wizard deletes it again (PR3-8); the screen is left as it was (PR3-2) | Outside the wizard; the screen's behaviour wasn't to change | The screen's owners want it |
| L22 | ~~The wizard's analysis job runs without a user (F9), so its session events get an empty `CreatedBy`~~ **Fixed in P5b:** the job sets the uploading person as the current user | — | — |
| L23 | ~~The Anthropic SDK brings System.Text.Json 10 and related packages, which print "doesn't support net6.0 and has not been tested with it" in every project that references them. Ask Caboodle's projects already showed it (20 lines); with the SDK in DataHub (P6a) the 14 projects that reference DataHub show it too (about 56 more). The code itself adds no warnings~~ **Settled in P6a (owner, B):** `<SuppressTfmSupportBuildWarnings>true</SuppressTfmSupportBuildWarnings>` in the repo's `Directory.Build.props`, Ask Caboodle's included; total 3,388 | Remove the line when the solution moves to net8.0 | — |
| L24 | The organization's daily cap on AI-assisted imports (P6-10) never applies yet: the wizard is open to platform admins only, so P6b and P6c tell the gate the person is a platform admin. Brand users need the starter's real role passed (or stored on the session), and the per-organization switch for AI suggestions (Q47, agreed before brand rollout) | Not needed while the wizard is admin-only | Brand-user access to the wizard |
| L25 | The prompt's sample rows come from the detector's stored preview (the first 30 rows and the last 5), so a table whose header sits low gets few or no sample rows (one of the owner's files: none). The upload path only sends clean tables, which start near the top | Rare for clean tables; asking again on such a file sends headers only | P7 reads the file itself for messy files, so it applies to the simple path only (clean tables start near the top) |
| L15 | The preview runs inside the request. A 50 MB workbook could get close to the gateway's time limit; the fix is a background job (RecipeReview → Analyzing → Preview, polled like the upload) | A 199,999-row file takes about 2 s; the contacts sample takes 0.1 s | A real file takes more than ~20 s to preview, or P10 |
| L26 | ~~Saved recipes show no names: the API gives only the saver's user ID and organization ID (`createdBy`, `lastModifiedBy`, `organizationId`), and caboodle.admin has no user lookup, so the screens show neither who saved a recipe nor which organization "Other organization" is (P9b-9)~~ **Closed by P9d (IW-D49), no backend change:** caboodle.admin does have the lookups (`GET users/{id}`, `GET organizations/{id}`); the saved recipe drawer says who saved it and for which organization, each version who saved it, and "Other organization" names it on hover | — | — |
| L27 | ~~The platform settings row records nobody: `PUT admin/settings` doesn't set `CreatedBy` / `LastModifiedBy` (the other wizard writes set them from the caller), so they stay the empty ID and the Settings tab can say "Saved 2 hours ago" but not by whom (P9d-8)~~ **Fixed in P11 (IW-D54):** `MainDbContext` stamps no audit columns, so the handler now sets who saved the settings and when. A second save had also kept the first save's time | — | — |
| L28 | The Distributor DC importer finds the distributor by name among **all** distributors, delivery methods included, so a name a distributor shares with one of its delivery methods is refused ("More than one Distributor is named …"). In `caboodle_iw`: 25 of 74 top-level names; no DC sits on a delivery method (0 of 140). The wizard mirrors it (P13-5) | Outside the wizard: BE `MasterDataUploadService.DistributorDcImport`, which the existing upload uses too | The importer's owners: look up top-level distributors first |
| L29 | The Banner SKU importer's UPC rule drops one leading 0 from a 12-digit UPC (00 from 13 digits), then needs exactly one stored UPC **starting with** the rest. A product whose stored UPC keeps that zero, or is the start of another product's UPC, can't be named. In `caboodle_iw`: 397 of 4,065 products (249 leading zero, 148 prefix). The wizard mirrors it (P13-5, P13-7) | Outside the wizard: BE `MasterDataUploadService.BannerSkuRowError`, which the existing upload uses too | The importer's owners: exact UPC first, zero kept when stored |
| L30 | The Banner SKU importer finds the banner by letters and digits only, across all retailers, so banners whose names differ only in case, spaces or punctuation can't be named, even under different retailers. In `caboodle_iw`: 4 names, 8 banners. The wizard mirrors it (P13-5) | Outside the wizard: BE `MasterDataUploadService.BannerSkuRowError`, which the existing upload uses too | The importer's owners: a retailer column, or an exact match first |

## 3. Pilot review (P11, 2026-11-25)

Each open item above, sorted by when it's needed. The pilot is platform admins only ([pilot checklist](import-wizard-pilot-checklist.md)).

| When | Items |
|---|---|
| **Before the pilot** | L27 (fixed in P11). L7, the S3 rule: requested from DevOps; needed before production, while the cleanup job covers the pilot |
| **For the owner, outside this ticket** | F1, F2, F4 are high risk: raise them as tickets. F3, F5–F10 are lower; same route when convenient. L28–L30 (importer limits found in P13) for the importer's owners |
| **Before brand rollout** | L6 (IAM module, per-organization AI switch, AI notice, daily cap), L24 (the daily cap needs the starter's real role), L3 (error report in the user's own layout) |
| **When the pilot shows the need** | L1 (UPC leading zeros), L2 (a script for files a recipe can't express), L15 (preview as a background job, if a real file takes over ~20 s), L16 (duplicate emails or phones found only by the importer), L18 (title answers as DataHub aliases), L19 (undo an import), L25 (few sample rows when the header sits low) |
| **Later, by plan** | L4 (more targets), L5 (shared Claude client with Ask Caboodle), L9 (one line in CS-1276), L10 (KeHE item locations), L12 (one workbook, several targets), L13 (meaning in font colour), L14 (broker users), L21 (the Simple Entries screen's own save) |
