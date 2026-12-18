# Sales Prospect Report: QA test guide

**For:** QA · **Written:** 2026-12-19 · **Ticket:** CS-1963 (part of CS-1306)

**Not on staging yet.** The branches are `feature/CS-1963-sales-prospect-report` in the backend, web and admin repos, and no PR is open. Use this guide once they are deployed to staging. What was already checked locally on 19 Dec is in [the run report](sales-prospect-report-qa-run-2026-12-19.md).

The same branch also carries the Ask Caboodle fixes of 19 Dec ([their QA guide](../ask-caboodle/ask-caboodle-qa-guide-jira-fixes-2026-12-19.md)) and the Import Wizard fix F-01 (Threshold recipes, see the Import Wizard QA guide).

---

## 1. What the report is

A new brand report with two pages, under **Reports → Sales Prospect Report**, plus one admin page.

| Page | Question it answers | Where the numbers come from |
|---|---|---|
| **DC Tracking** | Which stores does each KeHE or UNFI warehouse supply, which of them buy the brand, and which could? | The brand's **Distributor Sales Records** (real sales), plus the admin's DC Stores list |
| **Regional Target** | Where does the brand sell today, by region and banner? What would winning new banners be worth? | CRM banners, their store counts and the brand's item statuses, plus **targets** the user types. No sales history is used |
| **DC Stores** (admin app, CRM Data Upload → DC Stores) | Which DCs exist, and which extra stores does each one supply? | Maintained by Caboodle admins |

Brands and brokerages both use the report. A brokerage opens it inside a connected brand.

## 2. What DC Stores are

**A DC (distribution center)** is a distributor's warehouse that ships to stores. KeHE's **AUR** is its Aurora, Colorado warehouse. UNFI has its own DCs, and a code can repeat across distributors (AUR exists at both), so a DC is always *distributor + code*.

Every KeHE and UNFI sales row names the DC that shipped it and the store it went to. From those rows the report knows, for each DC:
- the stores it **serves**: every store on any brand's rows from that DC in the chosen months;
- which of them **buy this brand**: active stores;
- the rest: **opportunity** stores, where the brand could sell next.

The rows miss stores a DC supplies that never show up in Caboodle's sales data. **DC Stores** is the admin's list for those:

| Tab | What it holds |
|---|---|
| **Distribution Centers** | One row per distributor + DC code. **Add DCs from sales** creates a row for every code on the sales rows. A DC can get a display name, for example "Aurora, CO". The report shows the name instead of the code |
| **Stores** | Stores an admin links to a DC, by hand or by CSV. They count as served by that DC. If such a store has no sales at that DC, the report marks it "from admin list" and offers **all** of the brand's products for it |

**An empty Stores tab is normal.** It starts empty, and the report still works from the sales rows. Each DC's Stores column is 0 until an admin adds stores.

The sidebar also has an older **Distribution Centers** page (CRM). The report doesn't use it. Test **DC Stores** only.

## 3. Setup

### Done by a developer after the deploy

1. The three migrations apply when the API starts. One builds an index on Distributor Sales Records and can take a while.
2. A platform admin seeds the modules, then switches the three on for the test brand: `sales-prospect-report`, `sales-prospect-dc-tracking` and `sales-prospect-regional-target`. Use preview, then apply. Never use backfill-all.
3. If the test brokerage's connection to the brand has an access limit, add the two pages to it.
4. In admin, **DC Stores → Add DCs from sales**.

### Accounts

| Account | App | Used for |
|---|---|---|
| Platform admin | admin | DC Stores |
| Brand user with full rights on the report | web | DC Tracking, Regional Target, targets and ticks |
| Brokerage user connected to the test brand | web | The brokerage side (section 7) |
| Brand user with **View** only on the report (no Create, Update or Delete) | web | Rights (section 7) |

### Data

