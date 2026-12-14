# Import Wizard QA run, 2026-12-14

A local test of the two imports brands will use, **Distributor Sales Records** (KeHE, UNFI, another distributor) and **Retail Sales Records** (retailer portals), before QA tests staging. It ran on `caboodle_iw` with the three `*-distributor-sources` worktrees, in admin, a brand's window and a brokerage's window.

**Result:** both reported bugs are fixed. The run found 9 more bugs, all fixed. Everything is on `fix/CS-1276-import-wizard` in the three repos (17 commits with the CS-1362 pinned-reports fix), pushed on 2026-12-14 with PRs to develop: backend #1013 (Ornov, Efti), web #847 and admin #247 (Efti). Merge and deploy the three together. Five points below need a decision from the owner.

## 1. The two reported bugs

| Bug | Cause | Fix | Checked |
|---|---|---|---|
| **KeHE and UNFI can't be picked** (Admin → Import Wizard → Upload → Distributor Sales Records → All brands) | The access check allowed "all brands" only for imports the platform can map without a brand, and KeHE and UNFI (handed to the upload's own job) weren't on that list | BE `97a293692`: a platform admin maps KeHE and UNFI files for all brands. The recipe saved there is Caboodle's team recipe: a brand's KeHE or UNFI file in that layout finds it, read only. Admin `85d30da`: the preview says nothing is imported for all brands, only the recipe saved | KeHE, UNFI and Threshold can be picked in admin (All brands and A brand), in a brand's window and in a brokerage's window. A team recipe saved in admin was applied to the brand's file (tagged "Caboodle") |
| **Retail Sales Records switched on but not active in the upload window** | With no active retailer portal, the import had no target, so the window left it out | BE `a0afda219`: the import stays listed, marked as having no portal yet. Admin `91c3af7`: the card says "Add a retailer portal first", links to Data Sources and takes no file. Web `8c2fe424`: "No retailer portal yet, ask the Caboodle team"; the Retail Sales Report says no portal is set up | Whole Foods switched off for the check, then back on: both windows show the message and refuse a file. With a portal, the import works (section 3) |

**On staging,** Retail Sales Records needs a retailer portal before anyone can import: Admin → Data Sources → Add data source, kind *Retailer portal*, with its CRM retailer. Staging has none today. Brands can't use the wizard on staging yet either ("Brands can import" is off; read-only check).

## 2. Other bugs found and fixed

| # | Bug | Fix |
|---|---|---|
| 1 | UNFI's other export (the UNFI page's layout: Customer Name, Cust #, UPC, Warehouse, Cases, Sales, Date) matched only a few fields by name | BE `f9aaf8a39`: the UNFI fields know those headers; 14 of 17 now match by name |
| 2 | "Ask Claude again" showed with AI off and failed when clicked | BE `cb17ac535`: it shows only while Claude can answer the import |
| 3 | A Threshold workbook with one sheet per month (MARCH2026, APRIL2026, MAY2026) imported as one month without warning | BE `4abb16317`: a problem asks for Report Period to come from the sheet's name; the other months' rows are then left out and counted |
| 4 | The replace line under-counted the rows it replaces (175 shown, 180 replaced): automatically matched rows still in Unmapped were left out | BE `7c2067d42`: it counts every row of the month in Unmapped, as the upload's job removes them all |
| 5 | "Too many rejected rows" didn't say why | BE `2bb0d028c`: it names the most common reason and how many rows give it ("Period Length is required") |
| 6 | The retail preview showed **$0.00** for Gross $ Sales, Returns and last year when the file has no such column | BE `8139ef6e2`, web `2236588f`, admin `8e1e07d`: a total no row gives is left out |
| 7 | "1 rows" in the session header, the admin drawer and the replace line | Web `16185313`, admin `cd06bcc` |
| 8 | A .txt or .tsv file showed the spreadsheet icon | Same commits: the text icon |
| 9 | A link to a missing import showed "Request failed with status code 404" (admin) or nothing (web) | Same commits: "Import not found." |

## 3. What was tested

All passed after the fixes. The KeHE, UNFI and Threshold files were made from local rows; the Claude files were made up. Real files were never sent to Claude.

| Area | Checks |
|---|---|
| Admin, all brands | KeHE portal file (303 read, 275 to import, 28 skipped), saved as a team recipe. UNFI page layout (215/215), saved as a team recipe. Threshold 3-sheet workbook: the new sheet-month problem, then March with Report Period from the sheet name (120 to import, 240 left out), saved as v2 |
| Admin, for a brand | KeHE template for Rise & Puff: 27 of 30 matched, estimate 199/1, imported 199 + 1 to Unmapped, DB matches, Unmapped link opens |
| Brand window | KeHE portal file with the team recipe: replace tick required, 200 replaced, 249 + 26 saved, estimate exact, November untouched. UNFI Sales Detail xlsx (header row 3 found, 13 of 17 matched). Threshold May with the team recipe (estimate 116/4 = actual). Retail: QA portal file via Retail Sales Report → Upload (383 saved), then a second file replacing one week (95 replaced, 192 saved), report and Saved data follow, Saved data delete works |
| Brokerage window | UNFI page layout with the team recipe (209 + 6, estimate exact). Retail file replacing one week (96 replaced, 192 saved, no $0.00 totals) |
| Bad files | Header only, one column, a .txt, a random file named .xlsx, a UNFI file uploaded as KeHE ("Import as UNFI" offered), Cancel import |
| Claude on (cap $0.50) | Renamed KeHE columns (17 of 30, Month and Year asked), a new retail layout (11 of 44, imported, saved as a brand recipe, then archived), a messy workbook (header row 5 found, group rows skipped), "Ask Claude again" with a correction (version 3, one ask left), admin all brands. **5 calls, $0.0088.** With Claude off: the notice says columns are matched by name and Ask again doesn't show |
| Settings | Claude on and off; an organization's AI on and off; Open to brands on and off (the confirm "Close … to brands?" works) |
| UI | Web and admin wizard pages, Retail Sales Report, Saved recipes and Data Sources at 1280 px: no overflow, no console errors on the wizard pages. Admin dark mode: list, both previews, settings |

