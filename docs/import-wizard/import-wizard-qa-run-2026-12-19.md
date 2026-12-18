# Import Wizard QA run, 2026-12-19: admin, brand user, brokerage user

A local run of **Distributor Sales Records** and **Retail Sales Records** with complex files, before QA tests staging. It covers a platform admin, a brand user and a brokerage user.

**Where:** `caboodle_cs1963` with the `*-sales-prospect` worktrees. The web and admin worktrees are staging plus CS-1963, so the wizard code is staging's. The brand was Bubbies Ice Cream, imported into **2024** months, which had no data.

**Result:** the admin and brand-user checks passed apart from one bug (F-01, Threshold recipes), ten smaller findings, and one data side effect that QA must know about (section 3). The brokerage run didn't happen: the broker account was never signed in. All test data has been removed (section 6).

The QA guide now has these findings: [import-wizard-qa-guide.md](import-wizard-qa-guide.md) §2 (warning), §7 (cost) and §9 (F-01 to F-11).

## 1. Test files

The files were made from Bubbies' real local rows: 600 KeHE and 450 UNFI rows from September 2026, re-dated to 2024. The Claude-only files were made up. They are kept outside the repo.

| File | What makes it hard |
|---|---|
| KeHE Full POD, Oct 2024 (394 rows) | 25 September rows, 15 unknown retailers, 10 unknown UPCs, 5 with quantity 0, 3 negative, 6 bracketed costs `(12.50)`, 6 costs like `$1,234.50`, 4 blank UPCs, a blank line and a Grand Total row |
| KeHE, the same month, clean (320 rows) | The replace check |
| KeHE file named November holding October rows | Month mismatch |
| KeHE, Aug 2024, a third with no UPC | Over the 10% rejected limit |
| UNFI Sales Detail `.xlsx` | Summary and Notes sheets around the data sheet, header on row 3, bracketed sales |
| UNFI page layout `.csv` | Some Chain values blank, bracketed sales |
| Threshold EL_SS_V1, sheets FEB2024, MAR2024, APR2024 | Header on row 7, a total row per sheet |
| Whole Foods portal: 3 weeks; 2 weeks overlapping one of them; 1 week with only a week-ending date | Title lines, the replace check, Period Length |
| Bad files: header only, one column, `.txt`, a random file named `.xlsx` | |

## 2. Results

### Platform admin

| Check | Result |
|---|---|
| Settings page | Pass. See F-07 for the labels |
| **All brands** → UNFI Sales Detail `.xlsx` (Claude on, messy files on) | Pass, with notes. The sheet question suggested "Sales Detail" (300 rows); F-03 on its wording. The header showed "1 row" until the Preview (F-04). Claude found header row 3. It mapped Chain to the blank Chain Name column and flagged it as not sure (F-11); I remapped it. Month and Year had to be given by hand (F-05). Preview 300/300, 0 rejected, `(151.00)` read as −151.00. Import is disabled for All brands, as designed. Saved as a team recipe. **2 Claude calls, $0.1948** |
| **For Bubbies** → the complex KeHE file | Pass. The team recipe applied; the admin tags it "Other organization" (F-06). 395 read, 357 to import, 33 skipped (25 September, 5 quantity 0, 3 negative), 5 rejected (4 blank UPCs and the Grand Total row: "UPC is required"). Estimate: 330 save, 27 wait. Left out: September 2024 (25 rows). Result "Imported with errors": 357 sent, **327 saved, 30 to Unmapped** (the known estimate gap of 3). In the DB, the bracketed costs were saved negative and `$` amounts were read |
| Import list, Usage, Imports tab, import drawer | Pass. The drawer shows the job's saved and waiting rows with the Unmapped Data link. Everyone lists only the platform team's imports; brand users' imports are under the Imports tab (F-08) |

### Brand user (Organization Admin of Bubbies)

