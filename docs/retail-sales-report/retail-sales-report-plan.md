# Retail Sales Report — plan

**Plan written 2026-12-09 · approved 2026-12-09 (RS-D8: all recommendations, RS-1 to RS-13).** Built on branch `feature/CS-1276-generic-distributor-sources` in BE, caboodle.web and caboodle.admin, in the `*-distributor-sources` worktrees (owner: same branch, no new one).
Read from BE @ `676141e12`, caboodle.web @ `8d867703`, caboodle.admin @ `f8ce956`, the WFM sample file, the Sprouts PDF and Constance's email thread "Request for Additional Retailer Data – Ticket 1276".

**Sample UI:** https://claude.ai/artifact/5Zbbekjp8Ma2hZAQci9xeK (design canvas, 4 boards: the report by date with the WFM file's figures; the running-total view with the Sprouts PDF's figures; the Import Wizard preview for the WFM file; admin Data Sources with a retailer portal).

## 1. What was asked (owner, 2026-12-09)

- **A new report, Retail Sales Report**, for the files brands download from retailer portals (Whole Foods, Sprouts, Kroger…). They hold what shoppers bought at the register. It sits beside the Distributor Sales Report on the brand's pages. Work in BE, caboodle.web and caboodle.admin.
- **Placement:** the code lives in the DataUpload module, as Distributor Sales Records do.
- **No mapping.** No retailer, store or product matching and no Unmapped review: the uploaded rows go straight into the report.
- **No duplicates.** Uploading a period that is already saved deletes the saved rows and saves the new ones.
- **Same process as DSR:**
  - admins add providers in caboodle.admin, with their settings;
  - the Caboodle team saves a recipe per provider;
  - brands upload with the Import Wizard.
- **UI:** designed here. It follows the app's patterns: dynamic filters, pins, export, as many sensible fields as possible.
- **Fields:** from Constance's template list and her answers.

### The owner's answers (2026-12-09)

| # | Decision |
|---|---|
| RS-D1 | **One upload replaces exactly the periods in its file**, for that brand and provider, whatever the file's level (store, region or whole retailer). A monthly file replaces its month. (Q1 A) |
| RS-D2 | **Each row keeps its period's length and end date**, as SPINS does. Single periods add up over a date range. A running total ("52 weeks ending 17 May 2026") is shown only for its own period and never added to another. (Q2) |
| RS-D3 | **Name: Retail Sales Report**, module slug `retail-sales-report`. A tile after Distributor Sales Report, an import after Distributor Sales Records, and a module admins switch on per brand, with View, Import and Export. (Q3) |
| RS-D4 | **Provider settings:** name; kind = retailer portal; a linked CRM retailer; units or cases; currency (never converted, totals never mix currencies); active. A file's own Retailer or Banner column is kept as written. (Q4) |
| RS-D5 | **Every row is kept as the file has it.** No check against the brand's product list, so Constance's 13 A is not followed. (Q5 B) |
| RS-D6 | **First version:** sales, last year, stores selling, distribution (TDP, ACV) and promo dollars. Inventory later. (Q6) |
| RS-D7 | **Same branch as CS-1276** in all three repos. |
| RS-D8 | **The plan is approved with all recommendations** (RS-1 to RS-13, §10), and R1 is started. (2026-12-09: "all recommendations, start R1") |

## 2. What we start from

### The samples

- **Whole Foods portal** (`WFM Portal Weekly item Summary Detail 7.26.2026_9.27.2026.xlsb`): one sheet, 1,271 rows, 29 columns.
  - **One row per region × product × single week:** 11 regions, 23 UPCs, 10 weeks ending 26 Jul to 27 Sep 2026 (`Week Ending 2026-07-26 00:00:00`). There are no stores. Constance says users can export store level too.
  - **Figures:** Net Sales, Gross Sales, Return Sales, Unit Sales, Gross Units, Return Units, last year's Net Sales, Unit Sales and stores selling, Sale Scan Code Store Count (stores selling), Store Count All Store, three % columns and Avg Net Retail Price.
  - **Product:** Brand, Family, Category, Subcategory, Class, Scan Code (13 digits, check digit left off), ASIN, Item Description, Item Size, Item UOM.
  - **Totals (checked):** Net $1,935,927.09 (last year $1,811,266.68); units 270,389 (last year 293,994); Gross $2,002,098.34; returns −$1,739.82.
  - **277 rows have last-year sales and nothing this year** (13 items no longer selling). Dropping "empty" rows would cut last year's total.
  - **4 rows are another brand:** BUBBIES pickles ($189.81) in a file for BUBBIES MOCHI. They are kept (RS-D5); the Brand filter separates them.
  - **"Store Count All Store" is the national count** (539–543) on every regional row.
  - **Some numbers are stored as text** (the % and price columns). The wizard reads both.
- **Sprouts** (PDF, from SPINS, 52 weeks ending 17 May 2026): one running total per item, with ARP, TDP, promo % and $/S/W. A PDF isn't accepted, but it shows the measures a SPINS-based portal gives, and Sprouts' own 52/24/12/4-week comparison.
- **No other retail files.** The Earth Fare file never reached this machine.

### Code we build on (CS-1276 branch)

- **Data Sources** (`DataUpload.DataSources`; admin page Data Mapping → Data Sources):
  - `DataSourceKind.RetailerPortal` exists, but nothing uses it;
  - the upsert refuses any kind but Distributor;
  - the admin form always sends Distributor.
- **The Import Wizard per source:**
  - the session names its source (`ImportWizardSession.DataSourceID`);
  - the Caboodle team saves platform recipes per source, which brands use as they are;
  - P20 lets platform admins import for a brand.
- **SPINS periods:** the wizard's `WeekPeriod` reads "N Weeks End date" (`RecipeWeekPeriods`).
- **The Distributor Sales Report page's patterns:**
  - saved filters and pins (`SavedFilterGate`, `useFilterPins`);
  - dynamic filter options (`filter-data` with a property name, each facet worked out under the other filters);
  - an export job per card (`export/start`, `AppExporter`);
  - stat cards and ECharts.
- **Names already taken:**
  - module slug `retail-reports` (Retail Item Status & Tracking);
  - the DSR's own `GetRetailSalesReportRequest` and route `distributorsalesreports/retail-sales-report` (its monthly chart).

  The new code's names don't repeat these (§8).

## 3. The approach

```
caboodle.admin                                 caboodle.web (brand)
─────────────────────────────────────          ──────────────────────────────────────────────
Data Sources → Add                             Retail Sales Report → Upload
  "Whole Foods Market portal",                   → Import Wizard: Retail Sales Records,
  retailer portal, Whole Foods Market,             provider: Whole Foods Market portal
  units, USD                                     → the provider's saved recipe maps the file
Import Wizard (platform)                         → preview: periods, rows, what it replaces
  map the portal's file once,                    → Import → job: delete the saved rows of
  save it as the provider's recipe                 those periods, save the new ones
                                                   (one transaction)
                                                 → the report
```

- **The wizard is the only way in.** There is no fixed file format, so the page has no upload of its own: its Upload opens the wizard.
- **One import, Retail Sales Records**, with the provider chosen inside it, as for Distributor Sales Records.
- **A job of its own, in the DataUpload module,** run on an import job as the DSR's is.
  - It reads the wizard's clean file.
  - It deletes the brand × provider × periods in the file, then saves the new rows, **in one transaction**. A failure leaves the saved data as it was; the DSR job has no transaction.
- **Nothing is matched.** The provider gives the retailer (RS-D4). Stores, products and categories are kept as the file names them (RS-D5).

## 4. The data

### 4.1 Provider (Data Source) settings

| Setting | Distributor (today) | Retailer portal (new) |
|---|---|---|
| Name | yes | yes, e.g. "Whole Foods Market portal" |
| Kind | Distributor | **Retailer portal**; fixed once the source has data |
| CRM link | Distributor, optional | **Retailer**, optional (RS-13): rows take it when the file names no retailer |
| Quantity in the files | Units or Cases | Units or Cases (portals report units) |
| Currency | — | **USD or CAD**, USD by default |
| Active | yes | yes |

New columns on `DataSources`: `RetailerID` (CRM retailer, null) and `Currency` (3 letters, `USD` by default; existing rows get USD).

### 4.2 Retail Sales Records

Table `DataUpload.RetailSalesRecords`, one row per file row kept. Field names come from Constance's template (RS-12).

