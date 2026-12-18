# Import Wizard: QA test guide (staging)

**For:** QA, testing on staging · **Written:** 2026-12-19, updated the same day after an internal run as admin, brand user and brokerage user · **Staging build:** the 2026-12-17 deploy (backend PR #1020, web #863, admin #256)

The Import Wizard takes a sales file in whatever layout it comes in. The person checks how each column is read (the **recipe**) and sees a **preview**. Nothing is saved until they press **Import**.

---

## 1. What to test

**All of the Import Wizard is on staging.** That includes the fixes from the internal QA run on 14 Dec (backend #1013, web #847, admin #247).

**In scope:** the two imports brands will use.

| Import | What it does |
|---|---|
| **Distributor Sales Records** | One distributor's sales for **one month**. The person picks the distributor inside the import: KeHE, UNFI, or another one on the Data Sources list, such as Threshold. The rows go where the Distributor Sales Report's own upload puts them. Matched rows are saved; the rest wait in Unmapped. |
| **Retail Sales Records** | A retailer portal's sell-through file, such as Whole Foods', for one or more weeks. The rows go into the Retail Sales Report. |

**Out of scope:** every other import in the Settings list (Contacts, Simple promotions, Retailers, Categories, SPINS, Category reviews and the rest). They are paused. Keep them **Off** and don't file bugs on them.

**Not on staging yet:** a few fixes to the Distributor Sales Report page's own upload. See section 10.

## 2. Setup

> **Warning: an import replaces data.** A Distributor Sales Records import replaces that brand's sales for that distributor and month. A Retail Sales Records import replaces the weeks it covers. Use a test brand, or months that have no data.

> **Warning: a Distributor Sales Records import also changes item statuses, and deleting the rows doesn't undo it.** After every KeHE or UNFI save, the first time an item sells at a banner it becomes **Active** there (Retail Item Status). The Regional Target page's Active figures move with it.
> - In the internal run, importing three **2024** months for a brand whose data starts in 2025 made **60 Not Active items Active**, dated 2024. Regional Target went from 179 to 190 Active banners. Replacing or deleting the rows left the statuses as they were; a developer had to restore them.
> - On staging, **use a test brand**, never a real brand's catalog.
> - Before testing, ask a developer whether the first-sale backfill (`POST distributorsalesreports/first-sales/backfill`) has run on staging. Without it, importing **any** past month counts as a first sale.

### Accounts

| Account | App | Used for |
|---|---|---|
| Platform admin | admin | Settings, Data Sources, importing for a brand, Caboodle team recipes |
| Brand user (an Organization Admin of the test brand) | web | The brand's own imports |
| Brokerage user connected to the test brand | web | Importing while working in the brand |
| A second brand **without** the Import Wizard module | web | Access checks |

### Settings

In admin, go to **Data Mapping → Import Wizard → Usage & settings → Settings**. Set the following, then press **Save**:

| Setting | Value |
|---|---|
| **Import wizard** | On |
| **Imports:** Distributor Sales Records, Retail Sales Records | On |
| **Imports:** all others | Off |
| **Brands can import** | On |
| **Open to brands:** Distributor Sales Records, Retail Sales Records | On |
| **Claude** | Off, until section 7 |
| **Monthly budget** | A small figure, for example $5 |

### Data sources

In admin, go to **Data Mapping → Data Sources**.

- KeHE and UNFI are built in.
- **Add a distributor**, if Threshold or another one isn't there: Kind *Distributor*, a name, *Quantity in the files*, Active.
- **Add a retailer portal:** Kind *Retailer portal*, a name (for example "Whole Foods Market portal"), its CRM retailer, Units, USD, Active.
  - Do the "no portal" check (RS-01) **before** adding it.

### Modules

In admin, go to **Platform → Module Configuration**. Make sure the test brand has all three of these modules:

- Import Wizard
- Distributor Sales Report
- Retail Sales Report

The brand user needs Import on each of them; an Organization Admin has it. If the web app doesn't show the change right away, reload. Access can take up to 5 minutes to refresh.

### Files

Prepare these files for the test brand. Use UPCs that are in the brand's catalog, so rows match.

| File | Used in |
|---|---|
| KeHE Full POD Vendor report, one month | DSR-01, DSR-02, DSR-11 |
| KeHE report holding rows for two months | DSR-05 |
| A KeHE file whose name says a different month than its rows | DSR-06 |
| UNFI Sales Detail, `.xlsx` (header on row 3) | DSR-07 |
| UNFI page layout, `.csv` (Customer Name, Cust #, UPC, Warehouse, Cases, Sales, Date) | DSR-04, DSR-08, DSR-13 |
| Threshold workbook with one sheet per month | DSR-09 |
| A sales file where more than 10% of rows have no UPC | DSR-10 |
| Retailer portal file, two or more weeks | RS-02, RS-06 |
| The same portal file with one week's figures changed | RS-03 |
| A portal file with only a week-ending date column | RS-05 |
| Bad files: header only, one column, a `.txt`, a random file renamed `.xlsx` | BAD-01 to BAD-04 |

## 3. Where things are

**Admin, under Data Mapping:**
- **Import Wizard:** the list of imports, plus Upload, Saved recipes, and Usage & settings (with the tabs Usage, Imports and Settings).
- **Data Sources**
- **Unmapped Data**
- **Data Sync**

**Web, on a brand's pages:**
- The **Import Wizard** icon in the header, next to Files.
- **Distributor Sales Report → Upload:** under the page's own upload, the line "A file in another layout? **Use the Import Wizard**".
- **Retail Sales Report → Upload**.

**Every import goes through the same steps:** Upload → the file is read → **Recipe** → **Preview** → **Import** → the result.

## 4. Distributor Sales Records

| ID | Who | Steps | Expected |
|---|---|---|---|
| DSR-01 | Brand user | Import Wizard → **Upload** → Distributor Sales Records → **KeHE** → drop the one-month KeHE file | The Recipe step matches the columns by name. Month and Year are given **for the whole file**, or come from the file's report period. The Preview header says "KeHE · *Month Year*". It shows the **Matching estimate** ("About N will save", "about N will wait in Unmapped for review", and the reasons) and "No KeHE rows are saved for *Month Year* yet, so nothing is replaced." Import shows **Sent / Saved / Unmapped / Refused**. **Distributor Sales Report** opens the report, and the month shows the new sales |
| DSR-02 | Brand user | Import the same file again | The Preview says "This import replaces the N KeHE rows saved for *Month Year*: X Distributor Sales Records and Y rows waiting in Unmapped." **Import** stays disabled until "Replace *Month Year* KeHE data" is ticked. Afterwards the month holds only the new rows, with no doubles |
| DSR-03 | Brand user | Distributor Sales Report → **Upload** → "Use the Import Wizard" | The wizard opens with Distributor Sales Records already picked |
| DSR-04 | Brand user | Pick **KeHE**, then drop the UNFI file | "*file*'s columns are a UNFI report's, not KeHE." with an **Import as UNFI** button, which works. Also drop a file before picking any distributor: it asks "Which report is *file*?" |
| DSR-05 | Brand user | Drop the two-month KeHE file | The Recipe says "One import is one month. The file's rows are for", with a chip and a row count for each month. The Preview says "Left out: *other month* (N rows)". **Change the month** goes back to the Recipe; picking the other chip previews that month |
| DSR-06 | Brand user | Drop the file whose name names another month | A warning chip: "The file name says *Month Year*" |
| DSR-07 | Brand user | **UNFI** → the Sales Detail `.xlsx` | Row 3 is found as the header row, and most fields are matched by name (13 of 17 in the internal run) |
| DSR-08 | Brand user | **UNFI** → the page layout `.csv` | 14 of 17 fields are matched by name |
| DSR-09 | Brand user | **Threshold** → the workbook with one sheet per month | A problem asks for the report period to come from the **sheet name**. After that, only the chosen month is imported; the other sheets' rows are left out and counted. **F-01 (section 9):** on staging today, if a saved recipe applies, the Preview can show 0 to import with "The recipe is for sheet 'APRIL2026', but sheet 2 in this file is 'MAR2024'." After the fix, the sheet is read with a note that it was renamed |
| DSR-10 | Brand user | The file with more than 10% of rows missing their UPC | Import is blocked. The message names the most common reason (here, the missing UPC) and how many rows have it |
| DSR-11 | Platform admin | Import Wizard → Upload → Distributor Sales Records → For **A brand** → the test brand → **KeHE** → file | The Preview says "For *Brand* · …". The tick reads "Replace *Brand*'s *Month Year* KeHE data". The import's drawer in the list shows saved and waiting rows, with a link to **Unmapped Data** |
| DSR-12 | Platform admin, then brand user | Admin: For **All brands (save the recipe only)** → KeHE → file → **Save recipe**. Then, as the brand user, upload a KeHE file in the same layout | Admin: "The recipe is saved for every brand to use; nothing is imported." Brand: the recipe is used by itself, tagged **Caboodle**, read only ("Saved by the Caboodle team for this distributor…") |
| DSR-13 | Brokerage user | Pick the test brand → Import Wizard → **UNFI** → page layout `.csv` | Same behaviour as the brand user. Under **Everyone**, the brand's list shows the import |
| DSR-14 | Platform admin | For **A brand** → pick a brand without the Distributor Sales Report module | Warning: "Distributor Sales Report is off for this brand: its people won't see these rows until it's on." |
| DSR-15 | Platform admin | After DSR-01 | **Unmapped Data** shows that brand's waiting rows for that distributor and month. **Data Sync** shows the run as finished. The report's Source filter lists the distributor |

## 5. Retail Sales Records

| ID | Who | Steps | Expected |
|---|---|---|---|
| RS-01 | Admin and brand user | With no active retailer portal | **Admin:** the Upload card says "Add a retailer portal first", links to Data Sources, and takes no file. **Web:** "No retailer portal yet". The Retail Sales Report says no portal is set up |
| RS-02 | Brand user | Retail Sales Report → **Upload** → pick the portal (if there are several) → the two-week file | UPC and Product Description are required; Period (or Period End with Period Length) is read. The Preview shows the portal, the weeks, and totals in the portal's currency. A total the file has no column for isn't shown (no **$0.00**). Import shows **Sent / Saved / Replaced**. **Retail Sales Report** shows the weeks |
| RS-03 | Brand user | Upload the file with one week changed | A replace line, and Import waits for its tick. Afterwards the changed week shows the new figures and the other weeks are unchanged |
| RS-04 | Brand user | Retail Sales Report → **Saved data** → delete the upload | The upload is gone and the report follows |
| RS-05 | Brand user | The file with only a week-ending date | Map the date as **Period End**. Under **more fields**, set **Period Length** to *Fixed value* → "1 week". Imports as weekly rows. Rows whose sales are all 0 are skipped with "Every sales figure is blank or 0, last year's included." |
| RS-06 | Brokerage user | In the test brand, repeat RS-02 | Works the same |
| RS-07 | Platform admin | Set the portal **inactive** in Data Sources | The portal is no longer offered in the wizard. Its saved sales stay in the report |

## 6. Saved recipes

| ID | Steps | Expected |
|---|---|---|
| SR-01 | After a good import: **Save recipe**, then upload another file in the same layout | The saved recipe is picked up by itself, and the import may go straight to the Preview. No Claude call is made |
| SR-02 | Import Wizard → **Saved recipes** | Versions are listed; rename and archive work (and restore, in admin) |
| SR-03 | Use a second brand | One brand's recipes are never shown to another brand |

## 7. Claude (optional, costs money)

A clean file costs under a cent per call. A messy one costs more: in the internal run, a 300-row UNFI workbook with title rows took 2 calls and cost **$0.19**. Keep the monthly budget small.

Use **made-up files** only: a messy file's rows are sent to Claude.

**Setup:**
- Turn **Claude** on.
- For brand-side tests, under **Settings → Organizations' AI**, add the test brand: on, with a number of imports a day.

| ID | Steps | Expected |
|---|---|---|
| CL-01 | A KeHE file with renamed column headers | A "Recipe by Claude" card. The fields are mapped even though the columns were renamed |
| CL-02 | **Ask Claude again** with a note | Works twice per import, then stops. The recipe's version goes up |
| CL-03 | **Messy files** on → a file with title rows and totals | The header row is found and the heading and total rows are skipped |
| CL-04 | Claude off | The notice says columns are matched by name. There's no "Ask Claude again" |
| CL-05 | A brand with no Organizations' AI row | Its imports are matched by name |
| CL-06 | Usage & settings → **Usage** and **Imports** | The month's calls and spend, and each import's AI calls |

## 8. Switches, access, bad files, screens

| ID | Steps | Expected |
|---|---|---|
| AC-01 | Turn **Import wizard** off | Admin's **Upload** is disabled: "The import wizard is turned off. Turn it on in Usage & settings." Brand users can't open or continue an import |
| AC-02 | Turn an import off, or close it to brands, then **Save** | Save asks first: "Turn off …?" or "Close … to brands?" |
| AC-03 | **Brands can import** off | The brand user isn't offered the imports, and the "Use the Import Wizard" line is gone |
| AC-04 | Use the brand without the Import Wizard module | No header icon and no line. The wizard's address goes to the dashboard |
| AC-05 | A user without Import on the Distributor Sales Report | Distributor Sales Records isn't offered |
| BAD-01 to BAD-04 | Upload each bad file | A clear message. Nothing is imported |
| BAD-05 | **Cancel import** at the Recipe and at the Preview | The status is Cancelled and nothing is written |
| UI-01 | Open an import's address with a wrong ID | "Import not found." |
| UI-02 | A file with one row | It says "1 row", not "1 rows" |
| UI-03 | A `.txt` or `.tsv` file | It shows the text icon, not the spreadsheet icon |
| UI-04 | 1280 px wide; admin in dark mode | Nothing overflows and nothing is unreadable |
| UI-05 | The lists | Web: **Mine** and **Everyone**. Admin's Imports tab: status and organization filters |

## 9. Known items: don't file these

These are known and wait for a decision from the product owner.

| What you'll see | Why |
|---|---|
| The estimate says "about N will save", but a few fewer save and more wait | Rows whose store was matched automatically wait in Unmapped until someone resolves them |
| An "All brands" import stays **Ready** after its recipe is saved | There is nothing to import, so it stays open until it is cancelled |
| A brand's Saved recipes list doesn't show Caboodle's team recipes | They still apply, read only, tagged "Caboodle" |
| A saved recipe asks for Period Length again on every file | A value given for the whole file isn't kept in a saved recipe. A fixed value is kept |
| A field's example on a messy file comes from a row the import skips | Cosmetic |

### Found in the internal run on 19 Dec: reported, don't file again

| ID | What you'll see | Where |
|---|---|---|
| F-01 | **Threshold:** a saved recipe for a workbook with month-named sheets can't be used for the next workbook. The Preview shows 0 to import and "The recipe is for sheet 'APRIL2026', but sheet 2 in this file is 'MAR2024'." Picking the sheet in the table drawer and pressing Apply doesn't fix it. Only editing the sheet name in the recipe's JSON does. **Fixed on `feature/CS-1963-sales-prospect-report` (19 Dec), not on staging yet.** Once deployed: a sheet renamed in the next workbook is read when its columns match the recipe, with the note "The recipe was made on sheet 'APRIL2026'. Sheet 2 in this file is 'MAR2024', and its columns are the same, so it is read." If the columns differ, the Preview stops and names the column that differs. **Apply** in the table drawer now takes this file's sheet name | DSR-09 |
| F-02 | Retail: when Period End is mapped but Period Length isn't, the Recipe step doesn't ask for it. The first Preview then rejects every row with "Period Length is required with Period End" | RS-02, RS-05 |
| F-03 | The sheet question reads "Which sheet holds your distributor sales records (unfi)?", with the distributor in lower case | DSR-07 |
| F-04 | Before the first Preview, an `.xlsx` import's header says "1 row". After the Preview it shows the real count | DSR-07 |
| F-05 | Month and Year must be given even when the file's Report Period is mapped and holds one month | DSR-01 |
| F-06 | **Admin:** a Caboodle team recipe applied to a brand's file is tagged "Other organization" (the brand sees "Caboodle") | DSR-11 |
| F-07 | **Admin Settings:** Distributor Sales Records and Retail Sales Records are labelled "Brand pages only", although admins can import them for a brand. "Category reviews" is listed twice | Setup |
| F-08 | **Admin's import list:** Everyone shows only the platform team's imports. Brand and brokerage users' imports are under **Usage & settings → Imports** | UI-05 |
| F-09 | **Retail Sales Report:** a week from a file with no last-year columns counts as $0 last year, so the growth figure is overstated (+71% with that week saved, +41% without it) | RS-05 |
| F-10 | **Retail Sales Report:** Sales by Product shows Brand and Category as "—" when the newest upload had no such columns, although older uploads had them | RS-05 |
| F-11 | **Claude, UNFI Sales Detail:** Claude mapped Chain to the *Chain Name* column, which was blank, and put it under "Not sure, please check". Check what it picks before importing | CL-03 |

**Tip:** Import, Cancel import, Saved data's Delete and a recipe's Archive each ask for confirmation in a small pop-up next to the button, not in a dialog.

## 10. Not on staging yet

These fixes are made but not merged. They are mainly for the **Distributor Sales Report page's own upload** and the old KeHE and UNFI upload pages. If you see the behaviour below on staging, it is already known.

| On staging today | After the fix |
|---|---|
| The page upload saves a bracketed amount such as `(12.50)` as **positive** (the wizard already reads it as negative) | Saved as negative |
| The KeHE and UNFI pages save a row with no month under **January 2000** | The row is refused |
| The UNFI page ignores **Chain Name** when Chain is blank, and fails on a file with no Chain column | Chain Name is used |
| Rarely: when the save itself fails, the sync run stays **Running** on Data Sync. This applies to wizard imports too | The run is marked Failed, with the error |
| Renaming a product also renames **another brand's** sales rows that have the same UPC | Only the product's own brand's rows are renamed |
| The page upload starts with a year filled in, offers future months and accepts them | No year is preset, and future months are refused |
| The page upload accepts a KeHE file whose report period is a different month from the one picked, and replaces the wrong month | Refused before anything is replaced, naming the file's month |

## 11. Reporting a bug

Include:
- The import's address (it holds the import's ID)
- The file, or a copy with the same layout
- The brand, the account and the app
- The step it happened on
- A screenshot
- The time it happened