- Use a brand with KeHE and UNFI sales over at least 12 months. Bubbies was used locally.
- **Pick full months.** The default range is January to December of this year, so the last months can be half-loaded. A half-loaded month lowers the projection (section 5).
- **Targets and ticks are real data.** Remove the ones you add when you finish: untick, and **Remove target**.

## 4. Admin: DC Stores

| ID | Steps | Expected |
|---|---|---|
| DCS-01 | DC Stores → Distribution Centers → **Add DCs from sales** | The first time: a message with how many DCs were created. KeHE and UNFI rows each show Source, Code, "No name", Stores 0 and On Sales Rows "Yes". Run it again: "No DCs to add: every code on the KeHE and UNFI sales rows already has a DC." |
| DCS-02 | **Rename** (pencil) a KeHE DC → type a name → Save changes | "Name saved". The name shows in the list, and on DC Tracking in place of the code. Clearing the name and saving shows "No name" again |
| DCS-03 | **Add** with a code that already exists for that source, even in lower case with spaces (" aur ") | Refused: "This source already has a DC with this code." |
| DCS-04 | **Add stores** (+) on a DC → search two stores that aren't on its sales rows → **Add N stores** | "N stores added." The DC's Stores count goes up, and the Stores tab lists them with DC, retailer, banner, city and state. Adding one again is skipped |
| DCS-05 | Stores tab → **Upload** → a CSV with the columns `Source, DC Code, DC Name, Store ID, Customer Number` (see below) | The good rows are added. The result shows "N stores added · N already listed · N DC created" and a table of the refused rows with their row number and problem |
| DCS-06 | Stores tab → tick stores → **Remove selected**, or **Remove from DC** on one row | "Remove N stores from their DC? The stores stay in the Store List. Only their link to the DC goes." Then "Stores removed" |
| DCS-07 | Distribution Centers → **Delete** a DC | "Delete DC *code*?" with its store count. Then "Distribution center deleted. Its store links were removed too." |

**The CSV for DCS-05.** One row of each kind; each should give the result shown:

| Row | Expected |
|---|---|
| `KeHE,AUR,,<a Store List ID>,` | Added |
| The same store again | Already listed |
| `Sysco,AUR,,<ID>,` | "Source must be KeHE or UNFI." |
| `KeHE,,,<ID>,` | "DC Code is empty." |
| `KeHE,AUR,,,` | "Give a Store ID or a Customer Number." |
| `KeHE,AUR,,00000000-0000-0000-0000-000000000001,` | "No store on the Store List has this Store ID." |
| `KeHE,AUR,,,99999` | "No store has KeHE customer number 99999." |
| `KeHE,aur,,,<a real KeHE customer number>` | Added to AUR (the code is upper-cased; the store is found by its customer number) |
| `UNFI,ZZQ,QA test DC,,<a real UNFI customer number>` | Added, and a new UNFI DC "ZZQ" named "QA test DC" is created. Delete it afterwards |
| `KeHE,AUR,,not-a-guid,` | 'Store ID "not-a-guid" is not a Store List ID.' |

## 5. DC Tracking

Open the brand → Reports → Sales Prospect Report → **DC Tracking**.

