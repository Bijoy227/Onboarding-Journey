# Import Wizard — Distributor Sales Records (P19)

**Plan written 2026-12-06 · approved 2026-12-07 with all recommendations (IW-D66) · P19a committed `b108f5e5b`; P19b committed `ee3bddac9`; P19c committed `da9ffa8d7`; P19d committed (BE `947c6d23e`, `362178d4f`; caboodle.web `22cd05fd`, `cae57499`; caboodle.admin `251a4a1`), browser run passed; P19e free part committed (BE `77ce2fa0b`); the paid check waits for the owner's real files (P19-13).**
Read from BE `feature/CS-1292-import-wizard` @ `f446885aa`, caboodle.web `feature/CS-1292-import-wizard` @ `97f59caa`, caboodle.webcrawler `feature/kehe-report-filters`, local `caboodle_iw`.

## 1. What was asked (owner, 2026-12-06, IW-D65)

- The wizard is paused for every import built so far. **The next import is Distributor Sales Records.**
- Distributor Sales Records hold the **KeHE and UNFI data combined**. The separate KeHE and UNFI places (their own saving and reports) are no longer used.
- First, find out how data is saved to Distributor Sales Records: which columns come from the user's file and which are worked out. **Only the columns from the user's KeHE or UNFI file should be mapped by the user.**

## 2. How Distributor Sales Records are saved today

### The way in

- **Distributor Sales Report page → Import** (caboodle.web `components/data-upload/distributor-sales-report/DistributorSalesReportImport.tsx`).
  - The person picks **Provider** (UNFI or KEHE), **Month** and **Year**, then uploads a **CSV only**. There is no template to download.
  - The file goes up in chunks, unchanged, then `POST distributorsalesreports/import/start`.
  - That route needs the **Distributor Sales Report module with the Import action** (`RequireModule(ModuleSlugs.DistributorSalesReport, null, ModuleActions.Import)`). It works on the active brand.
- `StartDistributorReportFileImportRequest` makes an `ImportJob` of module type `DistributorReportFileUpload` and queues **`IImportJobService.ExecuteDistributorReportFileUploadAsync(job, brand, user, month, year, provider)`** (`Shared.Infrastructure/Services/Import/ImportJobService.cs:238`).
- **The crawler sync** (`DataSyncJobService`) downloads the same two reports and feeds the same save step with the same reader. UNFI's sync is blocked by hCaptcha.
- **How data actually arrives** (local copy of dev, `DataHub.DataSyncRuns`):

| Provider | Page uploads | Crawler syncs and the old KeHE/UNFI page imports | Rows per page upload (median / largest) | Rows left for review (average per upload) |
|---|---|---|---|---|
| KeHE | 318 | 44 | 1,342 / 21,893 | **21 %** |
| UNFI | 209 | 4 | 1,348 / 10,764 | **70 %** |

  `DistributorSalesRecords` holds 1,106,855 KeHE rows (38 brands) and 516,329 UNFI rows (24 brands), January 2023 to September 2026.

### The job, step by step

1. **Read the CSV by header**: trimmed, any case, missing columns allowed (CsvHelper).
   - **KeHE** reads the "KeHE Full POD Vendor" report into `KeHEFullPODVendorReportDTO`. Headers are the report's own run-together names (`RetailerName`, `CurrentYearQTY`…), every value as text.
   - **UNFI** reads the "Sales Details" report into `UNFISalesDetailsDTO`. Headers are named (`Store`, `Chain`, `Product/UPC`…). **Average Cases Shipped, Cases Shipped and Weight are read as numbers by the reader itself, so one bad value in any of them fails the whole file.**