## 4. For the owner to decide (not changed)

1. **Estimate vs actual when stores are matched automatically.** On the UNFI xlsx the preview said about 179 save and 1 waits; the import saved 174 and 6 waited. The 5 rows had a store matched automatically, but they stay in Unmapped until someone runs *resolve*. Options: resolve them as part of the import, or count them as waiting in the estimate. The estimate is labelled "about", so this isn't wrong, but QA may ask about it.
2. **All-brands imports stay "Ready".** After the team recipe is saved there is nothing to import, so the session stays Ready in the admin list until it is cancelled. It could close itself as "Recipe saved".
3. **Brands don't see Caboodle's team recipes** in their Saved recipes list. The recipes still apply, read only, and are tagged "Caboodle" on the recipe step.
4. **Whole-file values aren't kept in a saved recipe.** A team recipe with Period Length "1 week" set for the whole file still asks "1 value needed" on every file. A *fixed value* is kept, so this works as designed today. For a portal whose files are always weekly, keeping the value would save a step.
5. **Turn on for staging,** when wanted: Brands can import and Open to brands (Distributor Sales Records, Retail Sales Records) in Usage & settings; add a retailer portal (section 1).

## 5. Found outside the wizard (not changed)

- **App-wide, from develop:** pages that import `AppEChart` directly answer the server render with a 500 ("window is not defined") and then render in the browser. This was checked on the Distributor Sales Report and the brand Dashboard. 25 files in src import it this way; the Retail Sales Report loads it with `next/dynamic` and is fine. This extends L51.
- Dev-only console warning "Encountered a script tag", from the theme script in `src/app/layout.tsx` (develop).
- Admin Unmapped Data: the status badge wraps as "Unmapp ed".
- A messy file's example under a field can come from a row the import skips (a "Region 1" heading shown as the Customer Number example). Cosmetic.
- caboodle.web `tsc` reports 2,809 errors, all in test files (jest-dom matcher types; L43). None are in app code.

## 6. Commits and PRs

| Repo | Branch | Commits |
|---|---|---|
| caboodle.backend | `fix/CS-1276-import-wizard` from `origin/develop` | `97a293692`, `a0afda219`, `f9aaf8a39`, `cb17ac535`, `4abb16317`, `7c2067d42`, `2bb0d028c`, `8139ef6e2` |
| caboodle.web | `fix/CS-1276-import-wizard` from `origin/develop` | `8c2fe424`, `2236588f`, `16185313`, `b1961f77` |
| caboodle.admin | `fix/CS-1276-import-wizard` from `origin/develop` | `85d30da`, `91c3af7`, `8e1e07d`, `cd06bcc`, `5277b1e` |

The same branch also carries the CS-1362 fix for pinned reports (web `b1961f77`, admin `5277b1e`). It is on this branch so that one pull request per repo takes everything into develop. The branch was first named `fix/CS-1276-import-wizard-qa`.

**PRs to develop:** caboodle.backend #1013 (reviewers Ornov, Efti), caboodle.web #847 and caboodle.admin #247 (reviewer Efti).
- **Before the fix:** a pinned report with many rows cut the extra rows off, and nothing scrolled.
- **After the fix:** the table scrolls inside its card, and its header and totals rows stay in view.

**Tests:**
- **BE:** the full suite and the database tests passed (section 8).
- **Web:** the 15 suites that touch these files passed (150 tests), and lint is clean. The pinned-report fix passed the 10 Ask suites (192 tests). It is not yet checked in the running app.
- **Admin:** `tsc` and lint are clean. Admin has no test runner.

## 7. State left on caboodle_iw

- **Wizard settings:** the same as before the run. Rise & Puff now has an organization AI row set to Off, which behaves as no row.
- **Kept for re-testing:**
  - Team recipes "KeHE Full POD Vendor (team)", "UNFI page layout (team)" and "QA Grocers weekly (team)".
  - The Threshold recipe at v2 (Report Period from the sheet name).
  - The retailer portal "QA Grocers (QA)", now **inactive** (CRM retailer Sprouts).
- **Rise & Puff data added**, on months that had none before:
  - KeHE December 2026: 249 rows, plus 26 in Unmapped.
  - UNFI December 2026: 209 rows, plus 6 in Unmapped.
  - Threshold May 2026: 116 rows, plus 4 in Unmapped.
- **Removed or archived:** the QA retail rows (deleted through Saved data) and the brand recipe "QA new layout (brand)". Whole Foods is unchanged.
- **Sessions:** every session from today is imported, failed or cancelled.

## 8. Full suites

- **BE, all 17 test projects:** 13,227 passed, 0 failed, 23 skipped (DataHub 3,541, Infrastructure 1,652, Broker 1,829, Intelligence 1,367, API 102 and the rest).
- **BE database tests on caboodle_iw** (`iw-dbtests.ps1`): 8 of 8 passed:
  - what an import replaces, on the real KeHE and UNFI tables (read only, with the new Unmapped count);
  - a retailer portal's rows and their cleanup (rolled back);
  - the wizard's tables, the AI gate and an organization's AI.
- **caboodle.web:** the 15 suites that touch the changed files passed (150 tests); the full Jest suite wasn't run (it overloads this machine while the servers run).
- **caboodle.admin:** `tsc` and lint are clean; admin has no test runner.