| ID | Steps | Expected |
|---|---|---|
| DCT-01 | **KeHE**, 12 full months | The header says "N distribution centers · N products · *range*". One card per DC, with the share of stores that buy, "N of M stores buy your products", active and opportunity counts, products (bought/all), cases shipped and sales dollars. **On every card, active + opportunity = stores served.** A DC with no sales of the brand shows 0 active |
| DCT-02 | Compare one DC with the Distributor Sales Report for the same months and distributor | Cases and dollars match that DC's rows exactly |
| DCT-03 | Under **Stores by distribution center**, open a DC | "Your active products here: N of M", with **Show products** grouped by category. A note counts the sales rows with no matching store ("They count in cases and sales dollars, not in stores."). Filters: **All, Active, Opportunity, Targeted**, each with its count. Buying stores come first, with banner · retailer on each row |
| DCT-04 | Search a banner, a retailer, a store name and a city | Each one finds its stores |
| DCT-05 | Open a store, then a category | Bought products show their cases and $. The other products of the brand are offered with tick boxes |
| DCT-06 | Tick a product | It saves straight away, the projection appears, and the store moves into **Targeted**. Reload: the tick is still there. Untick it, and it goes |
| DCT-07 | A store added in DCS-04, with no sales at that DC | Marked "from admin list". Every product of the brand is offered. Stores served on the card has gone up by the stores added |
| DCT-08 | Switch to **UNFI** | The DCs change (for example ATL, CHE, MOR, RID) |
| DCT-09 | Choose more than 36 months, or an end month before the start | Refused: "Pick at most 36 months." / "To date must be in or after the from date's month." |
| DCT-10 | Mobile width and dark mode | Cards, store rows and product lists stay readable |

**How to check a projection by hand.** For a ticked product at a store:

- weekly cases per store = the product's cases at this DC in the months ÷ the DC's stores that bought it ÷ weeks
- yearly = weekly × 52
- Weeks = the days of the months the brand has sales from that distributor ÷ 7. Twelve full months = 365 ÷ 7 = 52.14.
- With no sales at this DC, the product uses all of the distributor's DCs. With none at all, there is no projection.
- **P-01, fixed after the local run:** a store whose cases for the product add up to 0 or less no longer counts as buying it. KeHE POD files list many such stores, so check at least one product that has them. The screen must follow the rule above. Before the fix, Red Ripe Strawberry at ROM showed 0.0925 a week instead of 0.1695.

## 6. Regional Target

Open the brand → Sales Prospect Report → **Regional Target**.

| ID | Steps | Expected |
|---|---|---|
| RT-01 | Open the page | Filters: region, search, **Forecast year**. Five cards: **Targets selected** ("of N banners"), **Store count** ("of X at targets · Y total"), **Priority mix** (H · M · L), **Projected cases** ("in *year*, if all targets close"), **Weighted revenue** ("of $X pipeline in *year*"). Then the **Cases and revenue by item** table, **Stores by status** (Active, Target), the **By region** table, and **Banners by region** |
| RT-02 | Pick a region | The banner list follows. A banner in several regions says "also in N other regions" and is listed in each |
| RT-03 | Check one banner | Its store count is the banner's door count in the CRM. Its status labels (for example "12 Active", "94 Not active") match the Retail Item Status page. POD = stores × Active items |
| RT-04 | **Click to target** on a banner with no target → set Priority, Likelihood, % of stores, Target date, Notes | The target is saved. Its row shows priority, "% likely", "% of stores" and "N stores targeted" (stores × %, rounded) |
| RT-05 | **Change products** → pick two products → Cost per unit, U/S/W, Reset date | One cost, one U/S/W and one reset date for both. The figures change as you type, and the sentence under them reads "2 items × N stores × U a week × W weeks to Dec 31, *year*". Check them against the worked example below |
| RT-06 | **Add products with a different cost or reset date** → a third product, a reset date in **another year** | A second set with its own fields. The first set's products can't be picked again. The **Forecast year** picker offers both years. Each year's cards and table show only that year's figures; they are never added together |
| RT-07 | Compare the cards with the table | Projected cases and Weighted revenue equal the table's **Total** line for the chosen year |
| RT-08 | Leave a set's cost empty | Units and cases still show and count. Its dollar figures are empty |
| RT-09 | Leave a set's reset date empty | Its row stays in the table in **every** year, with no figures |
| RT-10 | Outcome **Won** | The Target card counts it as won. No figure changes: likelihood still applies |
| RT-11 | Outcome **Lost** | It leaves the cards, the forecast and the targeted stores. The banner row says "Not in the forecast" |
| RT-12 | Make a second target on the same banner | Refused: "This banner is already one of your targets." |
| RT-13 | **Remove target** | "Remove this target? Its products and figures are removed with it." Then it's gone, and the cards drop back |

