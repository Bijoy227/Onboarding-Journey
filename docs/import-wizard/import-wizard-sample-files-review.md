# Import Wizard — Sample Files Review

**Date:** 2026-11-22, updated 2026-11-23 · **Files:** the owner's real files in `docs/import-wizard/Sample Files/` (five, and a sixth on 2026-11-23). They are kept out of git by a local-only ignore rule (`.git/info/exclude`); never commit them (Q53).
**Method:**
- read locally only; nothing was sent to any AI service;
- a structural look with Python `openpyxl` (merges, hidden rows, formulas, tables);
- our own reader, ExcelDataReader as built in P2a, through the opt-in test `ImportWizardSampleFilesTests` (`IMPORT_WIZARD_SAMPLES`).

This document describes structure only: no names, emails, phone numbers or credentials from the files.

**Decisions taken from it:** IW-D18–IW-D23 (see [the decisions log](import-wizard-decisions.md#decisions-log)).

---

## 1. Our reader on the samples

All five files passed the type check and read within the limits: 52 sheets in about 0.4 s, with no refusals. Hidden sheets were flagged correctly and merged ranges were read.

## 2. File by file

| File | Shape | Can the wizard extract it? |
|---|---|---|
| **JSC Clients and Contact Info** | One sheet. A note in row 1 (merged), the header in row 2, one row per brand (26). Main contact in normal columns. **Team members stacked inside single cells, one per line**, across separate Name / Title / Email / Phone cells that line up by position. Some values are "n/a" / "N/A"; one brand's lines don't line up. A font colour carries meaning ("red name = cc on all emails") | **Yes, for Contacts**, with two new operations: (1) split stacked cells into one row per line, checking that the lines line up, and (2) turn the "main contact" and "team" column groups into rows. Also: "n/a" as blank, and splitting full names. Rows whose lines don't line up are flagged, never guessed. Font colour isn't read, so the "cc" meaning is lost (Contacts has no such field) |
| **Onboarding Docs Checklist** (2 files, same template) | **Five sheets, five different things:** a to-do checklist; a "Brand Contact Sheet" holding **plaintext distributor and data-provider credentials** and kit pricing; broker users (role, first, last, email, region); a **Product Spec Sheet** (Caboodle's own ProductSpec template, `[*]` markers, header in row 4 under title rows); and a **Distributor price list** (header in row 4, one price column per distributor and region, dates like `06.23.2026`, "-" for none) | **Product Spec Sheet: yes.** Title rows are skipped; UPCs written with dashes need cleaning. **Price list: yes, with work:** the price columns become rows and each header splits into distributor + region; the date format is explicit; "-" means blank. **Broker users: no importer** (they're IAM users). **Credentials: never imported and never sent to AI.** **Checklist: not data** |
| **Brand Item Location** (KeHE report) | **The same table three times:** the original report (title and timestamp rows, header in row 6, columns spread across merged cells), a cleaned copy (header in row 1, merged cells, one hidden row and column), and an **Excel table with 25 of 29 rows hidden by a filter**. Plus a notes summary sheet with a "Grand Total" row | The data is extractable once the user picks a sheet, and P2b must warn about filtered rows. **Skipped for now** (IW-D23): there's no decided Caboodle target for KeHE item × DC data |
| **Promo performance report** (one brand; added 2026-11-23 as an example of the shapes to expect, **not a target**) | **9 sheets (3 hidden):** a dashboard; per-item and per-banner summaries (title rows, header in row 4, every value a formula); weekly store data (header in row 1, 17 columns, 43,599 rows of which a filter hides 43,527); a banner list; a notes sheet; hidden working sheets, one of them **1,282 columns wide** | Syndicated sales data, so no Caboodle import (DSR comes through CS-1276). **It showed a gap:** the reader refused the whole file because of the hidden wide sheet. Fixed in PR2a (PR2-24): a sheet over a limit is left out with a note. The opt-in test checks its shapes (PR2-26) |
| **2026 Client Promotions** | **41 sheets, one per brand (13 hidden), each a calendar form.** 468 blocks, each one a distributor ("KeHE National OI") or a retailer. Each block has months across 12 columns and labelled rows below: Deal, Submission status / date / by, Dates running, deadlines, fees. **1,078 filled Deal cells** across 33 brands, from short codes ("15% OI", "20% Scan", "50% MCB BOGO", "15% OI + $0.15 scan") to narratives with dates, prices and notes in one cell | **Not with the v1 recipe.** It's a phase-2 target (IW-D22); see §3 |

## 3. Promotions in detail

**What Caboodle needs (simple, brand-approved promotion, `TradeSpend/SimplePromo`):**
- A name and a plan year, plus rows.
- Each row is a retailer + banner + category + product that **must be on the brand's APL**.
- Each month on a row holds at most one event: name and dates, start and end, OI %, MCB, scan $, TPR $, ad/TPR fees, comments.
- It is validated by `SimplePromotionGridValidator` (APL check, one event per month, a name when values are typed).

**Gaps between the file and that model:**

| # | Gap | What it takes |
|---|---|---|
| 1 | **Layout:** repeated labelled blocks with months as columns, not a table | A second layout family in the recipe: find blocks by an anchor label, flip each block (months into rows), take the retailer or distributor from the block title |
| 2 | **Free-text deals** | A rule-based parser for common patterns (`n% OI`, `$n scan`, `n% MCB`, `TPR $n`, `(m/d–m/d)`), with AI suggestions for the rest. Every parsed value is shown for review (a "needs review" count), never imported silently |
| 3 | **No banner or product in the file:** the calendar is per retailer, the model is per APL line | **Business rules from the owner**, e.g. a retailer's deal applies to all of the brand's APL lines at that retailer, and how a "KeHE National OI" deal reaches retailers |
| 4 | **No importer, and names instead of IDs** | A writer that saves through the existing simple-promotion create path and its validation, plus matching retailer names (some with notes appended) to CRM retailers, with confirmation |

## 4. What changed in the design (IW-D18–IW-D21)

1. **Typed records at the centre, not CSV (IW-D18).**
   - The recipe engine (P3) outputs records keyed by target field, with each row's outcome.
   - **Writers** save them: CSV template → existing importer (v1, Contacts); domain command (e.g. simple promotions); canonical rows (CS-1276).
2. **More recipe operations, taken from the samples (IW-D19):**
   - split stacked cells into rows, checking the lines line up;
   - column groups to rows;
   - columns to rows with the header split into values (distributor + region);
   - UPC and phone cleanup (dashes, prefixes such as "Cell:");
   - blank markers ("n/a", "N/A", "-").
3. **The P2b detector knows its limits (IW-D20):**
   - it flags hidden and filtered rows and hidden columns;
   - it says "this looks like a form or calendar, not a table" instead of guessing a header;
   - when several sheets hold tables, it asks the user to choose.
4. **Less reaches Claude (IW-D21, tightens IW-D7):**
   - only the chosen table goes to the sandbox, never the whole workbook;
   - columns that look like credentials are blanked out first;
   - credentials can never be an import target.

**Later, not v1:** a name → ID matching step (reusing DataHub's entity-resolution aliases); a "packet" mode where one workbook feeds several targets; form/calendar layouts (with promotions).

## 5. Promotion import rules (PR0, IW-D28)

Agreed with the owner on 2026-11-23, all as recommended. They drive PR1 (reading the blocks), PR2 (reading the deals, matching names) and PR3 (saving through the existing create path).

### What Caboodle holds

- **A simple promotion** has a title (unique per brand), a plan year and lines. Each new promotion counts against the brand's promotion limit.
- **A line** is retailer + banner + product, and it must be on the brand's approved product list (APL): the brand's products carried at that banner (`BannerSKUs`), at banners linked to one of the brand's distributors (`DistributorBanners`). The category comes from the product.
- **Events on a line:**
  - at most one event per month per line, with a name;
  - optional start and end dates, defaulting to the whole month; the start must fall in its month and the end in the plan year;
  - no overlaps on a line.
- **What an event holds:**

  | Value | Meaning |
  |---|---|
  | OI | % of case cost |
  | MCB | % of book cost (case cost × 1.45) |
  | Scan | $ per unit |
  | TPR | $, the promoted shelf price per unit |
  | Ad/TPR fees | A flat $ fee |
  | Comments | Free text |

  An EDLP line carries one everyday allowance instead.
- New events are saved as "not submitted to the retailer".

### What the owner's file holds (structure only)

- **Sheets:** 41, one per brand; 11 hidden.
- **Blocks:** about 470, each with the labels Month, Deal, Submission Status, Submission Date, Submitted By and Notes. Some also have Deadline Dates, TPR/Ad Fees, Slotting Fees and Dates Running.
- **Block titles:** about 100 name a distributor (KeHE 53, UNFI 48); the rest are retailers.
- **About 1,100 deals:**

  | Kind of deal | Share |
  |---|---|
  | Plain codes ("15% OI", "15% OI + $0.15 scan") | 31% |
  | A known term with other text | 30% |
  | No known term | 38% |

- **Status cells:** Approved 798, Submitted 92, Pending 13, others few.

### The rules

| # | Rule |
|---|---|
| PR0-1 | A **retailer block's** deal goes on every APL line of the brand at that retailer (all its banners × the brand's products there). The preview shows how many lines each block becomes; a retailer with no APL lines is listed, not imported |
| PR0-2 | A block title is matched to **banners first, then retailers**; notes are trimmed; ambiguous or unmatched titles are asked (L11) |
| PR0-3 | A **distributor block** ("KeHE National OI") goes on every APL line whose banner that distributor serves in that month, in a **separate promotion** per brand (a line takes one event per month within a promotion) |
| PR0-4 | Per brand sheet: "2026 promotions (imported)" and "2026 distributor promotions (imported)", renamable at review |
| PR0-5 | A sheet's brand comes from its name, matched like the importer matches names; unmatched sheets are picked or skipped |
| PR0-6 | Hidden sheets are skipped by default, with a switch |
| PR0-7 | The plan year is asked at upload, filled in from the file name |
| PR0-8 | One session for the whole workbook; the preview counts per brand; confirm creates each brand's promotions through the existing path |
| PR0-9 | Created once; importing the same brand and year again is refused ("already imported as …"); updates later |
| PR0-10 | Event dates: the deal's own date range, then the block's "Dates running", then the whole month |
| PR0-11 | Event name: the deal text, shortened; the full text in Comments |
| PR0-12 | Read: "n% OI" → OI, "n% MCB" → MCB, "$n scan" → Scan, "TPR $n" → TPR, the TPR/Ad fees row → Ad/TPR fees. Needing review: "% scan", "$ OI", BOGO, EDLP |
| PR0-13 | Deals that don't parse are listed as "needs review" with their text; never guessed, never imported. The user can type the values; Claude suggests with P6 |
| PR0-14 | Slotting fees and deadline dates go into Comments |
| PR0-15 | Approved and Accepted are imported by default; Submitted and Pending behind a switch; Denied never |
| PR0-16 | Status, date and submitter go into Comments; "submitted to the retailer" is left for later |
| PR0-17 | PR1–PR3 come next, before P5 |

### What PR2a reads on the owner's file (2026-11-23, IW-D30)

Counts only, from the opt-in test `ThePromotionsSampleDealsAreReadOrHeld`:

- **Layout:** titles are two rows above the "Deal" row (not in the month row); column A of the title row says Retailer or Distributor.
- **Records:** 853 deals; 7 blocks without a title and 1 month twice were rejected.
- **Read: 315 (37 %).** OI 149, MCB 57, OI + MCB 34, scan 20, TPR 11, the rest mixes with fees.
- **Held: 538.**

  | Reason | Deals |
  |---|---|
  | A number left unread (free text with figures) | 258 |
  | "% TPR" | 42 |
  | EDLP | 42 |
  | "% scan" | 30 |
  | Dates starting outside their month | 29 |
  | A value given twice | 21 |
  | No value | 21 |
  | Fees row not read, display fees, two amounts | 32 |
  | A multi-buy price not in whole cents | 15 |
  | A term without a value | 14 |
  | BOGO | 9 |
  | Two date ranges | 9 |
  | "$ OI" | 8 |
  | Dates Running not read, or one date | 6 |
  | A month header that may change the deal | 2 |

- **Status:** 668 imported by default, 184 behind the switch, 1 never; 277 deals are both read and imported by default.

### What PR2b plans from it on `caboodle_iw` (2026-11-23, IW-D31)

Counts only, from the opt-in test `ImportWizardPromotionsSampleTests` (read only). `caboodle_iw` is a copy of dev data, so many of the file's names aren't there:

- **Sheet brands:** 25 names; 14 matched, 11 asked.
- **Titles:** matched by name 40, by distributor 13, by a DataHub retailer alias 11, with a note trimmed 4; 48 asked; 20 name an account with no APL lines for the brand.
- **Deals:** 552 waiting for an answer, 125 held, 97 planned, 75 with no APL lines, 4 not imported by status.
- **Plan:** 18 promotions for 10 brands, 6,334 lines, 16,161 events.

### What PR3a's save checks say about that plan on `caboodle_iw` (2026-11-23, IW-D32)

Read only, from the same opt-in test (no limits set, nothing saved): all 18 promotions would pass the checks the confirm runs (Approved Promotions on for all 10 brands, names free, nothing imported before, the Simple Entries grid's checks on fresh APL data). No brand refused.

### What answers for single deals do to it (PR3b, 2026-11-23, IW-D33)

Read only, counts only, same test:

- **The 125 held deals left out:** all 125 become LeftOut; nothing else moves.
- **The same deals typed as 1 % OI for the whole month:** 113 become Planned and 12 NotImported (their status); none stays held and none clashes. The plan grows from 16,161 to 18,386 events.
- No answer points at a place with no deal or with two deals.
- **The deals list:** the file holds all 853 deals; 125 are held.

### Saved-recipe signatures (P5b, 2026-11-23, IW-D35)

Read only, counts only: a recipe made from what the detector found gives each of the 6 files a signature, the same when the file is read again. The two Onboarding Docs Checklist files (one template) share one, so a recipe saved for one is found for the other; the other four files each have their own.

### What the AI prompt would carry (P6b, 2026-11-23, IW-D37)

Read only, counts only, **nothing sent**: each file taken as a Contacts import.

- **A table the prompt could carry:** 5 of 6 files; 1 of them is a clean table (the only kind sent at upload). The other file has no table.
- **Size:** 9 to 29 columns, 0 to 20 sample rows, about 2,400 to 9,700 characters of data.
- **Credentials:** the two checklists each have 3 credential-like columns (their headers carry one of the five words), on another sheet than the one the prompt uses; the other files have none.
- **Name matching:** 0 or 1 column per file maps to a Contacts field by name; these files' headers aren't Contacts' own.
- **One table starts below the stored preview** (first 30 rows), so its prompt would carry headers only (L25).

### What the messy path would send (P7, 2026-11-23, IW-D41)

Read only, counts only, **nothing sent**: each messy file taken as a Contacts import, its suggested sheet read again with up to 200 + 50 rows.

- **Messy files the messy path could take:** 5 of 6.
- **Size:** 8 to 211 rows, 16 to 29 columns, 0 to 60 merged ranges, about 4,400 to 64,000 characters; one file reaches the 60,000-character budget, so its middle rows are left out.
- **Credentials:** no cell with a credential word would be sent; no column on these sheets needed blanking (the checklists' credentials are on another sheet).

### What a run of deal suggestions would send (P6c, 2026-11-23, IW-D39)

Read only, counts only, **nothing sent**, from the planner test on `caboodle_iw`: all 125 held deals have no values read, so a run would send 125 deals in 5 batches of 25, about 4,600–6,600 characters of data each. On Haiku 5.5 that is about $0.01 a run. The 552 deals waiting for a name answer would join once their names are answered.

### Claude on the real files (P10, 2026-11-24, IW-D50)

Counts only, from the opt-in checks `ImportAiRealFileCheckTests` (`iw-live-ai.ps1 -Check RealContacts | RealDeals`). The review workbooks they write hold cell values and stay in `Sample Files\expected`.

- **Which files:** only the contacts file and the promotions calendar have a v1 target. The other four don't (Product Spec and price list sheets, the KeHE report, the promo performance report).
- **The contacts file's route:** the detector calls it a clean table (one sheet, the header in row 2), so the wizard sends it the simple path (Haiku 5.5), with the step-up to the messy path only if its answers fail the checks.
- **Expected:** the P3b hand-written recipe: 24 rows, 22 written, 94 contacts, 8 with a column left blank, 2 rejected.
- **Dry run** (a stand-in Claude, nothing sent): a recipe that maps the main contact's columns, as a person reading only the header would, and has no shape gives 24 contacts of the 94 (22 paired with the expected ones, 15 exactly equal, 72 missing). That is the most a recipe without a shape can give: the team members are stacked in their cells, and Claude's answer can't say so yet.
- **The held deals:** planned against `caboodle_iw`, 853 deals, 125 held, all 125 with no values read, so a run sends them in 5 batches of 25. The review workbook flags the deals to mark: where the two models disagree, plus 20 where they agree.
- **Paid run (2026-11-24, $0.2010 in all):**
  - **Contacts, $0.0618:** all five recipes were the same, from Haiku 5.5 (2), Sonnet 5.5 (2) and the messy path on Sonnet 5.5 (1). Each one placed the table right (header row 2, data from row 3) and mapped the six fields from the main contact's columns, with no shape. That gives 24 contacts of the expected 94: 22 paired, 15 exactly equal, 72 missing. The other 2 rows are ones the hand-written recipe rejects because their stacked lines don't line up.
    - Per field, of 22 pairs: brand 22 equal; first and last name 19 each; title 18; phone 18; email 15. The differences come from cells with more than one person stacked in them, and from emails not lower-cased.
    - Every recipe's notes (1 or 2 of 4–5) mention the stacked or team contacts. Claude sees them but can't express them.
    - No retries and no step-up. Time 3.6–13.3 s on the simple path and 33.8 s on the messy path.
  - **Held deals, $0.1392:** 125 deals in 5 batches per model.
    - Haiku 5.5: values for 33, no values for 70, 2 dropped by the checks, **20 left unanswered**. $0.0117, 13–25 s a batch.
    - Sonnet 5.5: values for 54, no values for 69, 2 dropped, none unanswered. $0.1275, 8–17 s a batch.
    - The models agree on 76 deals (30 with the same values, 46 both with none), disagree on 27, and one or both didn't answer 22.
  - **Your marks:** the review workbook flags 69 deals: every disagreement or unanswered one, plus 20 agreements. Right or wrong is counted once you've marked them.
- **After P10b (Claude writes column groups, IW-D51), paid run 2026-11-24, $0.0741:**
  - **Simple path:** all four recipes wrote the main contact and the stacked team as column groups. Each model's first run gave 90 contacts of 94, its second 94 of 94; 22 rows written, 2 rejected, as the hand-written recipe. Exactly equal: 65 and 70. The rest differ mostly in form: emails not lower-cased (22) and phones not cleaned (2–5).
  - **Messy path:** the one Sonnet call wrote no column groups, so 24 contacts, as before.
- **After P10b.1 (email and phone steps in the rules, IW-D52), paid run 2026-11-24, $0.0772:**
  - **4 of 5 recipes match exactly:** 94 contacts of 94, every value equal to the hand-written recipe's. These are Haiku 5.5 once, Sonnet 5.5 twice, and the messy-path Sonnet call, which wrote the groups this time.
  - **Haiku 5.5's other run:** 90 of 94 (84 exactly equal); the main contact's group wasn't marked stacked.
- **After P10b.2 (groups with the same roles stacked alike, IW-D53), paid run 2026-11-25, $0.0765:**
  - **All 5 recipes match exactly:** 94 contacts of 94, every value equal to the hand-written recipe's: Haiku 5.5 twice, Sonnet 5.5 twice, and the messy-path Sonnet call.
  - **Every recipe has the hand-written recipe's groups:** two groups, both stacked, with phone and title left blank where their lines don't line up. 22 rows written, 8 warned, 2 rejected, as the hand-written recipe.
