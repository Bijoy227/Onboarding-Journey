# Sales Prospect Report QA run, 2026-12-19

A local check of CS-1963 before staging: DC Tracking, Regional Target and the admin DC Stores page. Most figures were checked against the database.

**Where:** `caboodle_cs1963`, with the API from `caboodle.backend-sales-prospect` (develop + CS-1963, `75d768785`) and the web and admin `*-sales-prospect` worktrees. The brand was Bubbies Ice Cream; the brand user was its Organization Admin. Months: October 2025 to September 2026.

**Result:** the figures are right, apart from one bug in the DC Tracking projection (P-01). The admin DC Stores page passed every check. The brokerage and view-only checks didn't run: no broker sign-in, and no view-only account. Every test change was undone; the demo's targets and ticks are as they were.

QA guide: [sales-prospect-report-qa-guide.md](sales-prospect-report-qa-guide.md).

## 1. DC Tracking

| Check | Result |
|---|---|
| KeHE cards against the DB (CHN, MIA, ROM, STA) | **Exact.** Stores served, active, opportunity, share, products, cases and dollars. For example, ROM: 1,468 served, 608 active, 860 opportunity, 41.4%, 8 products, 15,001 cases, $479,119.68 |
| Products on a card | Exact. Only products whose cases at the DC add up to more than 0 count |
| UNFI cards (ATL, MOR, RID) | Exact, including MOR's 420 sales rows with no store link |
| Store list views | All 1,468, Active 608, Opportunity 860, Targeted 3 for ROM. Banner and retailer are on each row |
| A store's products | MEIJER #154: 2 bought, 119 offered (121 − 2), 4 ticked by the brand |
| Projection | **Bug P-01.** Churro is right (0.1437 a week, 7.47 cases and $236.70 a year). Alphonso Mango and Strawberry are too low (below). The fallback to all KeHE DCs (Ube, no sales at ROM) has the same fault: 0.2636 a week instead of 0.3479 |
| Ticks | Save, show on the store row (1 picked, 7.47 cases, $236.70, "by Christina Gutierrez"), and clear with an empty list. A duplicate is refused: "A product can be picked only once." Another brand's product is refused: "Pick only this brand's products." |
| Period checks | "Pick at most 36 months.", "To date must be in or after the from date's month.", "Distributor must be KeHE or UNFI." |
| An admin-list store | Marked `fromAdminList`. All 121 products are offered, in 9 categories. Stores served went up by the 2 stores added (708 → 710) |
| Page in the browser | Loads with the cards, "View more", the targeted-by names (brand and brokerage), the stores section and the unlinked-rows note |

**P-01 in figures** (ROM, KeHE, October 2025 to September 2026):

| Product | Cases | Stores that bought it | Stores the code divides by | Weekly per store, documented rule | On screen |
|---|---|---|---|---|---|
| Churro | 1,431 | 191 | 191 | 0.1437 | 0.1437 |
| Alphonso Mango | 2,183 | 266 | 290 | 0.1574 | 0.1444 |
| Red Ripe Strawberry | 2,378 | 269 | 493 | 0.1695 | 0.0925 |

The cause is in `DcTrackingSql.ProductRatesQuery`. `DcStores` and `AllStores` count every distinct store identity on the product's rows, including stores whose cases add up to 0 or less. KeHE POD files list stores with zero cases. The handoff and the API contract say "÷ the DC's stores buying it". The fix would count a store only when its summed cases are above 0, as the cards do.

**Fixed afterwards on 19 Dec** (backend `7cc1eea73` on `feature/CS-1963-sales-prospect-report`, not pushed). The projection's store counts and each product's active stores now count a store only when its cases for the product add up to more than 0. A new database test works out the rate for every product at ROM by the documented rule, separately, and compares it with the code: 28 products, 12 of them with such stores, all equal (Alphonso Mango 0.1574). SalesProspect tests: 71 passed.

## 2. Regional Target

| Check | Result |
|---|---|
| Cards, regions, banners | Load; the region table is A–Z with National last; banners are sorted by stores. Before the cleanup the Active card showed 190 banners; see section 4 |
| A test target on Whole Foods Rocky Mtn (40 stores, 80%, 50%) with two sets | **Exact to the cent** against the formulas (see the worked example in the QA guide): 32 stores; set 1 at 39.29 weeks, set 2 at 26.29 weeks |
| Cards against the table | Equal for 2026 and for 2027. The 2027 total is the sum of its rows (208,487.38 units, 26,060.94 cases); the two years are never added |
| Won, then Lost | Won: open 4 → won 1, no figure changes. Lost: the target leaves the cards (targets 5 → 4, the 2027 units drop by 7,543.68) |
| Editor in the browser | It shows the server's figures, recalculates while typing (U/S/W 2 → 4 gave 3,365 units at once), and saves. **Remove target** asks, then removes; the API then answers "Target not found." |
| Validation | "This banner is already one of your targets."; priority, likelihood and % of stores out of range; "A product can be added only once."; "Cost and units can't be negative."; "Pick at least one product."; "Add only this brand's products."; "Year must be between 2000 and 2100." |
| Missing values | A set with no cost: units and cases are projected, dollars are empty (gap 15). A set with no reset date: listed in every year with no figures (gap 5) |
| Brokerage target, seen by the brand | Read only (`canEdit: false`, "Caboodle Admin", owner Constance Wolfe). The brand's attempt to change its outcome was refused (404) |

## 3. Admin DC Stores

All passed in the browser.

| Check | Result |
|---|---|
| Add DCs from sales | "No DCs to add" (37 DCs already there: 15 KeHE, 22 UNFI) |
| Rename | "Aurora, CO" is shown on the DC Tracking card. Clearing the name works |
| Duplicate code | " aur " refused: "This source already has a DC with this code." |
| Add stores | 2 stores added; the count and the Stores tab follow |
| CSV import (10 rows) | 3 added (one by Store ID, one by KeHE customer number with a lower-case code, one by UNFI customer number into a new DC), 1 already listed, 1 DC created. 6 refused, each with its row number and message |
| Remove selected | "Remove 5 stores from their DC?…", then removed |
| Delete DC | "Delete DC ZZQ? It has no stores.", then "Its store links were removed too." |

Findings P-02 (near-duplicate stores in the picker) and P-03 (a mistyped code creates a DC) are in the QA guide.

## 4. Things found along the way

- **The Active figures included Import Wizard test data.** The Import Wizard run on the same database made 60 Bubbies items Active through first sales. Regional Target showed 190 Active banners instead of 179 until it was cleaned up. See [the Import Wizard run, section 3](../import-wizard/import-wizard-qa-run-2026-12-19.md).
- **Dates come back with a time** (`"resetDate": "2027-04-01T00:00:00"`), though the contract says `YYYY-MM-DD`. The web app handles it.
- **The editor shows UTC dates** in "Added by … on" and "Changed on" (P-04).
- **The screenshot step timed out** on DC Tracking twice; the page text was read instead. The page is heavy, but it loaded.

## 5. Not run

- The brokerage side: making a target and ticks as a brokerage, and checking it can't see the brand's.
- A view-only user (403s and hidden controls).
- Ticking in the browser: ticks were checked through the API. The browser tick was checked on 15 Dec, per the handoff.
- Mobile and dark mode: checked on 15 Dec, per the handoff.

## 6. Cleanup (done)

- **Removed:**
  - the test pick on ACME #1
  - the two test targets and their 5 products
  - the 5 store links
  - DC ZZQ
- **Restored:** AUR's name cleared.
- **Untouched:** the demo targets and ticks. Regional Target shows the 4 brand targets as before.