**Worked example** (it matched to the cent locally). A banner with **40 stores**; target at **80%** (32 stores) and **50%** likelihood.

| Set | Products | Cost | U/S/W | Reset | Weeks | Units per item | Cases per item (pack 8) | Total sales per item | CY forecast per item | Annualized per item |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 2 | $4.00 | 3 | 1 Apr 2027 | 39.29 | 3,771.84 | 471.48 | $15,087.36 | $7,543.68 | $19,968 |
| 2 | 1 | $2.50 | 2 | 1 Jul 2026 | 26.29 | 1,682.56 | 210.32 | $4,206.40 | $2,103.20 | $8,320 |

- Weeks = days from the reset date to 31 Dec, both days counted, ÷ 7.
- Units = U/S/W × targeted stores × weeks.
- Cases = units ÷ case pack.
- Total sales = units × cost.
- CY forecast = total sales × likelihood.
- Annualized = U/S/W × stores × cost × 52, before the likelihood.
- The screen shows whole numbers, so a total can look 1 off from the rows above it.

## 7. Brand and brokerage sides, and rights

| ID | Who | Steps | Expected |
|---|---|---|---|
| SIDE-01 | Brokerage user | In the brand, make a target on a banner the brand has also targeted. Tick a product at a store | Saved. The brokerage sees only its own targets and ticks; the brand's are not visible |
| SIDE-02 | Brand user | Look at that banner and that DC | The banner shows a read-only "Target by *brokerage*" chip. DC Tracking names who set the ticks ("by *name* · *brokerage*"). Neither counts in the brand's own cards or projections |
| SIDE-03 | Brand user | Open the brokerage's target | Read only: no fields to change, no Remove |
| SIDE-04 | Brokerage user | Open the brand's target by its address | "Target not found." |
| ACC-01 | View-only user | Open both pages | Figures show. No ticks, **Click to target**, editing or Remove |
| ACC-02 | Brand without the module | Reports | No Sales Prospect Report section, and its addresses don't open |

Run locally from the brand's side only: SIDE-02 and SIDE-03 passed, using targets a brokerage had made earlier. The brand's attempt to change the brokerage's target was refused. SIDE-01, SIDE-04 and ACC-01 were **not** run: the brokerage account wasn't signed in, and there was no view-only account.

## 8. Known items: don't file these

| ID | What you'll see | Status |
|---|---|---|
| P-02 | The **Add Stores** picker can show near-duplicate Store List entries at the same address (for example "ATLAS VALLEY PURVEYORS 10206" and "ATLAS VALLEY PURVEYORS 10206 I LAFAYETTE"). Pick the one the sales rows use | Store List data |
| P-03 | A CSV row with a **mistyped DC code** creates a new DC instead of being refused | As designed: "A DC that doesn't exist yet is created." Check the result's "DC created" count |
| P-04 | "Added by … on *date*" and "Changed on *date*" in the target editor show the UTC date, which can be a day off from local time | Display |
| P-05 | The default DC Tracking range is January to December of this year, which takes in half-loaded months | Pick full months (section 3) |
| P-06 | **Open questions for the client:** is "Cost per unit" the brand's price to the distributor, the retailer's cost or the shelf price? Should the forecast table have one row per category (built) or one per item? | Waiting for Constance |
| P-07 | Constance's own sheet gives figures about 9% lower | It counts 4 weeks a month; the report counts real days |
| P-08 | A brand's Active figures on Regional Target go up after Distributor Sales Records imports | First sales make items Active (CS-1279). See the Import Wizard QA guide's warning |

## 9. Reporting a bug

Include:
- the page and its address
- the brand, the account and the app
- the distributor and months (DC Tracking), or the region, year and target (Regional Target)
- the figure you saw and the figure you expected, with how you worked it out
- a screenshot and the time
