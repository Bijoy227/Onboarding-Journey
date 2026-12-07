# Import Wizard — Platform admins import for an organization (P20)

**Plan written 2026-12-07 · approved 2026-12-07 with all recommendations (IW-D69) · P20a committed (BE `8c0a40294`, `ac17e1e81`, `676141e12`); P20b committed (caboodle.admin `f8ce956`); P20c committed (caboodle.web `8d867703`); P20d prepared, not run (it needs the owner's browser session, §10).**
Read from:
- BE `feature/CS-1276-generic-distributor-sources` @ `5222b2759`, plus that day's uncommitted follow-up (Distributor Sales Records as one import and one switch);
- caboodle.admin @ `271cbac` and caboodle.web @ `447dde30`, on the same branch, plus their uncommitted follow-ups;
- local `caboodle_iw`.

## 1. What was asked (owner, 2026-12-07)

- In the admin panel's New import, Distributor Sales Records offered only **Threshold**.
- The owner wants this flow:
  1. The admin picks the **import**.
  2. The admin picks the **organization**, from a list that fits the import. For Distributor Sales Records that means **brands only, never a brokerage**, since only brands have those records.
  3. For Distributor Sales Records, the admin picks the **distributor** (the provider).
  4. The rest of the flow follows; part of this plan is to work it out (§4).
- The owner agreed with the four recommendations given in chat (P20-1 to P20-4) and asked for this plan.

## 2. How it works today

- **A platform admin always imports at the platform's level**, with no organization or brand.
  - `ImportWizardAccess.LevelOf`: `IsPlatformAdmin` → `Platform`.
  - The import is saved with `Level = Platform`.
- **Brand imports are closed to platform admins.**
  - These are the imports whose handoff is `RequestImporter`, `BrandImportJob`, `CategoryReviewJob` or `DistributorReportJob`.
  - `GET targets` leaves them out, and confirm refuses them ("Imports of … run on a brand's pages only.").
  - **The one exception is CS-1276's other-distributor import.** An admin maps it to save a recipe for every brand, and can't confirm it (`CanConfirm = false`).
- **Support access is refused.** A platform person working inside an organization can't use the wizard (`SupportAccessMessage`).
- **Admins see brand imports but can't change them**, in Imports and in Usage (P16-15, P19-11).
- **So the admin's Distributor Sales Records lists only the added distributors.** These are the active, unlocked distributors on Data Sources. KeHE and UNFI are locked because they have their own imports, so on `caboodle_iw` only Threshold is left.
- **The admin app has no Distributor Sales Records screens.** Month and Year, the months in the file, the matching estimate, the replace tick and the job's results (P19d) exist in caboodle.web only. The admin has only the drawer's job counts.

## 3. Which imports need an organization

| Kind | Imports (scope in code) | The organization step |
|---|---|---|
| **A brand's data** | Distributor Sales Records (KeHE, UNFI, other distributors), Brand products, Brand categories, Brand price lists, Promo rules, Monthly report actuals, SPINS item ranking, SPINS stores insight, Category reviews (`ImportTargetScope.Brand`) | **Brands only** |
| **A brokerage's data** | Distributor APL, brokerage category reviews (`ImportTargetScope.Organization`) | **Brokerages only** |
| **Shared across the platform** | Contacts, Retailers, Retailer regions, Distributors, Distributor DCs, Regions, Categories, Banners, Delivery methods, Product specs, Simple promotions (`ImportTargetScope.Platform`) | **None.** The data is shared, or the file names the brand on each row (Simple promotions' Brand column) |

**A Brand company's organization ID is its brand's ID** (`AccessContextService`: `OwnOrganizationIsBrand` and `OrganizationId == brandId`). So for a brand import, picking the organization picks the brand.

## 4. The flow in the admin panel

**New import:**
1. **Import:** one card per import, as now (Distributor Sales Records is one card).
2. **For:** the organizations that fit the import (§3).
   - The list shows active organizations only.
   - It is skipped for shared imports.
   - For an added distributor's sales, the list starts with **"All brands (save the recipe only)"**: today's platform recipe, kept (P20-3).
   - **A brand without the import's own module stays pickable, with a note.** For example: "Distributor Sales Report is off for this brand: its people won't see these rows until it's on." (P20-1)
3. **Distributor** (Distributor Sales Records only):
   - **With a brand picked:** KeHE, UNFI and every active distributor on Data Sources.
   - **With "All brands" picked:** the added distributors. KeHE and UNFI are shown greyed out, with "Pick a brand to import KeHE or UNFI."
4. **File.**

**After the file, it's the brand pages' flow (P19d), now in the admin too:**
- **The recipe:**
  - Month and Year, for the whole file;
  - the file's months as chips;
  - the columns, from the brand's saved recipe when there is one, else matched by name or by Claude.
- **The preview:**
  - the header names the brand ("For Rise & Puff · KeHE · November 2026");
  - the months left out;
  - the matching estimate: rows that will save, rows that will wait, the top unmatched retailers and UPCs;
  - **the replace line.** When rows are already saved for that month, Import waits for the tick "Replace Rise & Puff's November 2026 KeHE data".
- **Confirm:** the Distributor Sales Report upload job runs for that brand, as from the brand's pages. It replaces the month's rows, matches them, and leaves the rest in Unmapped Data.
- **The results:** saved, waiting in Unmapped and refused, with a link to Unmapped Data.

**The lists:**
- **The admin's import list** (Mine and Everyone) gets a **For** column: the organization, or "Platform".
- **The brand's own list** (caboodle.web) shows the import marked **"By the Caboodle team"**.

## 5. The approach (BE)

- **An import for an organization takes that organization's level.**
  - **A brand's:** `Level = Brand`, and `OrganizationID` and `BrandID` are both the brand organization's ID.
  - **A brokerage's:** `Level = Brokerage`, and `OrganizationID` is the brokerage.
  - **A new column marks it as started by the Caboodle team** (`ImportWizardSessions.ByCaboodleTeam`, a bool). It needs a migration, run on `caboodle_iw` only.
- **Only the upload's start names the organization** (`organizationId` with the first chunk). It is checked:
  - the wizard is on, and the import is switched on;
  - the import is one an admin may import for an organization (P20-4);
  - the organization exists, is active, and is the import's kind;
  - the import's own module is not required (P20-1). Whether the brand has it only feeds the dialog's note.
- **Every later step works from the import itself, not from the admin's own scope.**
  - `ImportWizardScope.Of(session)` decides the saved recipes, names, lookups, checks and the handoff.
  - **About 27 places in 13 files** read the caller's `grant.BrandId` or `grant.Scope`. Each is moved to the import's scope, or checked to be right as it is.
- **Who opens and changes these imports:**
  - **Opening:** any platform admin can open an import the Caboodle team made for an organization.
  - **Changing:** only the admin who started it (as P2-4).
- **`GET targets`:**
  - **With no organization:** each switched-on import says what it is for (`for`: platform, brand or brokerage), so the dialog knows the next step.
  - **With `organizationId`:** the imports and choices for that organization, as on its pages: the brand field taken from the brand, and every active distributor.
- **Confirm:** the same handoff as on the brand's pages, with the import's brand. The job runs as the admin, for that brand. P20a's database test checks the Distributor Sales Report job through to the end.
- **Claude** (P20-5):
  - **What applies:** the platform's switch and budget.
  - **What doesn't:** the organization's own AI switch and daily number (P16c). Admins' imports aren't held to them today either.
  - **Usage:** the cost is recorded under the organization, so Usage per organization stays complete.
- **Saved recipes** (P20-6):
  - **A recipe saved in an import for a brand is the brand's.** It is shared within the brand's organization (P16-12), so the brand's next upload reuses it, and so does the Caboodle team's next import for that brand.
  - **"All brands"** keeps today's platform recipe.
- **The lists:**
  - **The admin's list** reads platform imports plus imports for organizations.
  - **The brand's list** reads as today: the brand's own organization and brand. So it includes these imports and shows the mark. Brokerages working in the brand don't see them, as with the brand's own imports today.
- **FE contract:** BE `docs/ImportWizard-FE.md` gets:
  - `organizationId` on the upload's start;
  - `for` and `?organizationId=` on targets;
  - `byCaboodleTeam` and the organization's name on imports.

## 6. Packages

### P20a — Imports for an organization (BE) · size L

- **Migration:** the `ByCaboodleTeam` column.
- **Upload start:** `organizationId`, with its checks.
- **The import's own scope** used by every later step.
- **Opening and changing:** the rules above.
- **Targets:** `for` and `?organizationId=`.
- **Confirm and the handoff** for that brand.
- **Claude and usage:** the platform's switch and budget; the cost recorded under the organization.
- **The lists and the mark.**
- **The FE contract.**
- **Tests:**
  - **Unit tests:** each check refused with its words; the scope taken from the import; the lists for an admin, the brand's own people and a brokerage working in the brand.
  - **The database test on `caboodle_iw`:** a Distributor Sales Records import for a test brand through the real Distributor Sales Report job, with the same counts as the brand's own import of the same file.

### P20b — The admin screens (caboodle.admin) · size L

- **New import:**
  - the **For** step (`OrganizationSelect` with its type filter);
  - "All brands (save the recipe only)";
  - the module note;
  - the **Distributor** step, KeHE and UNFI greyed under "All brands".
- **P19d's Distributor Sales Records screens, ported from caboodle.web:**
  - Month and Year in the recipe, with the month chips;
  - the preview's months, matching estimate and replace tick, the header naming the brand;
  - the results with the Unmapped Data link.
- **The list:**
  - the **For** column, and an organization filter on Everyone;
  - the import's page names the organization.

### P20c — The brand's side (caboodle.web) · size S

- **"By the Caboodle team"** on the brand's list and on the import's page.
- **Read only there:** only the one who started an import changes it.

### P20d — Browser run · $0

- **Setup and clean-up scripts,** as P19d's (`iw-p19d-setup.ps1` and `iw-p19d-cleanup.ps1`):
  - **Switched on:** the wizard and Distributor Sales Records only.
  - **Claude:** off.
- **The run:**
  1. An admin imports a synthetic KeHE file for a test brand. The replace tick is checked by importing a second time.
  2. The brand's own account sees the import marked.
  3. A brokerage working in the brand doesn't see it.
- **Afterwards:** the setup is undone (the owner's rule, as in P19d).

**Order:** P20a → P20b → P20c → P20d, one small commit each.

## 7. Decisions (recommendation first)

- **P20-1 The brand's own switches don't apply.**
  - An admin can import for any active organization of the import's kind, as long as the wizard and that import are on.
  - The brand's Import Wizard module, "Brands can import" and the imports opened to brands control what the brand's own people can do, not the Caboodle team.
  - The import's own module (Distributor Sales Report) isn't required either. A brand without it gets the dialog's note, so loading history before the module is switched on stays possible.
  - *Agreed in chat, 2026-12-07.*
- **P20-2 The brand sees these imports.**
  - They are in the brand's own list, marked "By the Caboodle team", and read only for the brand's people.
  - Brokerages working in the brand don't see them, as with the brand's own imports today.
  - *Agreed in chat.*
- **P20-3 "All brands (save the recipe only)" stays** for added distributors (CS-1276), as the first entry under For. *Agreed in chat.*
- **P20-4 The For step is built for all three kinds, but only Distributor Sales Records is switched on for now.**
  - The wizard stays paused for the rest (IW-D65).
  - A list in code says which imports an admin may import for an organization; it has one entry for now.
  - *Agreed in chat.*
- **P20-5 Claude:** the platform's switch and budget apply; the organization's AI switch and daily number don't. The cost is recorded under the organization.
- **P20-6 Saved recipes:** a recipe saved in an import for a brand belongs to the brand.
- **P20-7 Opening and changing:** any platform admin can open these imports; only the one who started an import changes it.
- **P20-8 Where it's built:**
  - on the CS-1276 branch, in the `*-distributor-sources` worktrees, on `caboodle_iw`;
  - after that day's uncommitted CS-1276 follow-up is committed there.
- **P20-9 What this changes:**
  - P19-11 ("platform admins see these imports but can't confirm them") and P16-15, for imports the Caboodle team starts for an organization.
  - Imports a brand starts itself stay read only for admins.

## 8. Risks

- **The wrong brand's month gets replaced.** The job hard-deletes brand × month × provider.
  - **The guard:** the brand is named in the For step, in the preview's header and in the replace tick.
- **A step still reads the admin's own scope.** It would then look up the platform's recipes and names instead of the brand's.
  - **The guard:** every one of the 27 reads is listed in P20a and tested from an import for a brand.
- **The job runs as the admin.** A check in the Distributor Sales Report job that expects a brand member would refuse.
  - **The guard:** P20a's database test runs the real job.
- **Other brand imports rebuild access inside their job.** P16d's request-importer job sets the user, organization and brand, then checks the wizard's rule again.
  - **Not a risk for P20:** Distributor Sales Records doesn't use that job.
  - **When it matters:** those imports must accept an admin's import for an organization before they are switched on for it (P20-4).

## 9. Not in P20

- Support access to the wizard on a brand's pages: still refused.
- An admin importing the other brand imports or a brokerage's imports for an organization: built behind P20-4's list, switched off.
- Any change to what a brand's own people can do.
- Data Sources and the matching: unchanged.

## 10. As built (2026-12-07 and 08)

**P20a, BE** (`8c0a40294`; then `ac17e1e81` and `676141e12` for the admin screens):
- **The column is `ByCaboodleTeam`**, migration `20261207173334_AddImportWizardByCaboodleTeam`, applied on `caboodle_iw` (and checked down and up again).
- **The import's scope, in one place.** The access grant carries the organization (`ForOrganizationId`). A platform admin's grant for an organization works at its level, on its brand. Every step after the upload loads the import and works with `grant.For(session)`: 17 requests, one line each. The plan's "27 reads in 13 files" stay as they were, since they read the grant.
- **The checks at upload** (`organizationId` on the first piece), with their words in BE `docs/ImportWizard-FE.md`:
  - only a platform admin;
  - an organization that exists, is active and, for a Brand company, has its brand;
  - an import in P20-4's list (Distributor Sales Records only), made for that kind of organization;
  - the wizard and the import switched on, and the admin's own permission.
- **Who sees it:** every platform admin. The brand's own people see it on the brand's pages, read only. A brokerage working in the brand doesn't see it.
- **Claude:** the organization's AI switch and daily number leave these imports out. That covers the gate's count and also the admin view's "AI imports today", which the plan didn't name.
- **`GET targets`** marks each import with `for`, `forOrganizations`, `needsOrganization` and `organizationModuleOff`. With `?organizationId=` it is that organization's list.
- **Added for the admin screens:**
  - `GET sessions?organizationId=`, the team's imports for one organization;
  - `forOrganizationId` on imports. The import's page needs it to load the brand's list: on the platform's own list, another distributor's import can't be confirmed (recipe only).
- **Not as planned: the database test.** It doesn't run the real Distributor Sales Report job, for P19a's reason: its save step adds retailer aliases, store links and suggestions a test can't undo on a shared database.
  - **What the test checks instead:** the new queries on the real tables (the organization, its modules, the AI counts) and the lists' filter, all rolled back.
  - **Why the admin can run the job:** the job checks only the job's own module and brand, not who the person is. So an admin's import runs as a brand's does.
  - **What covers the job itself:** the P20d browser run.
- **Tests:** the wizard's unit tests, 1,216 green, 15 of them new. The 5 wizard database tests are green on `caboodle_iw`. No new build warnings.

**P20b, caboodle.admin** (`f8ce956`):
- **New import:** the import, then **For**, then **Distributor**, then the file.
  - **For** offers "A brand" (the organization picker, brands only) or "All brands (save the recipe only)". All brands is offered only when another distributor is listed.
  - **Not as planned:** a choice above the picker, not a first entry inside it. The shared picker takes no extra entries.
  - **Under "All brands":** KeHE and UNFI are greyed, with "Pick a brand to import KeHE or UNFI."
  - **The module note:** "Distributor Sales Report is off for this brand: its people won't see these rows until it's on."
  - **A refusal:** shown in place of the distributor, for example a brand without its brand row.
- **P19d's screens, ported from caboodle.web:**
  - Month and Year for the whole file, and the month chips;
  - the preview's panel: "For Rise & Puff · KeHE · November 2026", the months left out, the matching estimate;
  - the replace tick, with the brand named: "Replace Rise & Puff's November 2026 KeHE data";
  - the results: saved, waiting in Unmapped, refused, and an Unmapped data link.
  - **Left out:** web's link to the brand's products. The admin has no brand pages.
- **The lists:**
  - the home list's **For** column (the organization, or "Platform") and an organization filter. The filter works on Mine as well as Everyone.
  - Usage & settings → Imports marks "By the Caboodle team".
  - The import's page says "For Rise & Puff".
- **Checks:** `tsc` and ESLint clean. The admin has no wizard tests.

**P20c, caboodle.web** (`8d867703`):
- "By the Caboodle team" on the brand's list and on the import's page.
- The page is read only there already, since only the one who started an import changes it.
- **Checks:** jest 44 green (2 new), `tsc` clean outside the tests (the 2,537 existing test-file errors are unchanged).

**P20d, the browser run: prepared, not run.**
- **Why not run:** this session had no browser tools, and the run needs the owner signed in, as P19d did.
- **The scripts,** in the session scratchpad (`C:\Users\User\AppData\Local\Temp\claude\s\404136510148\scratchpad`):
  - `iw-p20d-check.ps1`: read only. The brand, its modules, its KeHE months, the switches, and the team's imports.
  - `iw-p20d-file.ps1`: read only. Writes the same synthetic KeHE file as P19d's, 345 rows: 325 for November 2026 (15 with an unknown retailer, 10 with UPCs outside the catalog) and 20 for October. It is written already: `KeHE POD Nov 2026 - P20d.csv`.
  - `iw-p20d-setup.ps1 -Brand c45d8e72-451d-4008-bcd6-f536e7a53ed9` (Rise & Puff) **writes**. It records three values of the settings row and sets them for the run: Claude off ($0), brands can import, Distributor Sales Records open to brands. It adds the brand's Import Wizard module when the brand hasn't it.
  - `iw-p20d-cleanup.ps1` puts those back.
- **Before the run (`caboodle_iw`, 2026-12-08):**
  - **The settings row** the CS-1276 run left: the wizard on, Distributor Sales Records on, Claude **on**, brands can't import.
  - **Rise & Puff** is active and has its Distributor Sales Report module. It still holds P19d's November 2026 KeHE rows: 297 records and 28 waiting. So the first import already shows the replace tick.
- **The run:**
  1. **The admin import:** admin@caboodle.com picks Distributor Sales Records → A brand → Rise & Puff → KeHE → the file. Then November 2026, the preview, the tick, and Import. P19d's numbers say about 297 will save and 28 will wait.
  2. **The database:** November should hold 297 records and 28 waiting rows, not double.
  3. **Again:** a second import replaces the first.
  4. **The brand's own account:** a member of Rise & Puff sees both imports marked "By the Caboodle team", read only.
  5. **A brokerage working in the brand** (heather@caboodleservices.com, as in P19d) doesn't see them.
  6. **The admin lists:** the For column and the filter, and Usage & settings → Imports.
  7. **Afterwards:** the cleanup.