| Check | Result |
|---|---|
| Distributor Sales Report → Upload → "Use the Import Wizard" | Pass. It opens the wizard with Distributor Sales Records picked |
| Clean KeHE, the same month again | Pass. The team recipe was tagged "Caboodle". The replace line named the 357 rows (327 + 30). Import stayed disabled until the tick. **318 saved, 2 to Unmapped, exactly as estimated.** The old rows were removed |
| UNFI `.xlsx` with the admin's team recipe | Pass. Chain was taken from column E as the admin had set it. Estimate 296/4, result **292 saved, 8 to Unmapped** (the known gap). 4 bracketed sales were saved negative. 12 rows with a blank chain were saved with no retailer name (the upload job's behaviour) |
| Threshold workbook | **Bug F-01.** Both the brand's own recipe and the Caboodle one hold `sheetName: "APRIL2026"`, so the Preview showed 0 to import: "The recipe is for sheet 'APRIL2026', but sheet 2 in this file is 'MAR2024'." The table drawer didn't fix it; editing the JSON did. After that: 303 read, 100 to import, 203 left out (February, April). **97 saved, 3 to Unmapped, exact** |
| UNFI file with KeHE picked | Pass: "…'s columns are a UNFI report's, not KeHE.", with Import as UNFI, KeHE or Threshold |
| File named November with October rows | Pass: the month chips, and "No row is for November 2024: the rows are for October 2024 (60 rows)" |
| A third of the rows with no UPC | Pass: "50 of 150 rows were rejected, more than the 10 % allowed. The most common reason (50 rows): UPC is required." |
| Bad files | Pass. The one-column file and the `.txt` gave "No table found". The random `.xlsx` gave "This file isn't text or a spreadsheet the wizard can read…". With the header-only file the recipe applied and nothing could be imported |
| Retail, 3 weeks | Pass, with F-02. Header row 4, 14 of 14 columns matched by name. The first Preview rejected all 240 rows for Period Length; after setting it, 240/240, $12,025.97 and 1,853 units. **240 saved.** Saved as a brand recipe |
| Retail, 2 weeks overlapping one | Pass. The saved recipe applied by itself and asked for Period Length again (known item). The replace line named the 80 rows for week ending 22 Nov, and Import waited for the tick. **160 saved, 80 replaced.** In the DB, 22 Nov holds 80 rows, not 160, and the two weeks total $11,467.83 as previewed |
| Retail, week-ending date only | Pass, with F-02. Matched by name (7 of 7). Period Length was set as a fixed value. 76 to import; 4 skipped because every figure was 0 (exactly the file's zero rows). **76 saved** |
| Retail Sales Report and Saved data | Pass. Net Sales $23,708 = the DB's $23,707.97. Saved data listed 5 periods (396 rows) with the right files. Deleting one week works, and the report follows. F-09 and F-10 found here |

### Brokerage user

**Not run.** The broker window was waiting for a sign-in that didn't come. Still to do: the UNFI page-layout file and a retail upload in Bubbies, and the Mine and Everyone lists.

### Not run

- Access checks AC-01 to AC-05: they need settings changes.
- SR-03 (a second brand's recipes).
- Claude on the brand side: Bubbies has no Organizations' AI row, so its imports matched by name.

## 3. Side effect: imports changed Bubbies' item statuses

After the run, `DataUpload.BannerSkuFirstSales` held **203 new rows** for Bubbies, all dated 2024. Before the run it held none, so the first-sale backfill has never run on this copy. `CRM.BannerSKUs` had **60 changes**:

| | Rows |
|---|---|
| Not Active → **Active**, with an Active date in Oct or Dec 2024 | 38 |
| New Banner SKUs created as Active | 22 |

The Regional Target page moved with them:

| Active card | Before | After the imports |
|---|---|---|
| Banners | 179 | 190 |
| Stores | 51,115 | 53,214 |
| POD | 318,666 | 331,133 |

The KeHE (October) and UNFI (December) imports activated SKUs. Threshold (March) made 52 first-sale rows but activated none.

Replacing the rows didn't undo any of this, as the [DSR flows audit](../distributor-sales/dsr-flows-audit-2026-12-18.md) (B1, B6) predicted. QA on staging will cause the same if they import into a real brand. The QA guide now warns about it (§2): use a test brand, and check that the backfill has run on staging first.

## 4. Findings

F-01 to F-11 are listed with their wording in the QA guide, §9. In order of weight:

| ID | Finding | Kind |
|---|---|---|
| F-01 | Threshold recipes for month-named sheets can't be reused on the next workbook. **Fixed afterwards** on `feature/CS-1963-sales-prospect-report` (backend `31e518e2b`, web `4066344d`, admin `6d3f086`; not pushed): a renamed sheet with the same columns is read with a note, other columns stop with what differs, the month check reads this file's sheet name, and Apply in the table drawer takes this file's sheet name. Checked with the real pair: the recipe made on sheet APRIL2026 (from the MAR26-MAY26 workbook) on the FEB24-APR24 workbook reads 303 rows, 100 to import, 203 left out (February, April), with the note "The recipe was made on sheet 'APRIL2026'. Sheet 2 in this file is 'MAR2024', and its columns are the same, so it is read." These are the numbers the hand-edited recipe gave. Not re-run in the browser | Bug |
| F-02 | Retail: a missing Period Length isn't flagged until the Preview rejects every row | Usability |
| F-09 | Retail Sales Report: weeks with no last-year columns count as $0 last year, so growth is overstated | Report |
| F-10 | Retail Sales Report: Brand and Category go blank when the newest upload lacks them | Report |
| F-05 | Month and Year aren't filled in from a mapped one-month Report Period | Usability |
| F-11 | Claude mapped Chain to a blank Chain Name column (flagged as not sure) | Claude |
| F-06 | Admin tags a team recipe "Other organization" | Wording |
| F-08 | Admin's Everyone list shows only platform imports | Wording or design |
| F-03 | "(unfi)" in lower case in the sheet question | Wording |
| F-04 | "1 row" in the header before the Preview | Display |
| F-07 | "Brand pages only" label; "Category reviews" listed twice | Wording |

Also seen:
- **The Claude cost of a messy workbook is far above the old "about 3 cents":** $0.19 for 2 calls on 300 rows. The guide now says so.
- **The known estimate gap (L56)** showed again, by 3 rows (KeHE) and 4 rows (UNFI). The clean KeHE and Threshold estimates were exact.

## 5. Real rows sent to Claude

The admin's **UNFI Sales Detail** workbook was built from Bubbies' real local UNFI rows. Claude and messy files were on for that import, so the wizard sent a sample of its rows to Claude (2 calls). This broke the rule that only made-up files go to Claude. No other test file with real rows went to Claude: the brand had no Organizations' AI row.

## 6. Cleanup (done)

On `caboodle_cs1963`:

- **Sales rows deleted:**
  - 707 Distributor Sales Records for 2024
  - 610 mapped rows: 318 KeHE, 292 UNFI
  - 620 raw rows: 320 KeHE, 300 UNFI
  - 13 Unmapped rows
- **First sales and item statuses reverted:**
  - the 203 first-sale rows deleted
  - the 22 new Banner SKUs deleted
  - the 38 changed Banner SKUs restored from `caboodle_iw`, which held them unchanged since September
  - Bubbies is back to 46,513 SKUs, 1,241 Active, and Regional Target shows 179 banners again
- **Retail:** the remaining 4 weeks deleted through Saved data. The upload history is kept.
- **Sessions and recipes:**
  - the open sessions cancelled
  - the two test recipes archived: "UNFI Sales Detail workbook (team, QA 19 Dec)" and "WFM weekly store item (Bubbies QA)"
- **Kept:** the import history (sessions, jobs, sync runs).