| Group | Wizard field | Saved as | Notes |
|---|---|---|---|
| Given | — | BrandID, DataSourceID, UploadID, RetailerID, Currency, QuantityUnit | from the page's brand and the provider |
| Period | **Period**, or **Period End** with **Period Length** | PeriodType, PeriodWeeks, PeriodStart, PeriodEnd | §4.3 |
| Where | Retailer, Banner | RetailerName, Banner | a blank Retailer takes the provider's retailer |
| | Channel | Channel | Natural, Conventional, Club, eComm… |
| | Region / Market / Territory | Region | |
| | DC / Warehouse | DistributionCenter | |
| | Store Number, Store Name, Store Address, Store City, Store State, Store Zip | StoreNumber, StoreName, Address, City, State, Zip | kept as written; not linked to the Store List |
| | — | Level | worked out: **Store** (a store number or name), **Region** (a region), **Retailer** (neither) |
| Product | **UPC** | Upc (the key, §4.4), RawUpc | |
| | **Product Description** | ProductDescription | |
| | Brand, Manufacturer / Supplier | BrandName, Manufacturer | as the file says |
| | Department, Category, Subcategory, Class | Department, Category, SubCategory, ProductClass | WFM: Family, Category, Subcategory, Class. Sprouts: Department, Major, Minor |
| | Item Size, UOM, Pack Size | ItemSize, Uom, PackSize | |
| | Retailer Item Number | RetailerItemNumber | the retailer's SKU, e.g. WFM's ASIN |
| Sales | **$ Sales** | Dollars | after discounts where the file has both (WFM's Net Sales) |
| | Gross $ Sales, Return $ Sales | GrossDollars, ReturnDollars | Constance 9 C: both kept, net is the main figure |
| | **Unit Sales** | Quantity | in the provider's unit, kept on the row as QuantityUnit (as built, R1) |
| | Gross Units, Return Units | GrossQuantity, ReturnQuantity | |
| Last year | Prior Year $ Sales, Prior Year Unit Sales, Prior Year Stores Selling | PriorYearDollars, PriorYearQuantity, PriorYearStoresSelling | §4.6 |
| | Prior Period $ Sales, Prior Period Unit Sales | PriorPeriodDollars, PriorPeriodQuantity | shown in Sales Details |
| Distribution | Stores Selling, Stores Total, TDP, % ACV | StoresSelling, StoresTotal, Tdp, Acv | §4.5 |
| Promo | Promo $ Sales, Base $ Sales, Incremental $ Sales | PromoDollars, BaseDollars, IncrementalDollars | |

Required fields are in bold. Period counts as given when Period, or Period End with Period Length, is mapped.

- **Worked out, never uploaded** (as we told Constance): % and $ change, average retail price, $ and units per store per week, % on promo, % stores selling. The file's own % columns and price aren't offered, because they don't add up when weeks or regions are combined.
- **Later (RS-D6):** inventory (on hand, on order, weeks of supply, fill rate), average TPR depth, feature and display flags, wholesale and unit cost.

**Table `DataUpload.RetailSalesUploads`:** one row per import. It holds the brand, provider, import job, wizard session, file name, rows saved, the periods, who and when. Each record points to its upload. Saved data (§6) and Brand Data Cleanup use it.

**Indexes:** (BrandID, DataSourceID, PeriodType, PeriodEnd), (BrandID, PeriodEnd), (BrandID, Upc), plus DataSourceID (the "has data" check) and UploadID.

### 4.3 Periods (RS-D2, RS-1)

| Period type | Example | Adds up over dates? |
|---|---|---|
| Week | "Week Ending 2026-07-26", "1 Week End 7/26/26" | yes |
| Month | "July 2026", "2026-07" | yes |
| Date range | "04/02/2026 – 07/16/2026" (a distributor-style period) | yes |
| N weeks (2 to 104) | "52 Weeks ending 5/17/2026", "4 Weeks End 10/5/26" | **no: a running total, shown on its own** |

- **The Period field** reads all four, from a column or as one value for the whole file.
- **Or Period End** (a date column) **with Period Length** for the whole file: 1, 4, 12, 13, 24, 26 or 52 weeks, or one month.
- **A week period ends on the date given** and starts 7 × weeks − 1 days earlier.
- **A row whose period can't be read** is rejected with the reason.

### 4.4 Products (RS-4)

- **The UPC key:** digits only, leading zeros dropped (the DSR's `UpcNormalizer`), so "0078732520013" and "78732520013" are one product.
- **A missing check digit is added, decided per file.** When most of a file's codes fail the check-digit test, the file leaves check digits off: every code gets its check digit, and the preview says so. WFM's codes are like that.
  - Deciding per file, not per code, matters: a code can pass the test by chance one time in ten. In the WFM file 19 of 23 codes fail and 4 pass by chance ("0078732520073"). Sprouts' SPINS codes ("01-99284-19122") also leave it off.
  - The raw code stays in RawUpc.
  - So one product is one line across providers, and can later sit beside the DSR's catalog UPCs.
- **Name and category come from the file.** Where uploads describe one UPC differently, the newest upload's text is shown.
- **No link to the brand's product list** (RS-D5).

### 4.5 How figures add up (RS-5)

| Figure | Worked out as | Across weeks | Across products, regions, stores |
|---|---|---|---|
| $ sales, units, gross, returns, promo $, last year $ and units | as uploaded | add | add |
| Average retail price (ARP) | $ ÷ units | — | — |
| TDP (distribution points) | stores selling, summed over products and places | **average per week** | add |
| $ / store / week, units / store / week | $ ÷ (stores selling × weeks), summed over rows first | — | — |
| % $ on promo | promo $ ÷ $ | — | — |
| Stores selling (one product) | as uploaded | average per week | add over places |
| % stores selling | stores selling ÷ stores total | only on whole-retailer rows | — |
| % ACV, prior period | as uploaded | **shown in Sales Details only, never added** | |

- **% stores selling isn't shown for region rows.** The file's store total is national there (WFM: 539 on a Florida row).
- **Months and date ranges count as days ÷ 7 weeks** in the per-week figures.
- **Running totals use their own figures**: stores selling and TDP as uploaded, for the whole period.
- **Units and cases are never added together.** Each row keeps its unit (QuantityUnit); a Units or Cases figure is shown only when rows in view have it.
- **One currency at a time** (RS-7).
- **Checked on the WFM file:** TDP 4,362 a week (last year 4,034); $ / store / week $44.38 = $1,935,927 ÷ 43,620 store-weeks.

### 4.6 Last year (Constance 16 A, RS-6)

- **Caboodle's own rows come first.** For each provider and period, the brand's rows for the same period a year earlier are used when it has them:
  - weeks: the end date 52 weeks earlier, same length;
  - months: the same month;
  - date ranges: the same dates a year earlier.
- **Otherwise the file's own last-year figures** on the rows are used.
- **Compared at each card's grouping** (product, region, store…).
  - A group with no last-year figure shows "—".
  - Sales now and none last year shows **New**.
  - Sales last year and none now shows **Not selling**.
- **The page says where last year comes from:** "from the files", "from Caboodle's data", or both.

### 4.7 What one upload replaces (RS-D1, RS-2)

- **The preview lists the file's periods** and counts the saved rows they replace: "This replaces 1,271 rows saved for 10 weeks, 26 Jul – 27 Sep 2026, Whole Foods Market portal". When there are any, Import waits for the tick, as the DSR's does.
- **Replace** = delete the brand × provider rows of exactly those periods (type, start and end), whatever their level, then save the file's rows.
- **An overlap of another shape is refused (RS-2).**
  - Example: a weekly file whose weeks fall inside a month already saved for the same provider, or the other way round.
  - The preview names the saved periods. The person deletes them in Saved data first, or uploads the same shape.
  - Running totals never clash, since each stands alone.

## 5. The import (Import Wizard)

- **Entry:** "Retail Sales Records — a retailer portal's file" in the new-import dialog, after Distributor Sales Records. The person then picks the provider (the active retailer portals). The report's Upload opens it.
- **Target** `DataUpload.RetailSales`:
  - brand scope;
  - permission: module `retail-sales-report`, Import;
  - off until an admin switches it on, and open to brands per the settings, as DSR.
- **Required:** Period (or Period End with Period Length), UPC, Product Description, $ Sales and Unit Sales. **Recommended:** Brand, and Region or the store fields.
- **Known portal headers map by name, with no Claude.**
  - Each field knows the headers WFM's and SPINS' exports print: Net Sales, Unit Sales, Scan Code, Item Description, Week Desc, Sale Scan Code Store Count, Net Sales LY and so on.
  - Today a field knows one report header (`ReportHeader`); R2a makes it a list.
- **Rows:**
  - kept as the file has them (RS-D5), repeated lines included;
  - **left out only when every figure, last year's included, is blank or 0 (RS-3).** The WFM file keeps all 1,271 rows;
  - rejected with the reason when there's no UPC, the period can't be read, or a figure isn't a number;
  - numbers read as the DSR's are (P19-15): "$1,234.50", "(12.50)" as a negative, percent cells.
- **The preview adds:**
  - **Periods:** "10 weeks · week ending 26 Jul – 27 Sep 2026 · by region", or "52 weeks ending 17 May 2026 (running total)".
  - **The replace line and its tick**, or the overlap refusal (§4.7).
  - **The file's totals:** $ sales and units, to compare with the portal's own.
  - **Brands in the file:** "4 rows name BUBBIES, not BUBBIES MOCHI. They are imported; the report's Brand filter leaves them out."
  - **Check digits:** "The file's UPCs leave the check digit off; Caboodle adds it."
- **Import** runs the job. **Results:** rows saved, the periods, and a link to the Retail Sales Report.
- **The Caboodle team** maps a provider's file at platform level and saves it as the provider's recipe, as for other distributors. **Platform admins** can import for a brand (P20).

## 6. The report page (caboodle.web)

The sample UI shows it with the WFM file's real figures. Route `[brandID]/(data upload)/retail-sales-report`; components in `components/data-upload/retail-sales-report/`.

1. **Header band:** "Retail Sales Report", with Back to Reports. Toolbar: Upload (Import action), Saved data, Refresh, Filter.
2. **Period bar:**
   - **By date:** single periods summed over a date range. It opens on the rolling 12 months, as the DSR page does.
   - **Running total:** a choice among the saved running totals, e.g. "52 weeks ending 17 May 2026 · Sprouts".
   - The page opens on By date when single periods exist; otherwise on the latest running total (RS-11).
3. **What's in view:** one line per provider, e.g. "Whole Foods Market portal · weekly · by region · 26 Jul – 27 Sep 2026 · last year from the file". It tells the user what the numbers are built from.
4. **Summary cards:** Net Sales (with Gross and Returns under it), Units, Avg Retail Price, TDP, $ / Store / Week and % $ on Promo. Each shows the change against last year, as a % and as a difference. A card without data is hidden.
5. **Trend:**
   - By date: by period (week or month), this year against last year, switchable between Net $, Units, ARP, TDP and $/S/W.
   - Running total: **Period comparison** instead, showing the 4-, 12-, 24/26- and 52-week totals ending on the same date side by side, as Sprouts does.
6. **Cards**, each sorted, paged and exportable:
   - **Sales by Product:** UPC, description, brand, category, Net $, vs LY, units, vs LY, ARP, TDP, $/S/W, % promo, and a New or Not selling tag.
   - **Sales by Retailer / Banner.**
   - **Sales by Region.**
   - **Sales by Store:** store-level rows only; otherwise a note says why it's empty.
   - **Sales by State:** store-level rows only.
   - **Sales by Category:** Department › Category › Subcategory.
   - **Sales Details:** every saved column.
7. **Saved data** drawer: per provider, the saved periods (level, rows, $ sales, file, who, when). Delete needs the Import action, and its confirm names the rows.
8. **Filter drawer:**
   - Filters: Provider, Retailer, Banner, Channel, Region, State, City, Store, Department, Category, Subcategory, Brand and Product, plus Currency when the brand has more than one.
   - Options are dynamic, each worked out under the other filters, with a pin on each, as on the DSR page.
   - Pins also keep the period mode and the dates.
9. **Export:** each card's Export runs an export job of its table with the page's filters, as the DSR cards do.
10. **Empty page:** "No retail sales yet", with Upload.
- **Who sees it:** brand users with the module, and brokers working in the brand (Constance 17). Upload and delete need Import; Export needs Export.

## 7. Admin (caboodle.admin)

- **Data Sources:**
  - Kind is chosen on Add: Distributor or Retailer portal.
  - A retailer portal also gets Retailer (CRM, searchable), Quantity, Currency and Active.
  - The list shows each source's kind and filters by it.
  - Menu hint: "Distributors and retailer portals brands load sales from".
- **Import Wizard Settings:** Retail Sales Records with its switch and "open to brands", off by default.
- **Import Wizard:** the provider choice and platform recipe for Retail Sales Records, and the For step (P20) for a brand.
- **Module catalog:** Retail Sales Report under Data Upload Reporting, after Distributor Sales Report. Admins assign it per brand like any module.

## 8. API (BE)

`RetailSalesReportsController` (`api/v1/retailsalesreports`). Every route needs `RequireModule("retail-sales-report", View)` unless the table says otherwise.

| Route | What |
|---|---|
| POST `periods` | what the brand has: providers, levels, the span of single periods, the running totals, currencies |
| POST `filter-data` | the options for one filter property, under the other filters |
| POST `summary` | the summary cards, with last year |
| POST `trend` | by period, with last year |
| POST `period-comparison` | the running totals ending on one date |
| POST `by-product`, `by-retailer`, `by-region`, `by-store`, `by-state`, `by-category`, `details` | the cards, paged and sorted |
| POST `saved-periods` | Saved data |
| DELETE `saved-periods` | deletes the chosen periods (Import) |

- **Export:** `export/start` with a new module type `RetailSalesCardExport` (Export).
- **Payload:** the mode (by date or running total), the dates or the running total, and the filters.
- **Request names** avoid the DSR's `GetRetailSalesReportRequest`: `GetRetailSalesSummaryRequest`, `GetRetailSalesByProductRequest`, and so on. Code goes in `Modules.DataUpload.Domain/RetailSales/` and `Modules.DataUpload.Application/Requests/RetailSales/`; the wizard target goes beside the DSR targets in DataHub.

## 9. Packages

Order: R1 → R2a → R2b → R3a → R3b → R4 → R5a → R5b → R5c → R6 → R6 follow-up, one small commit each, with the docs updated after each.

### R1 — BE: data and providers · M

- **DataSource:** RetailerID and Currency; retailer portals allowed; the kind fixed once the source has data.
- **New entities:** RetailSalesRecord and RetailSalesUpload, with a migration applied on `caboodle_iw` only.
- **Registration:** the module slug and catalog node, and module types `RetailSalesFileUpload` and `RetailSalesCardExport`.
- **Existing tools:** `DataSourceUsage` counts retail rows, and Brand Data Cleanup deletes them.
- **Helpers:** the period type and the UPC key.
- Tests.

**As built (2026-12-09, committed BE `e4287cc57`, not pushed):**

- **Data Sources:**
  - `DataSource` has `RetailerID` (CRM retailer, FK set null) and `Currency` (USD or CAD; existing rows USD).
  - The upsert takes Kind, RetailerID and Currency:
    - a distributor has no retailer and stays USD;
    - a portal has no CRM distributor; its currency defaults to USD.
  - A source with data keeps its kind ("… has sales data, so its kind can't change. Add another data source instead.").
  - The admin list gains RetailerName, Currency and HasData.
  - The active list (`GET datasources`: the DSR filter and the wizard's distributor choice) lists distributors only; portals come with `Kind = RetailerPortal`.
- **Tables** `DataUpload.RetailSalesRecords` and `DataUpload.RetailSalesUploads`:
  - migration `20261209102506_AddRetailSales`, applied on `caboodle_iw` only;
  - its Down was checked by stepping back one migration and forward again.
- **The upload's links:**
  - deleting an upload deletes its rows (cascade);
  - an upload keeps its provider (restrict).
- **Two choices that differ from the wording above:**
  - **One set of quantity columns** (Quantity, GrossQuantity, ReturnQuantity, PriorYearQuantity, PriorPeriodQuantity). The provider's unit is kept on each row as `QuantityUnit`, so units and cases are still never added together, and last year's cases compare with this year's.
  - **An upload's PeriodType is empty** when its file mixes period types.
- **Helpers** in `Modules.DataUpload.Domain/RetailSales/`:
  - `RetailPeriod`: week, running total, month and range; `SameAs` = what an upload replaces; `ClashesWith` = RS-2.
  - `RetailUpc`: the key, the GS1 check digit and the per-file vote. Only codes of 8–14 digits vote or get a check digit.
- **Registration:**
  - module slug `retail-sales-report`, catalog node "Retail Sales Report" after Distributor Sales Report;
  - module types `RetailSalesFileUpload` = 195 and `RetailSalesCardExport` = 200;
  - Brand Data Cleanup module `RetailSales` = 80: the rows, then the uploads. Its admin label comes in R4.
  - The catalog reaches a database through admin Module Configuration's seed, as for other modules (R6 setup).
- **Tests:**
  - new: `RetailerPortalSourceTests`, `RetailPeriodTests`, `RetailUpcTests` (on the WFM sample's real codes), `BrandDataCleanupRetailSalesTests`, a catalog test;
  - `RetailSalesDatabaseTests` on `caboodle_iw`, in a rolled-back transaction (`iw-dbtests.ps1 -Project DataHub.Application.Test -Filter RetailSalesDatabaseTests`): passed.
  - Full suite green: 12,880 passed, 21 skipped.
- **Ask Caboodle's guide checks re-recorded:** three entries (module, reports-and-dashboards, ask-caboodle) cite the catalog file. Their text still holds: Ask reads only tables its module map names, and the retail tables aren't in it (Ask over retail sales is not in this plan, §12).

### R2a — BE: the import's fields and preview · M

- **The target and its fields:** header lists per field, Period reading (extending `WeekPeriod`), the check-digit vote and the row rules.
- **The preview:** periods, replace count, overlap refusal, totals and brands.
- **Tests on the WFM file:** 1,271 rows and the totals in §2.

**As built (2026-12-09, committed BE `59b2f0c87`, not pushed):**

- **The target** `DataUpload.RetailSales`, "Retail Sales Records":
  - brand scope, the DSR's wizard permission, brand permission `retail-sales-report` Import, off until switched on, as DSR;
  - new handoff kind `RetailSalesJob = 40`, a brand-pages-only kind;
  - fields named as Constance's template (RS-12), 44 of them; the file is read as `RetailSalesFileDTO` (one string per field) for the job's own file.
- **The provider is chosen while importing:**
  - the targets list shows "Retail Sales Records (<portal>)" once per active retailer portal;
  - an upload must name an active portal ("That retailer portal isn't on the list you can import from …").
- **Fields know a list of headers** (`ReportHeaders`, beside the one `ReportHeader` P19a added): WFM's and SPINS' headers, e.g. Net Sales, Unit Sales, Scan Code, Week Desc, Sale Scan Code Store Count, Net Sales LY.
  - The name matcher, Claude's recipe prompt and the messy-file prompt all read them.
  - **One change to the shared matcher:** a header with a % sign is compared only with names that have one, so "% Stores Selling" never takes Stores Selling's place.
- **Period:**
  - read into one written form the job reads: "1 week ending 2026-07-26", "52 weeks ending 2026-05-17", "2026-07", "2026-04-02 to 2026-07-16" (`RetailPeriod.Text` / `Parse`);
  - the wizard reads the portals' forms: "Week Ending 2026-07-26 00:00:00" (WFM), "W/E 7/26/26", "1 Week End 07/26/26", "52 Weeks End 05/17/26", "Latest 4 Wks - W/E 10-05-26", "July 2026", "Jul-26", and ranges ("… to …", "… - …", "… through …");
  - a 7-day range is a week; a whole calendar month is a month;
  - a single date is refused: "Map the column as Period End instead, and give the file's Period Length."
  - **Period End + Period Length** (1, 4, 12, 13, 24, 26 or 52 weeks, or 1 month) are combined into Period by a row rule.
- **Row rules**, a new hook on the target (`RowRule`), run once every value has read:
  - left out when every figure, last year's included, is blank or 0 (RS-3);
  - rejected with the reason when the period is missing.
  - A figure that isn't a number, or a period that can't be read, rejects the row before the rule runs.
- **The preview** (`RetailSales` on the preview):
  - **Periods and the summary:** "10 weeks · week ending 26 Jul – 27 Sep 2026 · by region", "52 weeks ending 17 May 2026 (running total)".
  - **The replace line and its label:** "This replaces 1,204 rows saved for …, Whole Foods Market portal." The tick itself comes with confirm in R2b.
  - **RS-2:** an overlap of another shape stops the import, naming the saved periods and their rows.
  - **RS-13:**
    - a provider with no retailer and no Retailer mapped stops the recipe (Field Retailer);
    - rows with a blank Retailer stop the import.
  - **Totals:** $ sales, units, gross, returns, last year's $ and units.
  - **Brands:** "The file names 2 brands: BUBBIES MOCHI (1,267 rows) and BUBBIES (4 rows, $189.81). All rows are imported; the report's Brand filter separates them."
  - **Notes:** the check-digit note, and "The rows name no region or store, so each is saved for the whole retailer."
- **Confirm is refused for this target until R2b** adds the job (`CanSave` false).
- **Measured (risk §11):** a synthetic store-level file (540 stores × 23 UPCs × 13 weeks, 161,460 rows, 11 MB) previewed in 4.4 s. The preview stays in the request.
- **Tests:**
  - **New:**
    - `RetailSalesRecipeTests`: fields, periods, row rules, name matching;
    - `RetailSalesPreviewTests`: periods, totals, brands, replace, RS-2, RS-13, portal choice;
    - more `RetailPeriodTests`;
    - an upload test (a portal must be named);
    - `SavedPeriodsAsync` added to `RetailSalesDatabaseTests` (passed on `caboodle_iw`).
  - **On the WFM file** (opt-in, `RETAIL_SALES_SAMPLES` = the Sample Files folder), all as §2 has them:
    - 23 of 29 columns map by name, with no Claude;
    - 1,271 rows kept, 0 left out, 0 rejected;
    - $1,935,927.09, 270,389 units; last year $1,811,266.68, 293,994 units;
    - gross $2,002,098.34, returns −$1,739.82;
    - 10 weeks, rows per week 142 … 117.
  - **Full suite:** 12,925 passed, 21 skipped (R1: 12,880).

### R2b — BE: the job · M

- **The handoff** `RetailSalesJob`, and the job in DataUpload:
  - delete and insert in one transaction, with batched inserts;
  - the upload row and the results.
- **Wizard paths:** the platform recipe per provider, and P20's path.
- **A database test on `caboodle_iw`:** the real job, the WFM file, a test brand; importing twice gives no double rows; then cleanup. Unlike the DSR job, this one writes only its own tables, so a real test is safe.

**As built (2026-12-09, committed BE `3af7c28b1`, not pushed):**

- **Confirm** (on a brand's pages; at platform level the import is only mapped, as before):
  - the retailer portal must still be on the list, or the import is refused ("That retailer portal isn't on the list …");
  - the saved periods are read again:
    - a saved period of another shape that overlaps the file's refuses the import (RS-2), tick or not;
    - rows saved for exactly the file's periods need the tick: "This replaces 1,204 rows saved for week ending 26 Jul 2026, Whole Foods Market portal. Tick "Replace the 1,204 saved rows" to import." (`ReplaceSaved`, as for DSR).
  - An import job (module type `RetailSalesFileUpload`) holding the wizard's file is queued for the new `IRetailSalesImportJob`, with the brand, the portal, the session and the person's file name.
- **The job** (`RetailSalesImportJob`, DataUpload):
  - reads the wizard's file;
  - builds the rows (`RetailSalesRows`):
    - the period read back from the wizard's text;
    - the level (store, region, whole retailer), by the same rule the preview uses;
    - the UPC key with the file's check-digit vote, the raw code kept;
    - the provider's retailer, currency and unit; a blank Retailer takes the CRM retailer's name.
  - A row the job can't read fails the job and nothing is saved ("The file to import isn't the one the preview checked …"). It can only happen if the file changed after the preview.
  - A job that already ended isn't run again.
- **Saving** (`RetailSalesStore`, on the main database), in one transaction:
  - imports of one brand's provider take turns (a lock per brand and provider);
  - the saved periods are read again, and an overlap of another shape fails the job: "Nothing was saved: … Delete them in the report's Saved data first, or upload the file in the same shape.";
  - the rows of exactly the file's periods are deleted, whatever their level;
  - then the upload is inserted, then its rows in batches of 5,000.
  - The upload records the rows saved and the rows replaced.
  - **One choice to know:** an earlier upload whose rows were all replaced stays, as the record of that import. Saved data (R3b) works from the rows.
- **Results:** the import's results gain `RetailSales` (upload, rows saved, rows replaced) and the summary "Retail Sales Records (Whole Foods Market portal): 1,271 rows saved for 10 weeks · week ending 26 Jul – 27 Sep 2026 · by region; 1,271 saved rows replaced."
- **The provider's recipe:** platform admins can open Retail Sales Records to map a portal's file and save it as that portal's recipe, as for another distributor's DSR. Brands' imports find it by the portal. The saved-recipe code already worked per source, so only the access rule changed (`ImportTargetSources`).
- **P20:** Retail Sales Records joins the imports a platform admin can make for a Brand company (`ImportWizardForOrganization.TargetKeys`).
- **Shared wording:** `RetailSalesWords` (DataUpload) writes period labels, counts and the overlap message for the preview and the job, and later the report.
- **Where the code sits** (the plan said "in DataUpload"):
  - the job, the row builder and the store's interface are in DataUpload;
  - the store itself is in Shared.Infrastructure, beside the main database context it writes with.
- **Tests:**
  - **New:**
    - `RetailSalesRowsTests` and `RetailSalesImportJobTests` (DataUpload);
    - `RetailSalesConfirmTests`: queueing, the tick, RS-2 at confirm, portal gone, platform level, results;
    - access and P20 cases;
    - `RetailSalesImportDatabaseTests`.
  - **The database test, on `caboodle_iw`:**
    - runs the WFM file through the wizard's preview, then the real job and store, twice, for a test brand and a test portal;
    - result: 1,271 rows saved, then 1,271 saved replacing 1,271;
    - the brand holds 1,271 rows, $1,935,927.09, 23 UPCs (all with a valid check digit), 10 weeks;
    - everything it wrote is removed afterwards.
    - It needs `RETAIL_SALES_SAMPLES` as well as the connection: `iw-dbtests.ps1 -Project DataHub.Application.Test -Filter FullyQualifiedName~DataHub.Application.Test.RetailSales`.
    - It caught one bug, now fixed: the upload was saved before the replaced count was known, so it recorded 0.
  - **Full suite:** 12,944 passed, 21 skipped, none failed (R2a: 12,925).

### R3a — BE: report core · M

- **Payload and filter SQL**, from one builder as for DSR.
- **Routes:** periods, filter-data, summary and trend.
- **Rules:** the figure rules and the last-year rule.
- **Tests check the WFM figures:** Net $1,935,927.09, last year $1,811,266.68, TDP 4,362, $/S/W $44.38.

**As built (2026-12-09, committed BE `3ffcbf7ed`, not pushed):**

- **Routes:** `RetailSalesReportsController` (`api/v1/retailsalesreports`), POST `periods`, `filter-data`, `summary` and `trend`. Each needs `RequireModule("retail-sales-report", View)` with the brand header, as the DSR's routes do.
- **Payload** (`RetailSalesReportPayload`):
  - the mode (`ByDate` = 5, `RunningTotal` = 10), `FromDate`/`ToDate`, or the running total (`DataSourceId`, `Weeks`, `End`);
  - `Currency`;
  - the filters: `DataSourceIds`, `Retailers`, `Banners`, `Channels`, `Regions`, `States`, `Cities`, `Stores`, `Departments`, `Categories`, `SubCategories`, `Brands`, `Products` (UPC keys). Each is "any of"; the filters combine with "and".
  - By date takes the single periods that **end** within the dates. A running total is never in a by-date sum.
  - Refused: a running-total request without its choice, dates out of order, a currency that isn't 3 letters.
- **One SQL builder** (`RetailSalesReportSql`):
  - the filters, as parameters only; filter-data leaves out the filter it lists;
  - the mode's periods;
  - one sums query, giving per group and provider this year's sums, Caboodle's own rows for last year, and the file's last-year columns. R3b's cards reuse it with their own grouping.
- **The rules are in C#, not SQL** (`RetailSalesFigures`):
  - **TDP:** each provider's store-weeks ÷ the weeks its periods in view count as, added over providers. A running total's is as uploaded.
  - **A row's distribution points:** its stores selling; else the file's TDP; else, for a store-level row, 1 when it sold.
  - **$ / store / week, ARP and % on promo:** as §4.5.
  - Units and cases are kept apart, and figures are rounded to 2 places.
- **Last year** (`RetailSalesReportScope`), per provider and period in view:
  - **The brand's own rows come first,** when it has saved the same period a year earlier: weeks and running totals 52 weeks earlier, a month the same month, a date range the same dates.
  - **Otherwise the file's own last-year columns.**
  - **Where Caboodle has the period,** a group with no rows then sold nothing: 0, so it shows New. Otherwise it has no figure ("—").
  - **Only the mode and the provider filter decide the periods in view,** so a product that sold last year and not now still shows as Not selling.
- **Currency (RS-7):** the one asked for; else USD when the rows in view have it; else their first. One currency at a time.
- **`periods`** answers:
  - providers, with their levels, period types, span and rows;
  - the single periods' span, and the dates the page opens on;
  - running totals, newest first, each labelled, e.g. "52 weeks ending 17 May 2026 · Sprouts portal";
  - currencies, USD first, and the default mode (RS-11).
  - **One change from the plan:** the page opens on the DSR page's rolling 12 months. When no single period ends in them, it opens on the 12 months up to the latest period's month, so it doesn't open empty.
- **`filter-data`** answers one filter's options, under the other filters, the mode's periods and the currency:
  - providers by name;
  - stores from store-level rows only: "name #number — city, state (retailer)";
  - products as "description (UPC)", described as the newest upload describes them.
- **`summary`** answers:
  - **the cards with data:** Net Sales (with Gross Sales and Returns), Units, Cases, Avg Retail Price, TDP, $ / Store / Week, % $ on Promo. Each comes with last year, the difference and the % change.
  - **where last year comes from;**
  - **the "what's in view" line** for each provider: "{provider} · weekly · by region · 26 Jul – 27 Sep 2026 · last year from the file".
  - Filters that leave no rows show Net Sales $0, not an empty page.
- **`trend`** answers one point per period in view, with every figure for this year and last year. A week with no rows under the filters shows $0.
- **Tests:**
  - **New:**
    - `RetailSalesFiguresTests`;
    - `RetailSalesReportTests`: the SQL builder, the four routes on mocked answers, and the validators;
    - `RetailPeriodTests`: last year's period and the week count.
  - **`ActiveBrandHandlersTests`** now covers the report's four handlers (73 in all): each asks the access engine for the brand before it reads anything.
  - **The database test,** `RetailSalesReportDatabaseTests` on `caboodle_iw`, imports the WFM file for a test brand and a test portal, then runs the real routes. Results:
    - 1,271 rows;
    - net $1,935,927.09; last year $1,811,266.68, from the file;
    - TDP 4,362, last year 4,034.10 (the plan's 4,034 was rounded); $/S/W $44.38;
    - 10 trend points, adding up to the totals;
    - options: 1 provider, 11 regions, 23 UPCs, 2 brands, no stores;
    - the BUBBIES brand alone: $189.81.
  - **The same file moved a year earlier,** imported too: last year becomes $1,935,927.09, from Caboodle's data, and TDP doesn't change.
  - Everything the test writes is removed afterwards. It runs with `iw-dbtests.ps1 -Project DataHub.Application.Test -Filter FullyQualifiedName~DataHub.Application.Test.RetailSales` and `RETAIL_SALES_SAMPLES` set. The R2b test's file and import helpers are now shared.
  - **Full suite:** 12,983 passed, 21 skipped, none failed (R2b: 12,944).
- **Not measured yet:** speed on a large store-level history.

### R3b — BE: cards and export · M

- **The cards:** the seven cards, period comparison, saved periods and delete.
- **Export:** the card exporter.
- **The FE contract** in BE `docs/RetailSalesReport-FE.md`.

**As built (2026-12-09, committed BE `203e33429`, not pushed):**

- **Routes** on `RetailSalesReportsController`:
  - POST `by-product`, `by-retailer`, `by-region`, `by-store`, `by-state`, `by-category`, `details`, `period-comparison` and `saved-periods` need View;
  - DELETE `saved-periods` needs Import.
- **One request for all seven cards** (`GetRetailSalesCardRequest`): the payload with `Card`, `PageSize` (−1 for every line), `CurrentPage`, `SortKey` and `SortingOrder`. Each route sets the card.
  - **One change from the plan:** not one request per card (`GetRetailSalesByProductRequest` and so on). The exporter reads the same request, with `card` in it, and the registry test needs an exporter's filter to be a route's request.
- **The grouped cards** (`RetailSalesCards`):
  - Each card groups R3a's sums query its own way: by UPC; by retailer and banner; by region; by store; by state; by department, category and subcategory.
  - The figure and last-year rules apply per line, as for the summary, with a New or Not selling status.
  - Lines are sorted and paged after the figures are worked out, since most sort keys are figures.
    - Blanks sort last.
    - Ties go by the line's key, so pages never overlap.
    - An unknown sort key falls back to Net Sales, highest first.
  - **Sales by Product** names each UPC as the newest upload does: description, brand and category.
  - **Sales by Store and Sales by State** read store-level rows only. When the files in view have none, the card is empty with a note: "The files in view give no store-level rows, so there are no stores to show."
- **Sales Details** pages the saved rows in SQL:
  - every column, with the provider and the period's label;
  - newest period first;
  - sorted only by a fixed list of columns.
- **Period comparison:** in running-total mode, the chosen provider's running totals that end on the chosen date, every length, shortest first. Each comes with last year and the % change.
- **Saved data:** per provider, each saved period once, with:
  - its levels, rows and $ sales;
  - the upload that saved it: file, who and when.
  - Providers are listed by name, periods newest first.
- **Delete:**
  - Each chosen period must be one that Saved data lists.
  - The store takes the same lock as an import and deletes in one transaction.
  - The answer reads, for example, "Deleted 284 rows saved for 2 periods."
  - Upload history stays.
- **Export:** `RetailSalesCardExporter`, module type `RetailSalesCardExport` (200), through `export/start`. Needs Export.
  - The filters JSON is the card request.
  - The file has the card's columns in the page's order.
- **FE contract:** BE `docs/RetailSalesReport-FE.md` covers every route of R3a and R3b, the payload, the enums as numbers, the figures, the export body, and Saved data with delete.
- **Tests:**
  - **New:** `RetailSalesCardsTests`. It runs the cards on mocked answers and checks sorting and paging, Sales Details, the comparison, Saved data, the delete checks and the exporter.
  - **`ActiveBrandHandlersTests`** covers 77 handlers now (4 more).
  - **`ExporterRegistryTests`** checks that the new exporter is registered.
  - **The database test** on `caboodle_iw` now also runs the cards, the export, running totals, Saved data and a delete on the WFM file. Results:
    - Sales by Product: 23 lines. Retailer: 1. Region: 11. Category: 3. Each adds up to $1,935,927.09, with last year $1,811,266.68.
    - Store and State: empty, with the note, because the file is by region.
    - Sales Details: 1,271 rows, 25 on the first page.
    - Region export: 11 rows, 17 columns.
    - **The file again, as 4- and 12-week running totals:**
      - the comparison shows both, $193,074.91 each (last year $171,255.38);
      - By date still gives $1,935,927.09.
    - **Saved data:** 40 periods, 5,084 rows.
    - **Delete:** removing the week ending 26 Jul and its 4-week total deleted 284 rows. That left 38 periods and $1,742,852.18.
  - **Full suite:** 13,005 passed, 21 skipped, none failed (R3a: 12,983).
- **Not measured yet:** card speed on a large store-level history. Lines are sorted in memory.

### R4 — admin · S

- **Data Sources:** the form and the list.
- **Wizard:** the settings entry and the labels.

**As built (2026-12-09, committed admin `b7a3786` and BE `feafb95da`, not pushed):**

- **Data Sources** (Data Mapping → Data Sources):
  - **The form:** Kind is chosen first, Distributor or Retailer portal.
    - A retailer portal gets CRM retailer (searchable, optional), Quantity in the files, Currency (USD or CAD) and Active.
    - A distributor keeps CRM distributor, Quantity and Active.
    - The kind is fixed for KeHE and UNFI and once a source has data ("… has sales data, so its kind can't change").
    - The help under each field follows the kind; the server's refusals land on their fields.
  - **The list:** a kind tag on each source, and a filter: All, Distributors, Retailer portals, with counts.
    - The line under the name gives the unit, the currency for a portal, and the CRM retailer or distributor.
    - A portal with saved sales can't be deleted: "… has retail sales saved. Deactivate it instead."
  - The page's wording and the menu hint name both kinds: "Distributors and retailer portals brands load sales from".
- **Import Wizard Settings:** nothing to change. The settings list comes from the server, so Retail Sales Records already shows with its switch and under "Open to brands" ("Brand pages only"), off until switched on.
- **Import Wizard** (platform admins):
  - **New import:** Retail Sales Records is one card; the retailer portal is picked inside it, under "Retailer portal".
    - For **a brand** it imports; for **all brands** it maps the file and saves the portal's recipe only.
    - When the brand hasn't the module, the note names the Retail Sales Report.
  - **Preview:** a Retail sales panel:
    - the brand, the portal and the periods' summary, with each period and its rows (8 shown, then "and N more");
    - the file's totals in the portal's currency: $ sales, units (or cases), gross, returns, and last year's $ and units, "to check against the portal";
    - the replace line and its tick ("Replace the 1,271 saved rows"); Import waits for it. Otherwise: "No … rows are saved for … these periods yet, so nothing is replaced."
    - Overlaps of another shape (RS-2), brands and check digits come as the preview's problems and notes, as the server writes them.
  - **Importing and results:** the job saves every row in one go, so there is no progress bar. Results show Sent, Saved and Replaced, with the server's summary; the import drawer says the same in a line.
  - **Recipe:** a field's hint lists the headers portals print for it ("Portals call it Net Sales, …").
- **Brand Data Cleanup:** "Retail Sales Records" in a "Retailer portals" group, with its hint (the brand's rows from every portal, then the uploads).
- **Module catalog:** nothing in admin. The server's catalog has had Retail Sales Report since R1.
- **One BE change:** the wizard's targets list gives each portal's Retail Sales Records entry a `group` (the import, with the portal as the choice), as Distributor Sales Records' entries have. The admin's dialog shows one card from it, and the web's will in R5c. BE `docs/ImportWizard-FE.md` gains a Retail Sales Records section: the entry, fields, `preview.retailSales`, confirm with `replace`, and `import.retailSales`.
- **Checks:**
  - admin: `tsc` and ESLint clean (the admin app has no tests);
  - BE: `RetailSalesPreviewTests` checks the group; Import Wizard tests 1,259 passed; full suite 13,005 passed, 21 skipped, none failed (the same count as R3b: the new check is in an existing test).
  - Not run in a browser: that is R6.

### R5a — web: the page · L

- **The page:** shell, period bar, what's-in-view line, summary cards and trend.
- **The drawers:** filter (with pins) and Saved data.
- **Reports hub:** the tile.

**As built (2026-12-09, committed web `9a1fa19a`, not pushed):**

- **Route and access:** `[brandID]/(data upload)/retail-sales-report`, gated on the module `retail-sales-report` (new in `MODULE_SLUGS` and the route map), and listed in `next.config.js`'s brand route rewrites so a Brand company's short address works. Components in `components/data-upload/retail-sales-report/`; service `retailSalesReport.service.ts`, hooks `hooks/data-upload/retailSalesReport.ts`, shapes `models/retailSalesReport.interface.ts`.
- **Reports hub:** a "Retail Sales Report" tile under Data Upload Reporting ("Sales from your retailer portals, against last year."), shown to whoever has the module.
- **How the page opens:**
  - The title band ("Retail Sales Report", Back to Reports) shows at once.
  - The page waits for the saved (pinned) filters (key `retail-sales-report`), then for `periods`, so it asks for the report once, on the right view.
  - Nothing saved (`hasData: false`): "No retail sales yet", with Upload when it can be offered; otherwise it says Retail Sales Records come in through the Import Wizard.
- **Toolbar:** Upload, Saved data, Refresh, Filter (Filter shows as on when anything is narrowed). Refresh reloads every query of the page (their keys all start `get-retail-sales-`).
- **Upload:** opens the Import Wizard with `?upload=DataUpload.RetailSales`. It shows only when the person has Import on the report and in the wizard, the wizard lists the import for the brand, **and this app's wizard screens take it**. That last part comes with R5c, so until then Upload stays hidden and the empty page shows the wording for "can't upload here".
- **Period bar** (in the toolbar row):
  - By date | Running total. A mode the brand's data doesn't have is disabled.
  - By date: one date range, opening on the server's `defaultFrom`/`defaultTo` (the rolling 12 months), "Weeks and months that end in these dates".
  - Running total: the saved running totals by their labels, newest first.
- **What's in view:** one line per provider (the server's `text`), then the currency and where last year comes from (Caboodle, the file, both, or none).
- **Summary cards:** the server's cards in its order, only those with data. Each shows the figure, then "↑ +6.9% · +$124,660 vs last year ($1,811,267)", or "Last year —". Net Sales adds "Gross … · Returns …". Totals in whole units, Avg Retail Price and $ / Store / Week in cents, % on Promo differences in points. No rows in view: "No sales in this view".
- **Trend (By date):** this year (blue, solid) against last year (orange, dashed) by period, with a crosshair tooltip (the period, both years and the change). It switches between Net $, Units, ARP, TDP and $/S/W, offering only the measures the files give, and has a Table view of the same figures. The two colours were checked for colour-blind separation in light and dark; orange is under 3:1 on white, which is why the table view is there.
- **Period comparison (Running total):** a table of every running total ending on the chosen date, shortest first, with each measure that has figures: this year, last year and the change. The chosen length is highlighted.
- **Filter drawer:** Currency (only when the brand has more than one), then Provider, Retailer, Banner, Channel, Region, State, City, Store, Department, Category, Subcategory, Brand and Product. Options come from `filter-data` under the other filters, the period and the currency. Reset goes back to the opening view. The pins footer saves the mode, the dates, the running total, the currency and every facet; a pinned total or currency no longer saved falls back to the default.
- **Saved data drawer:** per provider (rows, periods, currency), the saved periods: period, saved as, rows, $ sales, file, saved by and when. With Import, periods can be ticked and deleted, one provider at a time; the confirm names the rows ("Delete 127 rows saved for week ending 27 Sep 2026?", or "… for 2 periods?"). The server's message is the toast; then the period bar, the report and Saved data reload, and a view on a deleted running total moves to the newest one.
- **Fira Sans, as an experiment (owner, 2026-12-09):** this page only is set in Fira Sans (`retailSalesFont.ts`, `next/font/google`). The page re-points the app's two font variables (`--font-ui`, `--font-display`) on its wrapper; the drawers, antd's popups and the chart take the same font explicitly, since they render outside the wrapper. The rest of the app keeps Inter and Montserrat. To drop it, delete `retailSalesFont.ts` and its uses; to keep it everywhere, move it to the root layout.
- **Not in R5a:** the seven cards and Export (R5b); the wizard screens and Upload's last condition (R5c).
- **Checks:** `tsc` (no errors in `src`; the only ones are in the generated `.next` route types) and ESLint clean (0 errors). New tests: helpers 19, service 7, page 10, parts 9 (45). Full web suite: 7,823 passed, 3 skipped, 5 failed; the 5 are three suites that fail on the base commit too (two CSS style checks and the bare-workspace-links check). Fira Sans was checked in a dev compile: the page builds and the font's CSS is in that page's own stylesheet only. Not run in a browser: that is R6.

### R5b — web: the cards and export · M

**As built (2026-12-09, committed web `27420232`, not pushed):**

- **Where:** below the trend (or the period comparison), in the page's order: Sales by Product, Sales by Retailer / Banner, Sales by Region, Sales by Store, Sales by State, Sales by Category, Sales Details. `RetailSalesCards.tsx`; definitions and rules in `retailSalesCards.helpers.ts`; one route call (`getCard`) and hook (`useRetailSalesCard`).
- **Each card** asks its own route with the page's filter and its own page and sort. Sorting and paging are on the server (10 a page), and a new sort or a new filter goes back to page 1. Opening sort: Net Sales, highest first; Sales Details: newest period first.
- **Grouped cards (six):**
  - The card's own columns first (Product: UPC, description, brand, category; Retailer / Banner; Region; Store: retailer, store #, store, city, state; State; Category: department, category, subcategory).
  - Then the figures: Net Sales (last year under it), Net vs LY, Gross Sales, Returns, Units (last year under it), Units vs LY, Cases, Avg Retail Price, TDP, $ / Store / Week, % $ on Promo, and Status ("New" green, "Not selling" amber).
  - Only the figures the files in view give are shown, read off the view's totals, so every card and every page has the same columns. A "vs LY" column needs both years; Status needs last year.
  - Sales by Store and State: with no store-level rows, the empty card shows the server's note ("No stores to show" and why).
- **Sales Details:** a page of the saved rows: Provider, Period, Level and $ Sales and Quantity (with "units" or "cases") always, then every other saved column with a value on the page, in the export's order. Money in cents, in the row's currency.
- **Export (type 200):** each card's Export offers All data, Filtered data and Current page, as the Distributor Sales cards do.
  - One job for the page, with its progress at the top; starting an export from a card further down scrolls the progress into view.
  - `filtersJson` is the card's request plus `card`. Every choice keeps the card, the sort and the view (mode, running total, currency): a running total can't be exported without it. All data drops the dates and the filters ("Every saved week and month…" or "The whole running total…"); Filtered data keeps them; both send every line. Current page sends the card's page.
  - Filtered data is offered when the dates or a filter narrow the view.
  - No Export without the Export action; none can start while a job runs.
  - `ExportModuleTypeEnum.RetailSalesCard = 200`.
- **Checks:** source type check and ESLint clean (0 errors). Tests: cards 13 (new), page 14 (4 new for the cards and the export). Full web suite: 7,840 passed, 3 skipped, 5 failed (the same three suites that fail on the base commit). Not run in a browser: that is R6.

**Follow-up: card headers (2026-12-09, owner, committed web `804062e2`, not pushed):**

- **The bug:** the font-preview screenshots showed card headers running into each other ("Net vs LY", "Gross Sales" and "Returns"; "TDP" and "$ / Store / Week"), over short values such as "—" and on the empty Store and State cards. It happened in both fonts. The shared table pins its header, and antd draws a pinned header as a table of its own whose columns take the body's widths, so a header wider than its column's values overlapped the next one.
- **The fix:** every card column (the six grouped cards and Sales Details) gets `columnLayout(title)`: a `width` of at least its whole header (`columnWidth`: the title's letters, the sort carets and antd's 16px a side) and `whitespace-nowrap`. Under `scroll.x: "max-content"` the width is a floor; without nowrap antd wrapped "Sauerkraut 25 oz" to fit it, so each value stays on one line and a column still grows to its widest value. Cards wider than the page scroll sideways, as before.
- **Sizes:** the letter widths fit the header type (12px, weight 600) in Inter, the wider of the page's two faces. Every card header was measured in Chrome in both fonts; the estimate covers each Inter width, tightest "Manufacturer" (80.4px measured, 80.5px estimated), plus 4px spare.
- **Checks:** checked in Chrome in both fonts, with the empty cards, on a temporary preview page (not committed). ESLint and type check clean. Tests: cards 15 (2 new: every title the cards use is in the measured Inter table and gets at least that width plus carets and padding; every column gets its width and one-line values); the four Retail Sales suites pass, 57 of 57.

### R5c — web: the wizard screens · M

- **Entry:** the wizard entry and the provider choice.
- **Recipe step:** Period values.
- **Preview and results:** the preview pieces (§5) and the results.

**As built (2026-12-09, committed web `f66fb731`, not pushed):**

- **The import is on:** `DataUpload.RetailSales` is in the web wizard's `SUPPORTED_TARGETS`, right after Distributor Sales Records, so the brand's new-import dialog offers it and the Retail Sales Report's Upload shows (when the person has Import on the report and in the wizard, and the wizard lists it for the brand). `isRetailSales` beside `isDistributorSales`.
- **New import:**
  - One entry, "Retail Sales Records", "A retailer portal's file", with a shopping-cart icon. The server lists it once per active portal; the dialog shows the portals as the choice inside it, under "Retailer portal".
  - **A group's choice now shows even when the list has one** (as the admin's does), so a brand sees the portal its file goes in as: "Whole Foods Market portal is the only retailer portal on the list. Ask the Caboodle team to add another." This also applies to Distributor Sales Records if only one distributor were listed.
  - The portals' files share their columns, so the wizard never suggests one. With two or more and none picked: "Pick the retailer portal the file is from."; a dropped file waits with "Which retailer portal is sprouts.csv from?" and an "Import as …" button per portal. The upload sends the portal (`dataSourceId`).
  - The report's Upload (`?upload=DataUpload.RetailSales`) opens on the entry; with one portal it is picked already.
- **Recipe:**
  - A field's hint lists the headers portals print for it ("Portals call it Week Desc, Time Period, …"), and Period's hint says the forms it reads: a week (Week Ending 2026-07-26), weeks ending on a date (52 Weeks End 05/17/26), a month (July 2026) or a date range (2026-04-02 to 2026-07-16).
  - **"Same for the whole file" on a field with allowed values is now a pick list**, as a fixed value already was, so Period Length for the whole file is picked from 1 week … 52 weeks, 1 month. It applies to any import's field with allowed values.
  - **Period values:** after a preview, the recipe shows how the last preview read the file's periods: "The last preview read the file's periods as 10 weeks · week ending 26 Jul – 27 Sep 2026 · by region", with each period and its rows (8, then "and N more").
- **Preview** (`RetailSalesPreview.tsx`, ported from the admin's R4 panel):
  - the portal and the periods' summary, each period with its rows;
  - the file's totals in the portal's currency, to the cent: $ Sales, Units (or Cases), Gross $ Sales, Returns, and last year's $ and units, "to check against the portal";
  - the replace line and its tick ("Replace the 1,271 saved rows"); Import waits for it and confirms with `replace=true`. Otherwise "No Whole Foods Market portal rows are saved for these periods yet, so nothing is replaced."
  - Overlaps of another shape (RS-2) come as the preview's problems, and the brands and check digits as its notes, as the server writes them.
  - The confirm reads "Import 1,271 rows as Whole Foods Market portal sales?", with the replace sentence under it.
- **Importing:** "Importing 1,271 rows", "The rows are saved in one go, replacing the saved rows of the file's periods." No progress bar: the job saves every row or none.
- **Results:** Sent, Saved and Replaced, the server's summary (rows, periods, rows replaced), and a "Retail Sales Report" button when the import completed.
- **Checked in Chrome:** the preview panel (replacing and nothing-replaced, cases) and the recipe's periods line, on a temporary page with sample figures (not committed). The dialog, recipe and results against the real server are R6.
- **Checks:** ESLint and the source type check clean. Tests: `retailSales.test.tsx` 14 new (helpers and order, the dialog with one and two portals, the panel, the recipe's periods, the preview's tick and confirm, the results and the report link); wizard and Retail Sales suites 115 of 115. Full web suite: 7,826 passed, 3 skipped, 35 failed in 10 suites: the same three suites that fail on the base commit, and seven that ran long under load and pass alone (one, promotions rows, also passes on the base commit).

### R6 — browser run · S, $0 (Claude off)

- **Setup:** local API on `caboodle_iw`, the owner signed in. The wizard on, Retail Sales Records switched on and open to brands, and the module on one test brand.
- **Steps:**
  1. The admin adds "Whole Foods Market portal".
  2. The team saves its recipe from the WFM file.
  3. The brand imports.
  4. The report is checked against the file's totals.
  5. A second import replaces the first.
  6. Saved data deletes a period.
  7. One card is exported.
- **Scripts:** setup and cleanup, as for P19d.

**As run (2026-12-09, $0, Claude off): all seven steps passed.** Six findings: four on the report page, one in the admin's preview, one for the owner about the export's columns (below). Nothing was changed in the code during the run.

- **How it was run:**
  - API from the worktree on `caboodle_iw` (port 5199, `iw-api-run.ps1`), web on 3000 (`--webpack`), admin on 3004.
  - The owner signed in once per app; Claude then drove two Chrome windows through Chrome's debugging port (playwright-core in the session's scratchpad) and took a screenshot of each screen. A read-only watcher printed each step as it reached the database.
  - **Two Chrome profiles are needed:** both apps sit on `localhost` and use next-auth's default cookie name, so one browser profile holds only one app's session. Signing in to the second app signs the first out ("decryption operation failed").
- **Setup:**
  - **The catalog seed first:** `caboodle_iw`'s module catalog had no Retail Sales Report until the owner clicked Seed in admin Module Configuration → Platform Operations. Any database needs the same seed before the module can be switched on (release step).
  - Then `tools/rs-r6-setup.ps1 -Brand <brand>` (writes `caboodle_iw` only, refuses a non-local host) recorded the settings row's old values and set:
    - the wizard on, Claude off, brands can import;
    - Retail Sales Records switched on and open to brands (added to both lists, nothing taken off);
    - the Import Wizard and Retail Sales Report modules on Rise & Puff.
  - **Old values, for a cleanup by hand** if the state file is lost: wizard on, Claude on, brands can't import, switched on `{DistributorSalesRecords}`, open to brands `{}`. The two module assignments added: `2f4cb2ab-…` (import-wizard) and `2cd03bc2-…` (retail-sales-report).
  - `tools/rs-r6-cleanup.ps1` puts back exactly those values. `rs-r6-check.ps1` and `rs-r6-watch.ps1` are read only. The state file stays beside the scripts the setup ran from (the session's scratchpad).
- **1. The portal:** the owner added it in admin Data Sources as "Whole Foods Market" (without "portal"): retailer portal, units, USD, CRM retailer Whole Foods Market, active.
- **2. The team's recipe (admin, platform admin):**
  - Upload → Retail Sales Records → For: "All brands (save the recipe only)" → Retailer portal: Whole Foods Market → the WFM file. The session opened in 3 s.
  - **Recipe by name matching, 23 of 29 columns, no Claude:** UPC from Scan Code, Product Description from Item Description, $ Sales from Net Sales, Unit Sales, Period from Week Desc, Region, the product attributes, gross, returns, last year's figures and the store counts.
  - **Preview in 3.3 s:**
    - 1,271 read, 1,271 to import, 0 skipped, 0 rejected, 0 warnings;
    - "10 weeks · week ending 26 Jul – 27 Sep 2026 · by region", each week with its rows;
    - totals to the cent: $1,935,927.09, 270,389 units, gross $2,002,098.34, returns −$1,739.82, last year $1,811,266.68 and 293,994 units;
    - the notes on the two brands (BUBBIES MOCHI 1,267 rows, BUBBIES 4 rows, $189.81) and the added check digits;
    - Import greyed out, as nothing is imported for all brands.
  - Saved as "WFM portal - Weekly Item Summary Detail", for every brand.
- **3. The brand's import (Rise & Puff's own user):**
  - **The report, empty:** "No retail sales yet" with Upload.
  - **Upload opens the wizard's dialog** with Retail Sales Records chosen and the portal picked ("Whole Foods Market is the only retailer portal on the list. Ask the Caboodle team to add another."), and "Columns are matched by name; Claude isn't used for this file."
  - **The team's recipe applied by itself:** the file went straight to Preview in 7.8 s, under "Saved recipe · WFM portal - Weekly Item Summary Detail · v1 · Caboodle", with the same totals and "No Whole Foods Market rows are saved for these periods yet, so nothing is replaced."
  - **Import:** the confirm "Import 1,271 rows as Whole Foods Market sales?". Imported in about 3 s: Sent 1,271, Saved 1,271, Replaced 0, with the line "Retail Sales Records (Whole Foods Market): 1,271 rows saved for 10 weeks · week ending 26 Jul – 27 Sep 2026 · by region." and the Retail Sales Report button.
  - **The database:** 1,271 rows, $1,935,927.09, 270,389 units, last year $1,811,266.68, 10 weeks, 23 UPCs.
- **4. The report against the file:**
  - What's in view: "Whole Foods Market · weekly · by region · 26 Jul – 27 Sep 2026 · last year from the file".
  - **The summary cards** give the figures checked in §2:
    - Net $1,935,927 (+6.9% against $1,811,267), gross $2,002,098, returns −$1,740;
    - units 270,389 (−8% against 293,994);
    - Avg Retail Price $7.16 (last year $6.16);
    - TDP 4,362 (last year 4,034.1);
    - $ / Store / Week $44.38 (last year $44.90).
  - **The cards add up to the same totals:**
    - product: 23 UPCs, Churro and Pickles marked New;
    - retailer: one line, Whole Foods Market;
    - region: 10 regions;
    - category: Grocery Frozen $1,935,737 and Meals $190, with Bakery at $0 against last year's $12,258;
    - Sales Details: the 1,271 rows.
  - Store and State say "No stores to show": the file has no store-level rows.
- **5. The second import (the same file, from the report's Upload):**
  - Preview in 5.3 s: "This replaces 1,271 rows saved for 10 weeks, week ending 26 Jul – 27 Sep 2026, Whole Foods Market."
  - **Import stayed disabled until the tick** "Replace the 1,271 saved rows". The confirm carried the replace sentence. Imported in 4 s: Saved 1,271, Replaced 1,271.
  - **The database:** still 1,271 rows with the same totals (not doubled). Both uploads are kept as history (1,271 saved and 0 replaced; 1,271 saved and 1,271 replaced). The recipe counts 2 uses.
- **6. Saved data:**
  - **The drawer:** "1,271 rows · 10 periods · USD", each week with its level, rows, $ sales, file, who saved it and when.
  - **The delete:** ticking the week ending 27 Sep 2026 turns the button into "Delete 1 selected". The confirm reads "Delete 117 rows saved for week ending 27 Sep 2026? Upload history is kept, and a later import can save these periods again.", then the toast "Deleted 117 rows saved for week ending 27 Sep 2026."
  - **The database:** 1,154 rows, $1,686,619.44 (= $1,935,927.09 − $249,307.65), 228,624 units, last year $1,562,180.83, 9 weeks.
  - **The page updated by itself:** 26 Jul – 20 Sep 2026, Net $1,686,619.
- **7. The export (Sales by Product → Export):**
  - **The menu:** All data ("Every saved week and month, ignoring the dates and the filters."), Filtered data, Current page.
  - **All data:** the export job (type 200) wrote 23 of 23 rows, `retail-sales_all_2026-12-09.csv`, 3.3 KB, and Download fetched it.
  - **The file:** 23 rows, 20 columns. Its totals equal the database's: net $1,686,619.44, last year $1,562,180.83, units 228,624, last year 244,387. Status carries New as on the screen.
- **Findings, for an R6 follow-up (all six fixed 2026-12-10; see "R6 follow-up" below):**
  - **RS6-1 (web, R5a) The page answers 500 on the server render:** "window is not defined" from `AppEChart`, through `RetailSalesTrend`. The browser then renders it, so it works, but each opening logs an error and the dev overlay counts an issue. It is the same as L51 on the Distributor Sales Report. *Fix: load the trend and the period comparison with `next/dynamic` and `ssr: false`.*
  - **RS6-2 (web, R5a) Saved data shows the save time in UTC as if it were local:** the API sends `savedOn` as `2026-12-09T17:49:43.251657` (UTC, no `Z`) and the drawer shows 5:49 PM; the machine's clock read 11:49 PM (UTC+6). *Fix: read it as UTC, as the wizard's `formatRelativeUtc` does.*
  - **RS6-3 (web, R5a) The five summary cards wrap 4 + 1 at 1,500 px:** $ / Store / Week sits alone on a second row. *Fix: five across on wide screens.*
  - **RS6-4 (web, R5a) TDP shows a decimal only when the figure isn't whole:** "4,362" against "4,034.1"; after the delete "4,347.1" against "4,022". *Fix: one rule for TDP on the summary card and in the tables (always one decimal, or whole numbers).*
  - **RS6-5 (BE or admin, R4) The all-brands preview says "No Whole Foods Market rows are saved for these periods yet, so nothing is replaced."** No brand is chosen and nothing is imported, so the line doesn't apply. *Fix: leave it out when the session is for all brands.*
  - **RS6-6 (owner's call, BE R3b) The export has columns the screen leaves out:** Cases, Cases LY and % $ on Promo, empty for a units portal whose file has no promo figures; the screen shows only the figure columns the files give. *Recommendation: export what the screen shows. Alternative: keep one fixed layout for every file.*
- **Seen, outside this feature (not for R6):**
  - The admin's AI card offers "Ask Claude again · 2 left" while Claude is off (the wizard's shared card shows it when `canAskAgain || askAgainLeft > 0`).
  - "Encountered a script tag while rendering React component" comes from caboodle.web's root `app/layout.tsx`.
- **Left on `caboodle_iw`:**
  - the setup (until the cleanup);
  - the seeded catalog;
  - the portal "Whole Foods Market";
  - the team's recipe;
  - three sessions (the admin's at Ready, the brand's two completed);
  - Rise & Puff's 1,154 retail rows and two uploads;
  - the export job.

### R6 follow-up — RS6-1 to RS6-6 · S, $0 (Claude off)

The owner approved every recommendation on 2026-12-09: RS6-1 to RS6-5 as proposed, and RS6-6 as "export what the screen shows".

**As built (2026-12-10): web `550b6392`, admin `1a1cc61`, BE `6f61bbacf`.**

- **Web (RS6-1 to RS6-4):**
  - **RS6-1:** the trend's chart (`AppEChart`) loads with `next/dynamic` and `ssr: false`, with a 320 px placeholder while it loads. The period comparison is a table, so it needed nothing. The page's document now answers 200.
  - **RS6-2:** Saved data reads `savedOn` with the app's `parseServerUtc` (CS-1877). 17:49 UTC now shows as 11:49 PM on a UTC+6 machine.
  - **RS6-3:** on wide screens (1,280 px and up) the summary row takes as many columns as there are cards. Five sit in one row; six make two rows of three; more than six wrap by four. Narrower screens are unchanged.
  - **RS6-4:** TDP always shows one decimal, on the summary card and in the card tables ("4,347.1" against "4,022.0").
  - **Tests:** the trend's lazy load, the grid's columns, the save time in UTC, TDP's decimal. The retail suites: 61 tests, all passed. ESLint and the source type check are clean.
- **Admin (RS6-5):**
  - A preview for all brands leaves out the replace line and its tick, since only the recipe is saved. The footer's reason reads "For all brands the recipe is saved and nothing is imported."
  - Distributor Sales Records' panel had the same line, so it got the same fix.
  - ESLint and `tsc` are clean.
- **BE (RS6-6, and one wording fix):**
  - **Grouped cards:** the export picks the figure columns over every line of the card, before paging, with the page's rule (`shownFigureColumns`):
    - a figure's column when either year has the figure;
    - its LY column when last year has it;
    - its % Chg when both years have it;
    - Status when last year has any figure.
    - A card with no lines keeps every column, so its header-only file still names them.
    - The screen applies the rule to the view's totals, the export to the card's own lines. They agree except on a card that reads fewer rows than the view (Store and State read store-level rows only); there the export leaves out a figure the card's rows don't give.
  - **Sales Details:**
    - Always: Provider, Period, Level, Currency, Quantity Unit, Net Sales and Quantity.
    - The other 40 saved columns only when a row has a value in them.
    - For All data and Filtered data, one SQL query over every row under the filters works this out. The file's header is written from the first batch of 10,000, so every batch must carry the same columns.
    - For Current page, it is worked out over the page, as on screen.
  - **The brands note** in the wizard's preview now reads "… An import keeps every row; the report's Brand filter separates them." It used to say "All rows are imported", which is wrong in an all-brands preview, where nothing is imported.
  - **FE contract** `docs/RetailSalesReport-FE.md` §9 updated.
  - **Tests:**
    - Three new unit tests: a grouped card's columns with and without last year and with no lines; Sales Details over the page and over every row; the optional columns against the SQL's list.
    - The WFM database test on `caboodle_iw` now also checks two things: the region export has no Cases or % $ on Promo, and the SQL's columns equal those the 1,271 rows have a value in. The retail database and wizard tests all passed (42).
    - Full suite: 13,008 passed, 21 skipped, 0 failed.
- **Checked in Chrome (R6's setup, the same windows):**
  - The report's document answers 200. Five cards in one row at 1,500 and 1,280 px. TDP "4,347.1" against "4,022.0". Saved data "9 Dec 2026, 11:49 PM".
  - **Sales by Product → All data:** 23 rows, 17 columns (was 20); Cases, Cases LY and % $ on Promo are gone. The totals equal the database's: net $1,686,619.44, last year $1,562,180.83, units 228,624, last year 244,387.
  - **Sales Details → All data:** 1,154 rows, 29 columns (was 47). These are the 27 the screen shows, in its order, plus Currency and Quantity Unit.
  - **The admin's all-brands preview, run again:** no replace line, and the brands note in the new wording. A saved preview keeps its old note until the preview is run again.
  - **One trap for later checks:** `iw-api-run.ps1` runs the last build (`dotnet run --no-build`). Build `caboodle/src/Hosts/API/API.csproj` before restarting it, or the API serves the old code.
  - `tools/rs-r6-exports.ps1` (read only) lists the newest card exports with their row counts and file sizes.
- **Found during the follow-up (not fixed; waiting for the owner):**
  - **RS6-7 (web and admin, the wizard's preview footer) The reason Import is greyed out never shows.** Fixed on 2026-12-10; see the next section. The footer puts it in a tooltip around a Popconfirm around the disabled button, and a disabled button gets no hover. It was there before R4 and R5c. Seen on the all-brands preview, where the reason is "For all brands the recipe is saved and nothing is imported." *Proposal: wrap the button in a `span` so the tooltip has something to hover (antd's own advice for disabled buttons), in both apps; small.*
  - The export's titles are its own fuller names ("Net Sales", "Product Class") where the screen has short ones ("$ Sales", "Class"). That was R3b's choice, and it is left as it is.
- **Left on `caboodle_iw` (as well as R6's list):** three more card exports (Sales by Product twice, Sales Details once), and the admin's all-brands session previewed again.

### RS6-7, the cleanup, and form help behind info icons · S, $0

The owner asked on 2026-12-10: "fix RS6-7, then run the cleanup. Also in admin Data Sources creation process have too much text. Keep them in the information icon and make the UI looks and feels better. If this sort of situation ever happens in somewhere else then fix them too."

**As built (2026-12-10):**

| Piece | Admin | Web |
|---|---|---|
| RS6-7 | `987fd21` | `93690439` |
| Data Sources form | `d850615` | — |
| Help behind info icons, every form | `48e45c0` | `42d8bacc` |

- **RS6-7: a greyed-out button's reason now shows on hover.**
  - A new `DisabledReasonTooltip` in both apps (admin `sharedComponents`, web `shared-components`).
    - It hangs the tooltip on a `span` around the button.
    - While the button is disabled, the span shows a not-allowed cursor and lets the pointer through the button (`[&_.ant-btn]:pointer-events-none`), so the hover reaches the span. This works through a Popconfirm too.
  - Used for every disabled button whose reason sat in a tooltip nobody could open:
    - both apps: the wizard's Import, Preview, Ask Claude, and the table and calendar settings;
    - admin only: the wizard's settings Save, Store Cleanup's Undo, and Module Configuration's Select all / Deselect all.
  - Test: `DisabledReasonTooltip.test.tsx` (web).
  - Checked in Chrome: on the admin's all-brands preview, hovering Import shows "For all brands the recipe is saved and nothing is imported."
- **The cleanup:**
  - `tools/rs-r6-cleanup.ps1` ran on `caboodle_iw`. The five settings values are back, and the module assignments it added are gone. `rs-r6-check.ps1` confirms both.
  - As the script intends, the run's data stays: the portal, the recipe, the imports and their rows, the exports. Delete them in Saved data or Brand Data Cleanup if wanted.
- **The Data Sources form (admin):**
  - The help under the fields moved into info icons beside the labels (`FieldLabel`).
  - Kind is two tiles, shown only when adding: Distributor ("Matched like KeHE and UNFI") and Retailer portal ("Into the Retail Sales Report").
  - What can't change sits in a locked strip at the top:
    - a built-in source (KeHE, UNFI) shows its kind, quantity and "Always active";
    - a source with sales says "Fixed once it has sales".
  - Quantity and Currency share a row. Active is a bordered row with its switch.
  - The page header keeps one line. Its second sentence moved into "How their sales come in".
  - The dialog is shorter: 968 → 587 px when adding a portal. KeHE's edit is 426 px and WFM's 582 px.
  - Checked in Chrome:
    - saves send the same payloads as before (KeHE: kind 5, quantity unit 5, active; WFM: kind 10, its CRM retailer, USD);
    - an empty name still says "Enter the data source's name.";
    - KeHE's disabled Delete still shows its reason.
- **The same fix everywhere else.**
  - **The rule applied:**
    - Static guidance goes behind the label's info icon.
    - A note that depends on what is chosen, and changes what the person must do, stays visible and short.
    - Validation messages stay where they are.
    - "Leave empty for …" becomes the box's placeholder ("No lowest", "Today", "Choose an audience first").
    - An optional field says "(optional)" in its label (a new `optional` on `FieldLabel`), not "Optional." in a help line.
  - **Admin, 29 forms:**
    - members and access: Invite a member, Change role, Approve access request, Add to organization;
    - platform: Invite staff, Staff role, Add module, Edit setting definition, Set for organizations;
    - organizations: Add domain and its join settings, Edit organization, Approve or Reject organization request;
    - CRM: Banner SKU, Banner, Category, Contact, Credential, Distributor, Sub-distributor, Price list, Product spec, Retailer, Retailer region;
    - others: Brand Report status option, Task status, the Audit log and Organization requests filters.
    - `BrandScopeSelect` (the Brand field on every brand-scoped CRM form) now puts "The record is created under this brand." behind its icon.
    - Invite a member and Add to organization show the organization's type as a tag beside the label, in place of a help line. Their pickers tag each option Brand or Brokerage.
    - The Store List's Create store keeps one intro line; the rules moved into "How it's created".
  - **Web, 7 forms:** Add domain and its join settings, Invite member, Approve request, Role editor, Project, Profile.
    - The web app had no `FieldLabel`. It now has one with the same API, and a test (`FieldLabel.test.tsx`).
  - **Left visible on purpose:**
    - Invite a member: "Must be on one of this organization's domains." (only when the organization takes matching domains only);
    - Approve access request: the role their email domain suggests;
    - a task status's group meaning; the task's locked assignee; the profile's password strength; the staff sign-up's password rule; today's Claude import count.
  - **Not touched:**
    - confirmation dialogs, which must be read before acting;
    - the descriptions of the Data Hub maintenance tools;
    - forms that already used antd's `tooltip` (Add organization, Connect brand, the Organizations filter).
  - **Know this for tests:** the info button sits inside the `<label>`, so jsdom counts it as a second control with the label's name. Web tests query such a field with `getByLabelText("Domain", { selector: "input" })`. `DomainsPanel.test.tsx` now opens the icon to find the domain rule.
  - **Checks:**
    - ESLint and the source type check are clean in both apps.
    - Web, the touched suites on their own: the company, pipeline, onboarding and profile tests and the new `FieldLabel.test.tsx` all passed (`DomainsPanel` 31 of 31).
    - Web, the full suite: the three suites that fail on the base commit failed again (rich text editor styles, the Trade Spend filter bar's styles, bare workspace links). Eight more failed while the machine was loaded (the browser was open and both dev servers were running), including three `DomainsPanel` tests that pass on their own. A quieter re-run of those eight was stopped on the owner's word; run it before release.
    - Checked in Chrome (admin):
      - Invite a member: four labels with icons; "Brokerage" beside Organization once chosen; Brands "(optional)"; one visible line for a matching-domains organization;
      - Add module, Invite staff, Add domain and Add banner SKU each show their help in the popover and no help lines.
    - The web forms were not checked in Chrome; the page stayed on its loading skeleton while the full suite ran.

## 10. Proposals to approve (recommendation first)

- **RS-1 Period types:** Week, Month and Date range add up; N weeks is a running total. *Alternative: let 4-week periods add up too (they don't overlap when a portal releases every 4 weeks). Risky, because users' 4-week exports often overlap.*
- **RS-2 An overlap of another shape is refused**, naming the saved periods. *Alternative: replace those too, which deletes more than the file holds.*
- **RS-3 Rows are left out only when every figure is blank or 0.** A row with no UPC or an unreadable period is rejected. *Alternative: drop rows with no sales this year, which cuts last year's total (WFM: 277 rows).*
- **RS-4 The UPC key, with check digits added by a per-file vote.** *Alternative: the UPC as the file writes it, digits only. The same product from two portals may then show twice.*
- **RS-5 The figure rules** in §4.5.
- **RS-6 Last year:** Caboodle's own rows when it has the period, otherwise the file's, and the page says which.
- **RS-7 Currency:** the provider's. The page shows one currency at a time, with a picker only when the brand has more than one (USD first).
- **RS-8 A Saved data drawer** with delete.
- **RS-9 The wizard is the only way in.**
- **RS-10 The import is named "Retail Sales Records".**
- **RS-11 The page opens on By date**, the rolling 12 months; with only running totals, on the latest one.
- **RS-12 Field names come from Constance's template**, since no app page exists for this data (wizard rule L47).
- **RS-13 The provider's retailer is optional.** A file with neither the provider's retailer nor a Retailer column can't be imported; the preview says why.

## 11. Risks

- **Big store-level files.** The preview runs inside the request (L15), and a store-level year can reach hundreds of thousands of rows. R2a measures a synthetic store-level file (540 stores × 23 UPCs × 13 weeks ≈ 160k rows). If it's too slow, the preview moves to a job first.
- **A wrong period wipes good data.** The guards are the replace line, the tick and Saved data. The job's transaction keeps the old data if anything fails.
- **Running totals summed by mistake.** Every query takes the mode, so single and running rows never meet in one sum; tests cover it.
- **Store counts misread.** TDP averages weeks, and per-week figures use store-weeks; tests run on the WFM file.
- **The shared wizard engine.** Changes to it (header lists, Period reading) run the full wizard suite.
- **The same branch as CS-1276.** This work goes on top of P20, and CS-1276's own P20d browser run is still open.

## 12. Not in this plan

- Side by side with distributor shipments (Constance 5 B). The provider's CRM retailer prepares for it.
- Inventory, TPR depth, feature and display flags, costs.
- PDF files (Constance is checking).
- Linking rows to the brand's products, stores or the Store List.
- Ask Caboodle over retail sales.
- Currency conversion.
- A paid Claude check: known portal headers map by name. It's offered only if you ask.