2. **Row checks.**
   - **KeHE:**
     - A row whose Current Year QTY is blank, zero or below zero is **skipped** (`KeHeQuantityRule`, the client's rule).
     - No UPC → rejected.
     - QTY, Prior Year QTY, the costs, the YoY percentages and Product Size must be numbers → rejected otherwise.
   - **UNFI:** no Product/UPC → rejected.
   - **How text numbers are read** (`RemoveSpecialCharacters`, then a parse): `$`, `,`, `%`, `(` and `)` are dropped.
     - **An accounting negative "(12.50)" is saved as +12.50.**
     - **"$.50" is saved as 50.**
     - A Sales Dollars or cost that isn't a number is saved **blank**, not rejected.
3. **Replace the month.** The brand × month × provider rows are **hard-deleted** from four tables: raw, mapped, unmapped and Distributor Sales Records. There's no transaction and no check that it's the same file (`DeleteSyncDataAsync`).
4. **Save step** (`SharedDataHubService.SaveKeHeWithUnmappedHandlingAsync` / `SaveUNFIWithUnmappedHandlingAsync`). For each row:
   - **Retailer:** matched from the file's retailer text through approved DataHub aliases and rules. KeHE's Retailer Area takes part, for example the "Single Store" rule maps to KeHE Independents.
   - **Store:** matched from the store name, address, city, state, zip and **customer number**.
   - **Product:** the UPC matched against the brand's active product specs.
   - **All three found** → a mapped row and a **Distributor Sales Record**.
   - **Otherwise** → an **unmapped row** for the review queue. When it's resolved there, it is promoted to a Distributor Sales Record (`ProcessResolvedKeHeRecordsAsync` / `ProcessResolvedUNFIRecordsAsync`).
   - A raw row is always written.
5. **Downstream:**
   - 15 report endpoints, promotion velocity, TradeSpend plan vs actual, Ask Caboodle, and store tools.
   - **A rebuild endpoint deletes every Distributor Sales Record and rebuilds them from the mapped tables** (`SyncDistributorSalesRecordsRequest`). So the mapped tables are the source of truth: rows must arrive through this pipeline, never written straight into `DistributorSalesRecords`.

## 3. Which columns come from the file, which are worked out

### Every Distributor Sales Record column

| Distributor Sales Record column | From a KeHE file | From a UNFI file | Kind |
|---|---|---|---|
| Source | — | — | **Given once:** the provider the person picks |
| BrandID | — | — | **Given:** the brand whose page it is |
| ReportDate | — | — | **Given once:** the 1st of the month and year picked |
| Channel | Channel | Channel | From the file |
| RetailerName | RetailerName | Chain | **Worked out:** the matched retailer's name (the file's text kept in RawRetailerValue) |
| CustomerName | CustomerName | Store | **Worked out:** the matched store's name (file's text in RawCustomerValue) |
| AddressLine1 | AddressLine1 | Address | From the file |
| AddressLine2 | AddressLine2 | — | From the file (KeHE only) |
| City | CustomerCity | City | From the file |
| State | CustomerStateCode | State | From the file |
| PostalCode | CustomerPostalCode | Zip | From the file |
| DistributionCenter | DC | Distribution Center | From the file |
| UPC | UPC | Product/UPC | **Worked out:** the matched product's stored UPC (file's text in RawUpcValue) |
| BrandName | BrandName | — | From the file (KeHE only) |
| ProductDescription | — | — | **Worked out:** the catalog product's name (the file's description isn't used) |
| CasesShipped | — | Cases Shipped | KeHE: **worked out** (Current Year QTY ÷ the product's case pack); UNFI: from the file |
| SalesDollars | CurrentYearCost | Sales Dollars | From the file |
| Units | CurrentYearQTY | — | From the file (KeHE only) |
| Region | (Retailer Area as fallback) | — | **Worked out:** region lookup by retailer, banner, state and zip; KeHE falls back to Retailer Area |
| Banner | — | — | **Worked out:** from the store list |
| Pack | — | — | **Worked out:** the product's case pack |
| Category | — | — | **Worked out:** the catalog product's category (the file's category isn't used) |
| SubCategory | ProductSubCategory | — | From the file (KeHE only) |
| StoreListEntryId | — | — | **Worked out:** the matched store |
| RawRetailerValue, RawCustomerValue, RawUpcValue | RetailerName, CustomerName, UPC | Chain, Store, Product/UPC | From the file, as typed |
| IsRetailerIgnored, IsCustomerIgnored, IsUpcIgnored, ResolutionNotes | — | — | **Worked out later** in the review queue |

### File columns that aren't in Distributor Sales Records but still matter

- **Matching inputs:**
  - KeHE's **AddressBookNumber** and UNFI's **Source Number** are the store's customer number.
  - KeHE's **RetailerArea** feeds the retailer rules and the region fallback.
  - These change which store or retailer a row lands on.
- **Kept for the review queue and the raw and mapped tables:**
  - KeHE: ProductDescription, ProductSize, UOM, ProductDivision, ProductSubDivision, ProductCategory, ProductClass, PriorYearQTY, PriorYearCost, YoYDollarChangePercent, YoYQtyChangePercent.
  - UNFI: UOM, Product Code.
- **Read and dropped:** UNFI's Average Cases Shipped and Weight. Nothing stores them.
- **In the KeHE export but not read:** Description, EnterpriseSupplierName, Brands, **DateRangeSelected** ("10/1/2026 to 10/31/2026", the report's period). The crawler checks that one; the upload doesn't.

### So: yes, the person maps only the file's columns, with two refinements

1. **They map the distributor report's columns, never the worked-out ones.** Retailer and store as Caboodle names them, UPC as stored, product name, category, banner, region, pack, the store link, and KeHE's cases all come from the existing matching after the import, exactly as today. The wizard never fills them.
2. **"The file's columns" means every column the upload reads, not only those that end up in Distributor Sales Records.** The matching inputs (Address Book Number, Source Number, Retailer Area) decide where a row lands. The review queue keeps the raw columns to promote rows later. The two columns nothing reads (Average Cases Shipped, Weight) aren't offered.

**Month, year and provider aren't columns.** They are given once per file, as the page asks today. A KeHE export carries its own period, which the wizard can read.

## 4. The approach

- **The wizard hands a clean file to the existing upload job; it never writes Distributor Sales Records itself.**
  - The recipe makes a CSV in exactly the format the job's reader expects, stores it, opens an `ImportJob` of type `DistributorReportFileUpload`, and queues `ExecuteDistributorReportFileUploadAsync` with the month, year and provider.
  - That is the same job the page's own upload runs. Matching, the review queue, the rebuild, store tools and every report stay as they are.
  - This needs a new handoff kind, `DistributorReportJob`, beside `BrandImportJob`, because this job also takes the period and provider.
- **Two imports, shown as one.**
  - "Distributor Sales Records (KeHE)" and "Distributor Sales Records (UNFI)": the two reports have different columns and the job reads two formats.
  - The new-import dialog shows one entry, **Distributor Sales Records**, with a Provider choice, as the page's upload does. The wizard suggests the provider from the file's headers.
- **What the wizard adds to today's upload:**
  - **XLSX and messy files:** title rows, renamed headers, several sheets. A portal export maps by name with no Claude. A saved recipe makes next month's upload free.
  - **The period from the file** (KeHE's DateRangeSelected, a date column, or the file name), checked against what the person picks.
  - **Bad numbers become rejected rows with reasons** before anything is deleted. Today one bad UNFI number fails the whole file after the month is already wiped.
  - **KeHE's quantity rule in the preview:** blank, zero or negative Current Year QTY rows are shown as skipped, using the same `KeHeQuantityRule`.
  - **"This replaces 1,342 KeHE rows saved for October 2026":** a count of what the import will delete, confirmed before Import.
  - **A matching estimate, read-only:** how many rows' retailer has an approved name and how many UPCs are in the brand's catalog, as "about 940 rows will wait in Unmapped for review". It uses the same lookups but writes no aliases, suggestions or store matches; those stay with the job.
  - **After the import:** the job's counts (mapped, unmapped, skipped, failed), with links to the Unmapped review screens.
- **Size:** uploads are small (largest 21,893 rows), so the preview stays inside the request. L15 (preview as a background job) isn't needed for this.

## 5. Packages

### P19a — The two imports and the handoff (BE) · size M

- **Targets** `DataUpload.DistributorSalesKeHE` and `DataUpload.DistributorSalesUNFI`:
  - brand scope;
  - permission: the Distributor Sales Report module, Import action;
  - handoff `DistributorReportJob`;
  - off until an admin switches them on.
- **Fields (P19-3, P19-4, P19-5):**
  - **KeHE (27):** Channel, Retailer Area, Retailer Name, Customer Name, Address Book Number, Address Line 1, Address Line 2, Customer City, Customer State Code, Customer Postal Code, DC, UPC, Brand Name, Product Description, Product Size, UOM, Product Division, Product Sub Division, Product Category, Product Sub Category, Product Class, Current Year QTY, Prior Year QTY, Current Year Cost, Prior Year Cost, YoY Dollar Change %, YoY QTY Change %.
  - **UNFI (14):** Store, Chain, Source Number, Address, City, State, Zip, Channel, Distribution Center, UOM, Product/UPC, Product Code, Cases Shipped, Sales Dollars.
  - Each field also knows the report's own header (`CurrentYearQTY`), so a portal export maps by name.
- **File-level values:** Month and Year, required.
- **Types and checks as the job's own:**
  - KeHE whole numbers and decimals.
  - UNFI decimals, Sales Dollars with `$` and commas.
  - Numbers read as P19-15.
  - The KeHE quantity rule as a skip.
  - A missing UPC rejected.
- **The template file the handoff writes:** KeHE with the report's run-together headers, UNFI with its named headers. Numbers are written invariant, with no thousands separators.
- **The replace count:** Distributor Sales Records plus unmapped rows for the brand, month and provider.
- **Confirm:** refuses while a store clean-up is running, as the job does.
- **Tests:**
  - **Round trip:** the wizard's CSV read back by the job's own reader gives the same records as the original portal file, for both providers.
  - The skip and reject rules.
  - **The database test:** the real job on `caboodle_iw` from a wizard import, with counts matching the page's own upload of the same file.
- **Built (`b108f5e5b`, IW-D66):**
  - The fields carry the spaced names and the portal's own (`reportHeader`); the file is written as the job's own DTO and read back by the job's reader, now shared (`DistributorReportFileReader`). Month and Year are given to the job, not written (`passedToImporter`).
  - The replace count is records plus rows **still waiting** in Unmapped (resolved rows are records already). It is counted again at confirm, which needs `replace=true`.
  - Confirm also refuses while a store clean-up runs: the job would fail then.
  - **The database test changed:** the real job, given the portal report and the wizard's file, hands its save step identical rows with the same counts (KeHE and UNFI, no database). The save step adds retailer aliases, store links and suggestions a test couldn't undo on a shared database; the P19d browser run on a test brand covers it. The counting SQL is checked on `caboodle_iw` (read only).
  - The FE contract is in the BE's `docs/ImportWizard-FE.md` (targets, `group` and the new field flags, `preview.distributorSales`, `confirm?replace=true`).

### P19b — The period from the file · size S

- **Where the period comes from:**
  - KeHE's DateRangeSelected;
  - a date or month column;
  - the file or sheet name.
- **When they agree with each other and with the month picked:** go on.
- **When they differ:** say so; the person chooses.
- **A file with several months:** the preview counts rows per month, and the person picks one. The other months' rows are left out with the reason (P19-6).
- **Built (`ee3bddac9`):**
  - **A new optional field, Report Period,** on both imports, mapped to a column. The name match maps KeHE's DateRangeSelected to it.
    - **What it reads:** a date, an Excel date cell, a month and year ("October 2026", "Oct-26", "2026-10"), or a date range within one month ("10/1/2026 to 10/31/2026").
    - **What it rejects:** a range across two months, and anything else.
    - **Not written:** it is checked and never written into the job's file.
  - **A row for another month is skipped:** "The row is for September 2026; this import is for October 2026." It is counted under its month, and checked before KeHE's quantity rule, so a September row with no quantity still counts as September. A blank Report Period is imported as the import's month.
  - **The import's month:** the Month and Year given for the whole file; otherwise the one month the rows all give.
  - **The preview:**
    - **`monthsInFile`:** the import's month with the records it brings, then each other month with the rows left out. A note says the same.
    - **No row for the month:** a problem asks for the month the rows are for.
    - **`nameSays`:** the month the file's name (else the sheet's) names. When it differs, a note says so; it doesn't stop the import.
    - **Rows for several months** with no month given: the problem now also says to map Report Period.
  - **Picking another month:** the person changes Month and Year and previews again; no separate answer is stored.
  - **For the screens:** `passedToImporter` stays the whole-file Month and Year; Report Period comes as `monthPeriod`. The FE contract is updated.
  - **Tests:** 53 new; every new or changed line covered (237 of 237); the whole solution 11,767 green.

### P19c — Matching estimate in the preview · size M

- **Read-only lookups:**
  - approved retailer aliases and the retailer rules;
  - the brand's UPC lookup and active product specs;
  - an approximate store check by customer number and name.
- **Shown as:**
  - "about N rows will save" and "about N will wait in Unmapped";
  - the top unmatched retailers and UPCs, so the person can fix aliases or products first.
- **The job's own matching stays the authority:** the estimate is labelled as one.
- **Built (`da9ffa8d7`):**
  - **What it reads:** the file the wizard hands the job, read with the job's own reader. It runs only when the preview can import.
  - **Read only.** The job's retailer resolver can create a retailer entity (for the Confidential and Single Store rules), so the estimate doesn't use it; it applies the same rules itself and only looks the retailer up. Store matching is the job's own service run as lookups: no store created, nothing staged, no address sent to Google. The tests run the real store matching and check that nothing is written.
  - **The same lookups as the job:** approved retailer and store aliases, the Store List with customer links and cached addresses, the brand's UPC mappings and products.
  - **A row saves** when its retailer is matched, its store is found or is one the job would add, and its UPC is in the catalog (the job's own rule). A full address of a known retailer that isn't geocoded yet counts as a store the job adds.
  - **`preview.distributorSales.matching`** gives:
    - the rows that will save and the rows that will wait;
    - the rows per reason: retailer, store and UPC;
    - the rows whose store the job would add;
    - the five retailer names and the five UPCs most waiting rows have (KeHE also gives each UPC's description).
  - **A note:** "About 940 of 1,342 rows will save … This is an estimate: the import's own matching decides."
  - **Other brands (P19-8):** rows whose UPC isn't in the catalog and whose Brand Name is neither the brand's nor one its catalog rows carry. The preview gives their count and names, and a note. They are imported as today.
  - **Not measured yet:** the estimate loads what the job loads (on `caboodle_iw`: 19k stores, 28k customer links, 23k cached addresses, 34k aliases). Its time on a real file is measured in the P19d browser run.
  - **Tests:** 5 new; every new or changed line covered (261 of 261); the whole solution 11,772 green; the API starts on `caboodle_iw`.

### P19d — The screens (caboodle.web; caboodle.admin settings) · size M

- The Distributor Sales Report page gets **"Use the Import Wizard"** under its Import (as P16k2).
- **New-import dialog:** Distributor Sales Records, then the provider.
- **The Recipe step:** Month and Year.
- **The preview:**
  - the replace line, with a tick to confirm it;
  - the matching estimate;
  - skipped and rejected rows.
- **Results:** the job's counts and links to the Unmapped screens.
- **Admin:** the two imports in Settings.
- **Built (2026-12-07):**
  - **BE `947c6d23e`:** the results give the upload job's own counts. The import job doesn't keep them, so the wizard reads the job's sync run (brand, provider, month, year, file upload, the file's hash, started after the import): `import.distributorSales` = rows saved and rows waiting in Unmapped. The results line says "325 rows sent to the import; 297 saved as Distributor Sales Records and 28 waiting in Unmapped for review." 4 tests; the FE contract (`docs/ImportWizard-FE.md`) is updated.
  - **BE `362178d4f`:** a recipe without Month or Year now says "Month is required: give it for the whole file." The general "map a column, a constant or a file-level value" named controls the screens don't offer for these two (found in the browser run).
  - **caboodle.web `22cd05fd`:**
    - **The way in:** "Use the Import Wizard" under the Distributor Sales Report page's Upload. The new-import dialog shows **Distributor Sales Records** as one import ("KeHE or UNFI report"), then the provider.
    - **The provider from the columns:** the browser reads the file's first rows (nothing is sent) and counts each provider's own column names. With no provider picked, the one the columns name is picked ("Its columns are a KeHE report's.") and the file uploads. When the columns name the other provider, or nothing tells, the file waits and the person chooses.
    - **The recipe:** Month and Year come first, as values for the whole file (a month list and a year box); Preview waits for them. Required fields first, then recommended ones, marked "recommended". Each field's help names the report's own header.
    - **The file's months:** chips for each month the last preview found, and the month the file name gives; one click sets Month and Year.
    - **The preview:** "KeHE · November 2026", the months left out, the matching estimate (will save, will wait, why, the top retailer names and UPCs, a link to Products), and the replace line. When the import replaces saved rows, Import waits for the tick "Replace November 2026 KeHE data", and the confirm says how many rows are replaced.
    - **The results:** Sent, Saved, Unmapped and Refused, and a button to the Distributor Sales Report page.
    - `cae57499`: the card says "Unmapped" ("Waiting in Unmapped" wrapped onto two lines).
  - **caboodle.admin `251a4a1`:** the import drawer gives "The upload's job saved 297 rows and left 28 waiting in Unmapped for review." with a link to **Unmapped data**. Settings needed no change: it lists every import, and the two appear with their brand switches.
  - **Not as planned: the Unmapped links.** The Unmapped review screens are in caboodle.admin only (`/unmapped-data`); brand pages have none. So the admin drawer links there, and the brand's results link to the Distributor Sales Report page instead.
  - **Checks:** web `tsc` and ESLint clean, jest green (import wizard 32, Distributor Sales and data upload 129, back navigation 20), `yarn build:dev` builds; admin `tsc` and ESLint clean; BE 11,776 green, then the Import Wizard tests 1,181 green after `362178d4f`.
  - **Browser run** (Chrome; the owner signed in; local API on `caboodle_iw`, Claude off, $0):
    - **Setup (P19-14):** the wizard on, only the two imports switched on and open to brands, the Import Wizard module on one brand (Rise & Puff). Every paused import stays off.
    - **Who:** a brokerage admin working in the brand (P19-11).
    - **The file:** synthetic, a KeHE portal layout of 345 rows built from the brand's own saved rows: 325 for November 2026 (15 with an unknown retailer, 10 with UPCs outside the catalog) and 20 for October.
    - **First import (November empty):** entry → dialog with KeHE picked from the columns → recipe (19 of 19 columns matched by name; Report Period from DateRangeSelected) in 4 s → Month and Year given → **preview in 2.5 s** with the estimate → imported in 7 s.
    - **The estimate matched the job exactly:** about 297 will save and 28 will wait; the job saved 297 and left 28 in Unmapped. October's 20 rows were left out.
    - **Second import (same month):** "This import replaces the 325 KeHE rows saved for November 2026: 297 Distributor Sales Records and 28 rows waiting in Unmapped." Import stayed off until the tick; preview 2.0 s, imported in 4.5 s.
    - **The database after:** November holds 297 records (every one linked to a store) and 28 waiting rows, not double; two sync runs of 297 and 28; September's 11,914 KeHE rows untouched.
    - **Admin:** Settings shows the two imports on, each open to brands, and nothing else on; the drawer gives the job's counts and the Unmapped data link.
    - **No page errors.** One console error comes from the Distributor Sales Report page itself, outside the wizard (L51).
  - **The setup was undone on 2026-12-07** (the owner asked): `iw-p19d-cleanup.ps1` removed exactly what `iw-p19d-setup.ps1` added (the `import-wizard` module, its assignment on Rise & Puff, the settings row). With no settings row the wizard reads its defaults again: off, no import switched on. A P19e paid check needs the setup again (`iw-p19d-setup.ps1 -Brand <brand>`, this session's scratchpad). Left on `caboodle_iw`: the 3 test imports (one left at Review expires), and so do Rise & Puff's November 2026 KeHE rows (297 records, 28 waiting, the store links and aliases the job added).

### P19e — Claude and the paid check · size S + paid

- **Prompt hints for both report formats:** the run-together KeHE headers, and UNFI's Product/UPC.
- **Real files:** each portal export as downloaded, plus one as brands send it.
- **Paid check:** capped at $0.25.
- **Built, the free part (BE `77ce2fa0b`, 2026-12-07):**
  - **Claude's field list** now carries `reportHeader`, the header the report prints for the field (KeHE's run-together `CurrentYearQTY`, `DateRangeSelected` for Report Period), and `givenForTheWholeFile` on Month and Year.
  - **Both prompts' rules** (clean and messy files) say what the two mean: a column with the report's header holds the field; a field given for the whole file is always a FileValue, never a column, and a column of report dates or months goes to Report Period. Other imports' field lists are unchanged.
  - **UNFI's Product/UPC:** the field's help adds "A brand's own file may call it UPC.", and Product Code says it is UNFI's own code, not the UPC (the help shows on the screens too).
  - **Tests:** 1 new; the Import Wizard tests 1,182 green.
  - **The paid check is not run.** It needs the owner's files (P19-13: one KeHE Full POD Vendor export and one UNFI Sales Details export as downloaded, plus one file as a brand sends it) and the owner's "run the paid check". Cap $0.25.

**Order:** P19a → P19b → P19c → P19d → P19e, one small commit each. P19a alone is a working import from the admin screens.

## 6. Decisions (recommendation first)

- **P19-1 Handoff:** through the existing Distributor Sales Report upload job, never direct writes. **This supersedes IW-D11's "DSR only through CS-1276" and IW-D60** (KeHE and UNFI sales left for now). The CS-1276 analysis document is no longer on disk.
- **P19-2 Two imports shown as one:** "Distributor Sales Records", with the provider chosen and suggested from the headers. *Alternative: one import with a common field list, which would mean fields that only one provider fills.*
- **P19-3 Field names:** KeHE and UNFI's own column names, spaced for reading (Current Year QTY, Retailer Name, Customer Postal Code); the report's raw header (`CurrentYearQTY`) is matched as the same field. *Alternative: the raw headers exactly, as KeHE prints them.*
- **P19-4 Required fields:** without these, rows import but all wait in Unmapped. Sales and cases are recommended, with a warning when they're not mapped.
  - KeHE: **UPC, Current Year QTY, Retailer Name, Customer Name**.
  - UNFI: **Product/UPC, Chain, Store**.
- **P19-5 Not offered:** UNFI's Average Cases Shipped and Weight (nothing stores them). KeHE's Description, EnterpriseSupplierName and Brands are left unmapped; DateRangeSelected is read as the period (P19b).
- **P19-6 Period:** one month per import. Several months in a file → the person picks one month; splitting a file into one import per month comes later.
- **P19-7 Replace:** the preview says how many saved rows the import replaces. When there are any, Import needs the tick "Replace October 2026 KeHE data".
- **P19-8 Other brands in a KeHE file** (a supplier export with `<ALL>` brands): today their rows go to this brand's Unmapped (their UPCs aren't in its catalog). Keep that, and add a preview note: "212 rows name other brands (BEN & JERRY'S)". *Alternative: leave them out, which needs KeHE brand names matched to Caboodle's.*
- **P19-9 Matching estimate:** yes, read-only (P19c).
- **P19-10 Preview:** stays inside the request (largest upload 21,893 rows). L15 stays open.
- **P19-11 Who:**
  - brand pages only, with the Distributor Sales Report module and the Import action;
  - brokerage people working in a brand, as today;
  - platform admins see these imports but can't confirm them (as P16-15).
- **P19-12 The page's own upload stays** until the wizard is proven (as P16-14).
- **P19-13 Real files from the owner:** one KeHE Full POD Vendor export and one UNFI Sales Details export as downloaded, plus one file as a brand actually sends it. The paid check runs on these, capped at $0.25.
- **P19-14 Local setup:** only the two new imports are switched on in `caboodle_iw`. Every paused import stays off (IW-D65).
- **P19-15 Numbers follow the file's meaning.**
  - An accounting negative "(12.50)" is read as −12.50, and "$.50" as 0.50.
  - A value that isn't a number is a rejected row with its reason.
  - The wizard writes plain numbers, so the job reads them as written.
  - The page's own upload keeps its readings (a new follow-up, L50).
  - *Alternative: copy the page's readings exactly, so both ways in give the same figures.*

## 7. Risks

- **A wrong month wipes a good one.** Re-upload hard-deletes brand × month × provider; this is the job's behaviour, unchanged. The period checks (P19b) and the replace confirmation (P19-7) are the guard.
- **The wizard's CSV must read back exactly** through the job's reader: headers, number format, quoting. The P19a round-trip test uses the job's own reader configuration.
- **Matching side effects stay in the job.** Aliases flushed, suggestions written, store matches recorded. The preview's estimate must never call the save step.
- **The estimate can differ from the result:** store matching uses more than the preview checks. It is labelled as an estimate.
- **Paused imports share the engine.** P19 changes to shared code run the full suite, so the paused imports keep working when they come back.

## 8. Not in P19

- Other distributors' sales reports: the job takes only KeHE and UNFI. That's CS-1276's generic DSR, later.
- Changing the matching, the review queue or the rebuild.
- The separate KeHE and UNFI pages' own imports (no longer used).
- One file split into several monthly imports (P19-6).
- SPINS (paused with the brand imports, IW-D65).
