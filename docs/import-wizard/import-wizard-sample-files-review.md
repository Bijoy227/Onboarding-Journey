# Import Wizard — Sample Files Review

**Date:** 2026-11-22 · **Files:** the owner's five real files in `docs/import-wizard/Sample Files/`. They are kept out of git by a local-only ignore rule (`.git/info/exclude`); never commit them (Q53).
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
