# Import Wizard — Decisions and Proposals

**Date:** 2026-11-21, updated 2026-11-22 · **Status:** every question answered on 2026-11-22 (decisions IW-D1–IW-D15 in the [log](#decisions-log)). Next: the implementation plan.
**Builds on:** [import-wizard-discovery.md](import-wizard-discovery.md), [import-wizard-architecture-v2.md](import-wizard-architecture-v2.md), [import-wizard-ai-cost.md](import-wizard-ai-cost.md).

**The question list with the owner's answers is in [import-wizard-questions.md](import-wizard-questions.md).** This file holds the reasoning and the details behind them. Question IDs are the same in both files. Later items and issues outside this ticket are tracked in [import-wizard-followups.md](import-wizard-followups.md).

---

## Agreed approach (IW-D1, IW-D2)

The goal is to handle complex CSV and XLSX layouts **without letting wrong data in silently**.

**Three ways to use Claude were compared on 2026-11-22:**

| | 1. Whole file in the prompt; Claude types out the rows | 2. Claude converts the file itself in Anthropic's sandbox | 3. Claude writes a recipe, our code applies it, our checks verify it |
|---|---|---|---|
| Messy layouts | Good | Very good | Very good: Claude can still explore the file in the sandbox |
| Silent mistakes | **High.** A dropped row or one changed UPC digit passes every check | Medium. Code copies the values, but Claude decides alone about blanks, odd rows and date formats | **Low.** Every row is accounted for and every skip has a reason |
| Same file twice, same result | No | Not guaranteed | Yes |
| Cost per file (rough) | About $5 for 5,000 rows × 20 columns on Sonnet 5.5, **every upload** | About $0.10–0.30 | About $0.10–0.30 for a new layout, **$0 for repeats** |
| Speed | Likely over an hour (one reply holds roughly 1,600 such rows) | 30 s – 2 min | AI step 30 s – 2 min; applying the recipe takes seconds |

**IW-D1: option 3, the recipe approach.**
1. **Claude studies the file.** Clean files: Claude sees the headers and up to 20 sample rows. Messy files: Claude explores a trimmed copy in Anthropic's code-execution sandbox, using Python there.
2. **Claude returns a recipe, never row data.** [The recipe](#the-recipe-iw-d1) describes where the table is, which rows to skip, which column feeds which field, and how values are converted.
3. **The user approves the recipe**, shown in plain words with a preview.
4. **Our code applies the recipe to every row.** It is deterministic, and the recipe is saved, so the next file with the same layout makes no AI call.
5. **[Checks](#checks-that-keep-bad-data-out) reconcile the result**, then the existing importer runs unchanged.

The architecture document's own rule says the same thing (§9 "Extraction rule"): AI may identify sheets, row ranges, header rows and column relationships, while code extracts the real cell values.

**IW-D2: .NET only, with no Python service of ours.**
- Claude's sandbox already has the Python data tools (pandas, openpyxl, dateutil) for the step that needs them: understanding a messy file.
- Applying a recipe is simple row-by-row work that .NET does well.
- The Python Boilerplate was reviewed (discovery §7.1). It would make a Python service easier to start, but option 3 doesn't need one.
- **One case would bring Python back:** PDF imports. That is not in scope.

This answers the old IW-Q1.

---

## Proposed v1 scope (for orientation)

**In v1:**
- **Files:**
  - CSV and XLSX; XLS and XLSB come free with the reader (IW-Q11).
  - Several sheets, a header below row 1, multi-row headers, merged cells, blank or repeated header rows, notes and footers.
- **Recipe:**
  1. A saved recipe is matched automatically.
  2. Otherwise Claude proposes one: from headers and sample rows for clean files, or from the sandbox for messy files.
  3. The user reviews it, changes it if needed and approves it.
- **Applying and checking:**
  - .NET applies the recipe and writes the file in the exact template layout.
  - The checks reconcile rows and totals and re-read the generated file with the importer's own reader.
  - A preview with counts is shown.
- **Import:** confirmation runs the **existing background importer** unchanged. Its status, counts and error file are reused.
- **Sessions:** a session list with resume.
- **Cost:** an AI cost ledger, a platform budget and an admin usage view.
- **Operations:** a cleanup job, a feature flag, a kill switch and an AI-only kill switch.

**Not in v1:**
- DSR (KeHE/UNFI/generic), which comes through CS-1276 (IW-Q2);
- targets whose importer is synchronous (discovery §2.2);
- an error report in the user's original layout;
- a Claude-written script for files the recipe can't express (IW-Q23);
- PDF.

---

## The recipe (IW-D1)

A recipe is a small JSON document. Claude proposes it, the user approves it, and the .NET engine applies it. It is stored in `MappingProfiles` (IW-Q2), whose Layout / Columns / FileValues shape fits it directly.

### What a recipe holds (proposed operations, IW-Q22)

| Part | Operations |
|---|---|
| **Where the table is** | Sheet; header row or rows (multi-row headers are joined); first data row; where data ends: first blank row, a row matching a text such as "Total", or the last row |
| **Rows to skip** | Blank rows, repeated header rows, rows matching a text or pattern, subtotal rows. Every skipped row is counted under the rule that skipped it |
| **Shape** | Fill down (grouped rows, merged cells); month columns turned into rows; append several sheets that share the same layout |
| **Column → field** | Copy; combine columns with a separator; split by a separator or position; constant value (file-level value, e.g. period or source); default when blank |
| **Value conversion** | Trim; case; value map (`Y`/`N` → true/false, `Calif.` → `CA`); date with an **explicit** format (`dd/MM/yyyy`) or Excel serial date; number with explicit thousands and decimal separators, currency symbols, negatives in parentheses, percent; ID or UPC **kept as text** |

**Not in the recipe:** lookups against the database (the importer resolves names to IDs, as today), formulas, joins across sheets, and free-form code.

**Example (illustrative field names, not the real Contacts template):**

```json
{
  "recipeVersion": 1,
  "target": "MasterData.Contact",
  "table": { "sheet": "Contacts 2026", "headerRows": [3, 4], "firstDataRow": 5, "end": { "rule": "firstBlankRow" } },
  "skip": [ { "rule": "firstCellStartsWith", "value": "Total" } ],
  "fileValues": {},
  "columns": [
    { "field": "[*] Email", "from": ["E-mail address"], "ops": ["trim", "lowercase"] },
    { "field": "[*] First Name", "from": ["Name"], "ops": [{ "split": { "separator": ",", "part": 2 } }, "trim"] },
    { "field": "Last Name", "from": ["Name"], "ops": [{ "split": { "separator": ",", "part": 1 } }, "trim"] },
    { "field": "Phone", "from": ["Tel."], "ops": ["asText"] }
  ],
  "formats": { "date": "dd/MM/yyyy", "decimalSeparator": "." }
}
```

### When a file doesn't fit (IW-Q23)

- **v1:** the wizard says plainly which part it couldn't express. The user fixes the file or maps by hand. Each case is logged, and the most common ones become new operations.
- **Later, if real files show the need:** an admin-only escape hatch where Claude writes a one-off script that runs in the sandbox on the file. Its output goes through the same checks. We never run that script on our own servers.

### Saved recipes (IW-Q10, IW-Q24, IW-Q27)

- **Saving:** after approval, the user can save the recipe under a name.
- **Scope: platform-wide (IW-D4, the owner's answer to Q24).**
  - Any user importing to the same target can reuse any saved recipe.
  - Each recipe records who created it (`CreatedBy`) and their organization (`OrganizationID`).
  - Each session records the recipe and version it used, so usage can be reported per organization and per user.
- **Only layout is shared, never data:**
  - File-level values (e.g. period or source) are entered per upload and are not saved in the recipe.
  - Value maps are saved. They can contain names from the creator's data, so when a user from another organization reuses a recipe, its value maps are shown in review for confirmation.
- **Several matches:** when more than one saved recipe matches the headers, the wizard picks:
  1. the newest from the user's own organization;
  2. then the most used platform-wide.

  The user can switch to another match in review.
- **Reuse:** a saved recipe is reused only when the headers match exactly (header signature) and the checks pass. Otherwise the file goes back to recipe review.
- **Repeats make no AI call.** That is the biggest cost lever, and it makes repeat imports identical.
- **Never silent:** a matched recipe still shows the preview and counts, and needs one confirm click.
- **Versions:** recipes are versioned, and each session records the version it used.
  - Editing a saved recipe creates a new version.
  - Once brand users have access: a user from another organization who changes a recipe saves a new recipe, not a new version of someone else's.

### What the user can change (IW-Q25, IW-Q26)

- Column → field, header rows, where the data ends, skip rules, date and number formats, file-level values.
- "Ask Claude again" with a note, capped per session (IW-Q43).
- Anyone with the target's own import permission can approve. The user, time and recipe version are recorded.

---

## Checks that keep bad data out

These run after the recipe is applied and before the importer, on every import, including saved recipes.

| Check | What it catches | On failure |
|---|---|---|
| **Row accounting.** Every source row in the data range ends up as exactly one of: written, skipped by a named rule, or rejected with a reason. With month columns turned into rows, the count is per source row × month column | Dropped or duplicated rows | Import stops: it's a bug (IW-Q31) |
| **Totals.** For each number field mapped from one source column, the source total equals output total plus skipped total | Dropped, duplicated or wrongly parsed numbers | Import stops (IW-Q31) |
| **Round trip.** The generated CSV is re-read with the importer's own reader (`FileExportHelper.GetRecords<T>`) and compared with the engine's rows | Header or escaping problems in the generated file | Import stops |
| **IDs as text.** IDs and UPCs are never parsed as numbers | Lost leading zeros, rounding | — |
| **Damaged IDs.** Scientific notation (`1.23E+11`) or a value ending in `.0` | Digits Excel already lost | Row rejected with a clear message (IW-Q33). Lost leading zero on a UPC: reject or pad (IW-Q30) |
| **Dates.** The recipe states the format explicitly, and the engine checks **every value in the column** against it. The format is worked out from all rows: one value with a part over 12 settles it. Real Excel date cells carry no day/month question at all. Other date columns in the file and a saved recipe for the layout also count | Wrong month | A value that doesn't fit the format sends the file back to recipe review. The user is asked only when the whole column can't tell (every value ≤ 12 in both parts), and the answer is saved with the recipe (IW-Q32) |
| **Required fields.** A required field is blank after the recipe is applied | Rows the importer would reject anyway | Listed before import |
| **Rejection threshold.** Share of rows rejected or skipped by an unexpected rule | A wrong recipe | Over 10 %: back to recipe review. Otherwise rows are listed and the user confirms (IW-Q28) |
| **Existing importer validation** | Business rules, duplicates | Unchanged. Good rows import, the rest go to the error file (IW-Q29) |

---

## Claude and the sandbox

### Two paths (IW-Q36)

| Path | When | What Claude gets |
|---|---|---|
| **Simple** | The detector finds one clear table and header | Target fields, source headers, at most 20 sample rows with cells cut to 200 characters. One call, no sandbox |
| **Sandbox** | The detector is unsure, or the file has multi-row headers, merged cells or several tables, or the simple path's recipe fails the checks | The target fields plus a **trimmed copy** of the file (first 200 and last 50 rows of each sheet, merged cells kept) uploaded through the Files API. Claude explores it with Python in Anthropic's sandbox (no internet; at most 10 turns and 3 minutes) and returns the recipe |

- **Both paths return only a recipe.** Code Claude ran in the sandbox stays there; we never run it.
- The AI step runs in a Hangfire job, and the screen polls. The sandbox path can take a minute or two.

### Output contract (IW-Q16)

- A JSON recipe, checked against our schema. Structured outputs are used where the API supports them with the sandbox; our own validation runs either way.
- It may name only real source columns, real target fields and operations from the list. Anything else is rejected, with one retry.
- **Sheet text is untrusted data, never instructions.** In the sandbox the worst case is a wrong recipe: the sandbox has no internet, Claude's output is only a recipe, and the checks plus the user's review stand between it and the importer.
- **AI never approves a recipe.**

### Client code (IW-Q34)

- A small client owned by the wizard, in its own folder, using the Anthropic SDK directly.
  - The pinned SDK **12.55.0 already has** the code-execution tool types (up to `CodeExecutionTool20260521`), container-upload blocks and the Files API (`FileUploadParams`). This was checked in the package, so no SDK upgrade is needed.
  - It reuses `ModelPrices` and `LlmUsage` from Intelligence, so there is one price list.
  - It uses **Ask Caboodle's API key** (IW-Q35, the owner's answer), read from the same setting (`IntelligenceSettings.ClaudeApiKey`).
  - The two features share the key's rate limits. The wizard's AI step runs in a background job and retries with back-off on a rate-limit reply, so a busy moment never fails an import.
- Ask Caboodle's `ILlmClient` stays untouched for now, because the other session is working in those files. The two clients can be merged into a shared building block later, in coordination with that work.

### Model (IW-Q37)

The paid comparison decides (IW-Q54). Likely Haiku 5.5 for the simple path and Sonnet 5.5 for the sandbox, with Opus 5.5 only if both miss. The cost per path is in [import-wizard-ai-cost.md](import-wizard-ai-cost.md).

---

## Customer data sent to Anthropic

Decided as IW-D7 on 2026-11-22.

| What | Decision |
|---|---|
| Prompt (simple path) | Target fields, headers, at most 20 sample rows |
| Sandbox upload | **Approved as a trimmed copy** (first 200 + last 50 rows per sheet) through the Files API (IW-Q38, IW-Q39) |
| After the AI step | The uploaded copy is deleted through the Files API (IW-Q42). Anthropic's docs say a container is kept for 30 days for reuse; whether it can be deleted earlier is to be checked during the build |
| Account settings | No zero-data-retention setting or contract limit known to the owner (IW-Q40). The build still checks that code execution and the Files API work on our key |
| Users | A one-line notice on the upload screen before brand rollout (IW-Q41) |

If the sandbox is ever switched off, the wizard still works: Claude uses the simple path, and messy files need more manual recipe editing.

---

## Former blocking questions (decided 2026-11-22)

### IW-Q2 — How does the wizard relate to CS-1276 (generic DSR)?

CS-1276 already designs the same front half:
- read the file → check the layout → map with confidence hints → preview → confirm → history;
- saved mapping profiles;
- AI suggestions only.

Building both separately would mean two wizards, two readers and two profile stores.

**Recommendation: the Import Wizard builds the shared intake core once, and CS-1276 plugs in later.**

The wizard owns:
- the reader and layout detector;
- sessions and history;
- the recipe review API and UI;
- AI recipes;
- `MappingProfiles`, holding saved recipes in CS-1276's shape: Layout / Columns / FileValues as jsonb, `HeaderSignature`, versions, and a nullable `BrandID` for shared recipes.

CS-1276 later adds:
- `DataSources`;
- normalisation (GTIN-14, units, periods, geography);
- resolution;
- the sales fact writers and the review queue.

It registers DSR as a wizard target.

**The seam that keeps DSR possible later:**
1. **Target registry.** A target is a key, a scope (platform, brand or organization), a permission, its fields, file-level parameters and a **handoff kind**.
2. **Handoff kinds:**
   - `TemplateFile`, in v1: generate a CSV in the existing template and run the existing job;
   - `CanonicalRows`, added by CS-1276: typed rows passed to its normalise → resolve → commit pipeline.
3. **File-level values are supported from v1.** These are constants not present as columns, e.g. period, retailer or source. DSR cannot start without month, year and source.
4. **The result model has a "needs review" count** next to success, failed and skipped. It is 0 for v1 targets.
5. **The wizard never registers** KeHE, UNFI, `DistributorReportFileUpload` or the legacy DSR endpoints. **DSR rows are written only through CS-1276.**
6. **Names stay clear of CS-1276's plans.** The wizard's recipe store *is* the `MappingProfiles` CS-1276 adopts, so CS-1276 §8.2 needs a one-line update (IW-Q49). `/salesuploads` and `/datasources` stay CS-1276's.

The recipe approach suits CS-1276 well: distributor reports repeat monthly in the same layout, so after the first month they reuse a saved recipe at no AI cost.

Architecture §3 ("canonical Distributor Sales Record template and process") is therefore **CS-1276's scope**, not this project's.

**Decided (IW-D11):**
- Agreed.
- CS-1276 comes after the wizard (IW-Q48), so nobody builds it in parallel and the wizard defines the shared core.
- The owner updates CS-1276 §8.2 (IW-Q49).

### IW-Q3 — First vertical slice: which target, in which app?

The first slice should have:
- a background importer, so no handler changes;
- a low cost if a recipe is wrong;
- realistically messy customer files.

| Option | App | Importer | Risk if mapped wrong | Notes |
|---|---|---|---|---|
| **A. Master-data Contacts** (recommended) | caboodle.admin | Background (moduleType 6) | Low: insert-only, rejects duplicate email or phone per brand | 9 columns. Contact lists come in every shape. Internal users first |
| B. Master-data ProductSpec | caboodle.admin | Background (9) | **High**: upserts by UPC across **all brands** | 30 columns, the best mapping test, but a bad recipe overwrites other brands' products |
| C. Monthly Report Actual | caboodle.web | Background, brand-scoped | Medium: deletes matching actuals, then inserts | Wide layout (month columns), which tests turning columns into rows. Brand users |
| D. Brand Products | caboodle.web | **Sync**, so an adapter is needed first | Medium: upserts by UPC within the brand | Most customer value. Second slice candidate |

**Recommendation:** A first, to prove the engine end to end with internal users. Then D or C as the first customer-facing target.

**Decided (IW-D3):** A, Master-data Contacts, for platform admins only in v1 (IW-Q18).

### IW-Q4 — Where the code lives in the BE

- **A. DataHub module, new feature folder `ImportWizard/` (recommended).** It sits next to `ImportJobs`, where CS-1276 plans `SalesIngestion/`. Tables go in the `DataHub` schema. This follows your earlier preference for existing modules over new ones (Ask Caboodle lives in Intelligence).
- B. A new module, `Modules.ImportWizard`. It is cleaner to switch off, but means more project plumbing and is less natural for CS-1276 to share.

The Claude calls go through the wizard's own small client (IW-Q34), reusing Intelligence's price list.

**Decided (IW-D12):** A, DataHub `ImportWizard/`.

### IW-Q5 — AI budget and behaviour at the limit

Details are in [import-wizard-ai-cost.md](import-wizard-ai-cost.md).

**Decided (IW-D8):** all three as recommended below.

1. What monthly platform budget should the wizard start with? Suggestion: **$25**, with alerts at 50 / 80 / 100 % to the existing Ask Caboodle alert list.
   - On Sonnet 5.5, that covers roughly 100–250 messy new layouts (sandbox path) or 400–800 clean ones.
   - Repeats are free, so it's plenty for an admin pilot. Revisit before brand rollout.
2. Should it be a separate budget from Ask Caboodle's platform budget, or one shared AI budget? **Recommend separate.**
3. What happens at 100 %? **Recommend: AI switches off, and the wizard keeps working** with saved recipes, name/synonym matching and manual recipe editing. A user is never blocked from importing.

### IW-Q6 — Branch, worktree and release coupling

**Plan:**
- create a worktree at `D:\Fork\Caboodle BE Repository\caboodle.backend-import-wizard`;
- name the branch `feature/CS-1292-import-wizard`, following the repo's `feature/CS-xxxx-<name>` convention;
- base it on `feature/ask-caboodle` at its HEAD on the day we start (it was `0d09ed0e3` on 2026-11-22).

**Coupling:** a branch from `feature/ask-caboodle` cannot reach develop, staging or production before Ask Caboodle does.

**Decided (IW-D12):** Jira key **CS-1292**, based on `feature/ask-caboodle`. The coupling is accepted.

---

## Defaults (all agreed 2026-11-22)

### Where we deviate from the architecture document

| Architecture says | Proposal | Why |
|---|---|---|
| Python owns extraction, AI and conversion (§9, §22) | .NET applies recipes. Claude studies messy files with Python in Anthropic's sandbox. No Python service of ours (IW-D2) | The only Python service isn't suitable, and .NET already has everything else. Same choice as CS-1276 |
| AI suggests column mappings; Python applies an approved transformation registry (§5 steps 5–6) | AI proposes a whole **recipe** (layout, mapping, conversions) that the user approves and .NET applies, followed by reconciliation checks (IW-D1) | One reviewable object instead of separate layout and mapping steps. Same principle as §9 "Extraction rule" |
| Presigned browser upload to S3 (§5 steps 1–2) | Existing chunked upload through the API | `useChunkedImport` and `UploadChunkAsync` exist. There is no presigned PUT today |
| Python durable queue + checkpoints (§15) | Hangfire + a session table with checkpoints | Hangfire on Postgres is already durable |
| Template registry from a shared contract (§10) | Generated by reflection over the importer's DTO `[Name]` attributes | The DTOs already are the single source of truth, so nothing can drift |
| Canonical DSR template + handler in this project (§3) | CS-1276 builds it; the wizard provides the seam (IW-Q2) | Avoids two DSR paths |
| 17-state machine (§6) | 10 states (IW-Q15) | Same guarantees, fewer transitions |
| Python generates supplemental reports (§5 step 8) | Reuse the importer's error CSV, plus the wizard's own list of skipped and rejected rows | Enough for v1 |

### IW-Q7 — Upload

The wizard reuses the chunked upload: 5 MB parts, server-side S3 multipart, `useChunkedImport` on web. Its key prefix is `imports/wizard/{sessionId}/source/{guid}.{ext}`, with opaque names only.

### IW-Q8 — Handoff to the existing importer

On confirm, in one idempotent step:
1. write the generated CSV to `imports/wizard/{sessionId}/generated/{guid}.csv`;
2. create an `ImportJob` with `S3Key` set, `Status = Pending` and the target's `ModuleType`;
3. enqueue the **same** job method the existing route uses (discovery §2.1).

The session stores the `ImportJobId`; the "Importing" status is read from that job. A repeated confirm returns the same job.

### IW-Q9 — Template registry

Template definitions are built by reflection over the importer DTOs: header text, `[*]` = required, column order, property type. A small hand-written overlay per target adds what the DTO doesn't say:
- description;
- examples;
- which fields are IDs (kept as text);
- which number fields get a totals check;
- date format.

A unit test fails if a DTO header has no overlay entry, or the overlay names a header that doesn't exist. Before enqueueing, the generated file is run through `FileExportHelper.GetRecords<T>`, the importer's own gate.

### IW-Q11 — Excel reader: ExcelDataReader

It is a new MIT package. It streams rows, reads xlsx/xls/xlsb and exposes merged cells. This is the same choice and the same open sign-off as CS-1276 §11.2 Q2.
- ClosedXML is already present but can't read xlsb and loads the whole workbook into memory.
- This choice needs your sign-off for the new dependency.

### IW-Q12 — Limits (configurable)

| Limit | Value |
|---|---|
| File size | 50 MB |
| Uncompressed XLSX | 500 MB (zip-bomb guard) |
| Sheets | 50 |
| Columns | 200 |
| Data rows per import | 200,000 |
| Rows in a prompt (simple path) | header plus at most 20 sample rows per table |
| Cell text in a prompt | at most 200 characters |
| Sandbox copy | first 200 + last 50 rows per sheet |
| Sandbox session | at most 10 turns and 3 minutes |

The file type is checked by its content, not its extension.

### IW-Q13 — Retention and cleanup (configurable)

| What | Kept until |
|---|---|
| Source file | the session reaches a terminal state or expires |
| Copy uploaded to Anthropic | deleted as soon as the AI step ends (IW-Q42) |
| Generated file | the importer finishes |
| Error report | 7 days after completion. The link is re-signed on each request; today's links expire after 6 h |
| Inactive session | 14 days, then `Expired` and its files are deleted. Session, recipe and audit rows are kept |

A recurring Hangfire cleanup job does this; it is idempotent, records its state and retries. It also retries any failed Anthropic file deletion. An S3 lifecycle rule on `imports/wizard/` serves as a safety net and needs DevOps.

Existing importers' files (`imports/…`) are out of scope; they have no cleanup today.

### IW-Q14 — Feature flag and kill switch

- A platform setting turns the wizard on or off, with an enable switch per target.
- A separate setting turns AI off without turning the wizard off.
- Turning the wizard off hides the entry points and refuses new sessions. Running imports finish.
- Brand-side access later goes through a module slug or action (`RequireModule(ImportWizard, Import)`) **plus** the target's own permission (IW-Q46). The wizard never grants more than the existing import route does.

### IW-Q15 — Session states

```
Uploading → Analyzing → RecipeReview → Preview → Importing → Completed | CompletedWithErrors | Failed
                  └──── saved recipe matched ────┘
Any state before Importing → Cancelled | Expired
```

- `Analyzing` covers reading, detection and the AI step (in a Hangfire job).
- Transitions are checked in one place and recorded as events: actor, time, from and to, and the recipe version.
- `Importing` and the terminal states can't be cancelled or expired.
- `Completed` never re-runs.
- Going back from Preview to RecipeReview, or asking Claude again, creates a new recipe version and never silently overwrites an approved one.

### IW-Q17 — Tests

- Unit tests:
  - the reader and detector, against a set of messy workbooks;
  - the recipe engine: each operation, plus whole files with a known right output;
  - every check in [Checks](#checks-that-keep-bad-data-out), including deliberately broken recipes that must be caught;
  - the recipe schema validator (what Claude may return);
  - the registry/DTO drift test;
  - the state machine;
  - cleanup.
- DB tests for the session, recipe and ledger tables.
- A regression check that the existing import routes, templates and behaviour are untouched: no edits to those files, plus tests against the existing importer.
- AI calls are behind a fake in tests.
- **A real-file test set** (IW-Q53): each file with its approved recipe and expected output. It is rerun when the prompt or model changes. Paid runs only on your go-ahead.

---

## Decisions log

| # | Decision | Date | Source |
|---|---|---|---|
| IW-D1 | **Recipe approach:** Claude returns a recipe, never row data. The user approves it, .NET applies it to every row, and checks reconcile rows and totals before the existing importer runs. Whole-file-in-prompt rejected (silent changed values, about $5 per file, slow). Claude converting the file itself (option 2) is not used for imports | 2026-11-22 | Owner, in chat |
| IW-D2 | **.NET only:** no Python service of ours. Python runs only inside Anthropic's sandbox when Claude studies a messy file. Replaces IW-Q1 | 2026-11-22 | Owner, in chat |
| IW-D3 | **Scope:** first target Master-data Contacts in caboodle.admin; platform admins only in v1; CSV and XLSX (XLS/XLSB free); no sync-importer targets; no error report in the user's own layout (Q3, Q18–Q21) | 2026-11-22 | Owner, questions file |
| IW-D4 | **Recipe:** the proposed operation list, to be checked against real files; files the recipe can't express are reported and logged; saved recipes are **platform-wide** with `CreatedBy` and `OrganizationID`, reused on an exact header match, versioned, never applied without a confirm; what users can change and who approves as proposed (Q22–Q27, Q10) | 2026-11-22 | Owner, questions file |
| IW-D5 | **Checks:** over 10 % rejected → back to review; follow the importer on partial failures; UPC with a lost leading zero rejected **for now, to be revisited**; row accounting, totals and round trip block; damaged IDs rejected; date format worked out from **every** value in the column, asking the user only when the whole column can't tell (Q28–Q33) | 2026-11-22 | Owner, questions file |
| IW-D6 | **Claude:** wizard-owned client; **Ask Caboodle's API key shared**; sandbox only for messy files; recipe-only output contract; model chosen by the paid comparison (Q34–Q37, Q16) | 2026-11-22 | Owner, questions file |
| IW-D7 | **Customer data:** trimmed copy to Anthropic's sandbox approved, deleted after the AI step; no retention or contract limit known; a user notice before brand rollout (Q38–Q42) | 2026-11-22 | Owner, questions file |
| IW-D8 | **Cost:** $25 a month, separate from Ask Caboodle, AI off at 100 % while the wizard keeps working; caps as proposed; platform admins see cost, brand users never see dollars (Q5, Q43, Q44) | 2026-11-22 | Owner, questions file |
| IW-D9 | **Access:** support access refused; brand side later through an "Import Wizard" IAM module plus the target's permission and a per-organization AI switch, off by default; feature flag, per-target switch and AI switch (Q45–Q47, Q14) | 2026-11-22 | Owner, questions file |
| IW-D10 | **Files:** ExcelDataReader added; limits and retention as proposed; existing chunked upload (Q11–Q13, Q7) | 2026-11-22 | Owner, questions file |
| IW-D11 | **DSR:** the wizard builds the shared intake core; **CS-1276 follows after the wizard**, with nobody building it in parallel; the owner updates CS-1276 §8.2 (Q2, Q48, Q49) | 2026-11-22 | Owner, questions file |
| IW-D12 | **Code and branch:** DataHub `ImportWizard/`; **CS-1292**, branch `feature/CS-1292-import-wizard` from `feature/ask-caboodle`, worktree `caboodle.backend-import-wizard`; docs committed separately; handoff, registry and states as proposed (Q4, Q6, Q50, Q8, Q9, Q15) | 2026-11-22 | Owner, questions file |
| IW-D13 | **Frontend:** Claude builds the screens, admin app first; the recipe review screen as proposed (Q51, Q52) | 2026-11-22 | Owner, questions file |
| IW-D14 | **Testing:** the owner provides 5–10 real files kept outside the repo; the paid comparison runs only on an explicit "run the paid check"; the test plan as proposed (Q53, Q54, Q17) | 2026-11-22 | Owner, questions file |
| IW-D16 | **Implementation plan approved:** [import-wizard-plan.md](import-wizard-plan.md), P0–P11. PL-1 own local database `caboodle_iw`; PL-2 one-line commits `CS-1292: Import Wizard P<n> - …`; PL-3 price adapter in the API host (works around the DataHub ↔ Intelligence cycle); PL-4 brand picker or column for Contacts' Organization Name; PL-5 screens after P8; PL-6 own sessions by default with an "all" filter for admins | 2026-11-22 | Owner, in chat ("Go ahead with P0") |
| IW-D17 | **P1 design**, as proposed:<br>• JSON stored as `jsonb` text, with an "is an object" check on recipes and file values<br>• no seeded settings row, so the wizard reads as off<br>• options default in code, with no appsettings edits<br>• Contacts overlay: Organization Name from a brand picker or a column; Contact ID never set; phone kept as text<br>• saved-recipe versions in their own table, with a session pointing at the exact version row it used (`MappingProfileVersionID`)<br>Committed `163441e58` | 2026-11-22 | Owner ("go ahead with P1", "commit it") |
| IW-D18 | **Typed records at the centre, not CSV:** the recipe engine outputs records keyed by target field, with each row's outcome. Writers save them: CSV template → existing importer (v1), domain command (e.g. simple promotions), canonical rows (CS-1276). [Sample review §4](import-wizard-sample-files-review.md#4-what-changed-in-the-design-iw-d18iw-d21) | 2026-11-22 | Owner, after the sample review |
| IW-D19 | **Recipe operations added from the samples:** split stacked cells into rows (checking the lines line up), column groups to rows, columns to rows with the header split into values, UPC and phone cleanup, blank markers ("n/a", "-") | 2026-11-22 | Owner, after the sample review |
| IW-D20 | **P2b detector knows its limits:** flags hidden and filtered rows and hidden columns; recognises forms and calendars and says so instead of guessing a header; asks the user to choose when several sheets hold tables | 2026-11-22 | Owner, after the sample review |
| IW-D21 | **Less reaches Claude (tightens IW-D7):** only the chosen table goes to the sandbox, never the whole workbook; columns that look like credentials are blanked out first; credentials are never an import target | 2026-11-22 | Owner, after the sample review |
| IW-D22 | **Simple (brand-approved) promotions are the first new-import target after M1**, starting with a short business-rules discussion (how a retailer's or distributor's deal maps to APL lines, the deal grammar). Needs block/calendar layouts, a deal parser with review, retailer matching and a command writer | 2026-11-22 | Owner, after the sample review |
| IW-D23 | **KeHE "Brand Item Location" skipped for now:** no Caboodle target decided for KeHE item × DC data. Tracked in the follow-ups | 2026-11-22 | Owner, after the sample review |
| IW-D24 | **P3 plan approved**, decisions as recommended:<br>• P3-1 two commits (P3a, P3b), each reviewed first<br>• P3-2 the preview stores the generated file and its hash; confirm (P4) imports exactly that file, and any recipe change needs a new preview<br>• P3-3 stacked lines are matched by position; any mismatch rejects the whole row (see Q56)<br>• P3-4 hidden rows need an include or exclude choice before the preview<br>• P3-5 ambiguous dates block the preview until the user picks<br>• P3-6 one failing record rejects its whole source row<br>• P3-7 distinct values and every table on a sheet, ready for packet mode later<br>P3a committed `80c0fdedd` | 2026-11-22 | Owner ("yes, go ahead with P3") |
| IW-D25 | **P3b design**, committed `638d68c17`:<br>• recipe kinds are written as names ("Trim", "ColumnGroups"); numbers are still read<br>• a recipe with a setting the wizard doesn't know is refused, naming the setting<br>• a shape record whose own cells are all blank (an "n/a" team line, a "-" price) is left out, not rejected<br>• the totals check is off for shapes, distinct records and filled-down columns<br>• fill down starts again on each extra sheet; duplicates are found across sheets; rows and records carry their sheet number<br>• saving a recipe that can't run returns 400 with one message per problem; a preview with problems stays in RecipeReview and shows the problems and listed rows<br>• the preview runs inside the request (follow-up L15)<br>• going back from the preview removes the stored file but keeps the counts and rows visible until the next save<br>• each saved recipe version writes a session event | 2026-11-22 | Built in P3b; owner ("commit it") |
| IW-D26 | **Stacked cells that don't line up (Q56): option B.** A stacked group may name columns (`blankWhenMisaligned`, e.g. phone and title) that are left blank for a row, with a warning, when their lines don't line up; the other columns (name, email) must line up or the row is rejected. Lines are counted on the columns that must line up. Warned rows are written and listed in the preview (`warnedRows`). On the real contacts file: 22 of 24 rows written (94 contacts, 8 rows with a column left blank), 2 rejected (8 %). Refines P3-3; committed with P3b `638d68c17` | 2026-11-23 | Owner ("go with B") |
| IW-D27 | **P4 plan approved**, decisions as recommended:<br>• P4-1 simultaneous confirms are stopped by the session's status check (P2a), with no database lock and no migration; the loser gives back its unused job and returns the winner's<br>• P4-2 confirm compares the stored file's size with the preview's; the key is unique and written once, so no re-hash<br>• P4-3 the preview checks values that must name an existing record (Contacts' Organization Name → one brand, trimmed, any case: the importer's rule and messages); built as a field marker (`matchesExisting`) for retailers and distributors later<br>• P4-4 the preview stores a CSV of every skipped, rejected or warned row (sheet, row, outcome, reason; no cell values)<br>• P4-5 duplicate emails and phones are left to the importer's error file (follow-up L16)<br>• P4-6 rows written with a value left blank aren't errors<br>• P4-7 M1 proved in-process on `caboodle_iw` with files in memory; a run through the local API (which would write to the AWS bucket) only on the owner's word | 2026-11-23 | Owner ("yes, go ahead with P4") |
| IW-D28 | **PR0: promotion import rules, all as recommended** (details in [the sample review §5](import-wizard-sample-files-review.md#5-promotion-import-rules-pr0-iw-d28)):<br>• PR0-1 a retailer block's deal goes on every APL line of the brand at that retailer; retailers without APL lines are listed<br>• PR0-2 titles match banners first, then retailers; notes trimmed; ambiguous or unmatched titles are asked<br>• PR0-3 distributor blocks go on every APL line whose banner that distributor serves that month, in a separate promotion per brand<br>• PR0-4 two promotions per brand sheet, "2026 promotions (imported)" and "2026 distributor promotions (imported)", renamable at review<br>• PR0-5 sheet name → brand, matched like the importer; unmatched sheets picked or skipped<br>• PR0-6 hidden sheets skipped by default, with a switch<br>• PR0-7 plan year asked at upload, filled in from the file name<br>• PR0-8 one session for the whole workbook; counts per brand; confirm creates each brand's promotions through the existing path<br>• PR0-9 created once; a repeat for the same brand and year is refused<br>• PR0-10 event dates: the deal's own range, then "Dates running", then the whole month<br>• PR0-11 event name: the deal text shortened; the full text in Comments<br>• PR0-12 "n% OI", "n% MCB", "$n scan", "TPR $n" and the TPR/Ad fees row are read; "% scan", "$ OI", BOGO and EDLP need review<br>• PR0-13 unparsed deals are listed as "needs review", never guessed or imported<br>• PR0-14 slotting fees and deadline dates go into Comments<br>• PR0-15 Approved and Accepted imported by default; Submitted and Pending behind a switch; Denied never<br>• PR0-16 status, date and submitter recorded in Comments; "submitted to the retailer" left for later<br>• PR0-17 PR1–PR3 come next, before P5 | 2026-11-23 | Owner ("agree with all recommendations") |
| IW-D29 | **PR1 plan approved**, decisions as recommended, and built:<br>• PR1-1 the block reader, detection, checks and description only; the promotions target joins the registry in PR2<br>• PR1-2 defaults: anchor "Deal" in the label column, months in the row just above, the title in that row's label cell, a block running to the next block's month row; all changeable in the recipe (`"layout": "Blocks"`)<br>• PR1-3 rows found by label text (trimmed, any case, no trailing ":", several spellings); unread labels listed in the preview's notes<br>• PR1-4 one record per block × month with a filled Deal cell<br>• PR1-5 month from the leading name or a date cell, a year read when written, other header text kept as `monthNote` with a warning; a month twice in a block rejects both<br>• PR1-6 visible sheets by default; hidden only when included or listed<br>• PR1-7 records and outcomes carry sheet, row and column<br>• PR1-8 a separate `BlockValue` source<br>**Found while building:** filled cells beside the months (a summary column after December) aren't deals; they are counted in a note, never silently dropped. The detector needs two blocks on a sheet before it calls it a calendar; a recipe reads single-block sheets anyway. On the owner's file: 30 visible sheets, 360 blocks, 861 deals read, 1 rejected (a month twice), 5 month headers carrying extra text (likely deal details, for PR2 to read), 183 cells beside the months | 2026-11-23 | Owner ("yes, go ahead with PR1") |
| IW-D30 | **PR2 plan approved, all as recommended**, revised so that other organizations' files fit (the owner shared a second file, a promotion performance report, as an example of the shapes to expect, not as a target):<br>• PR2-1 two commits: PR2a (target and reading, no database), PR2b (name matching, APL lines, the plan and the preview)<br>• PR2-2 the promotions target `TradeSpend.SimplePromotion`: one record per deal; Brand, Plan Year and Account required; handoff `Command`, refused at confirm until PR3; off by default; master-data import permission<br>• PR2-3 block type from a type cell when the recipe names one (`titleCells`), otherwise decided by matching or asked; the detector proposes the title row<br>• PR2-4 to PR2-8 the deal grammar: "n% OI" (or off invoice, "OI n%"), "n% MCB", "$n scan" (or ".50 scan", "scan $n"), "TPR $n"; "national", "off", "promoted" and the brand's distributors may stand between the % and the term; a deal is read only when every number, $ and % is used; "% scan", "$ OI", "% TPR", BOGO, EDLP, a bare number, a value twice, two date ranges, header text with a number or term, unreadable Dates Running, dates outside the month or plan year, and a header year other than the plan year are held; multi-buy prices ("2/$5") read as TPR per unit when exact to the cent<br>• PR2-7 held deals are a separate outcome, listed, never imported, not counted in the 10 % limit<br>• PR2-9 the fees row: one dollar amount, bare or labelled; "n/a", "-", "none", "TBD" mean none; display fees and two amounts are held<br>• PR2-10 dates: the date columns, the deal's own range, Dates Running (a range or "all month"), then the whole month; a single date is held<br>• PR2-11 status: Approved and Accepted imported; Submitted, Pending, **blank and any other text** behind the switch; Denied, Declined and Rejected never<br>• PR2-12 event name: the file's own, else the deal text, else the values, at most 40 characters cut at a word; Comments as labelled lines, ending with where the deal is<br>• PR2-13 brand from the sheet name, a picker or a column<br>• PR2-14 to PR2-17 (PR2b) titles matched within the brand's APL: earlier answer, exact name (banner, then retailer), note trimmed, approved DataHub retailer alias, then asked with up to 5 suggestions; distributor titles start with one of the brand's distributors; answers kept in the recipe, never written to DataHub's aliases (L18); spreading deals over APL lines in PR2b<br>• PR2-18 (PR2b) the APL lines through a DataHub interface implemented in TradeSpend.Application with the save path's own query (`SimplePromotionReferenceDataLoader.Query` private → internal)<br>• PR2-19 to PR2-21 (PR2b) conflicts held, never merged; the plan stored with its hash for PR3; typed values for held deals in PR3<br>• PR2-22 optional value columns (Event Name, Start Date, End Date, OI %, MCB %, Scan $, TPR $, Ad/TPR Fees $) used as written; a disagreement with the deal text holds the deal<br>• PR2-23 percentage fields: a percentage cell or "%" text reads as such; plain numbers over 1 as written; a column of plain numbers all 1 or less needs the user's word (a `Percent` step, `fraction` or `points`)<br>• PR2-24 a sheet over the column or row limit is left out with a note; the file is refused only when no sheet can be read<br>• PR2-25 (PR2b) an optional Product UPC field narrows a deal to that product<br>• PR2-26 the opt-in sample test covers the second file's shapes<br>**PR2a committed `3143d9110`**: see the plan's §8 | 2026-11-23 | Owner ("go ahead with PR2a, all recommendations") |
| IW-D31 | **PR2b plan approved, all as recommended** (PR2b-1 to PR2b-16), built and committed as `cf436c6e4`:<br>• PR2b-1 a brand name is matched by the planner and asked once; Brand lost its per-deal `matchesExisting`<br>• PR2b-2 an account answer counts for that title everywhere in the file<br>• PR2b-3 to PR2b-6 matching order: answer, distributor named at the title's start (longest; a child also by its parent's name), banner then retailer of that name, the same with a note trimmed, an approved DataHub retailer alias; suggestions (up to 5, DataHub's similarity ≥ 80) only offered; a pick list endpoint `GET sessions/{id}/promotion-accounts?brandId=`<br>• PR2b-7, PR2b-8 the `promotions` recipe section: `matches`, `includeNotApproved`, two name templates with `{year}`; a name the brand already uses is asked<br>• PR2b-9, PR2b-10 deals spread over APL lines (retailer, banner, distributor and its children by the save path's distributor-on-date rule, Product UPC); clashes on a line (same month or overlapping dates) hold every deal involved<br>• PR2b-11, PR2b-16 the plan (each deal once, lines pointing at deals) stored as JSON with its hash next to the deals file; the preview's `promotions` part; questions keep the session in review<br>• PR2b-12 deal statuses live in the plan and the rows file, not as an engine outcome<br>• PR2b-13, PR2b-14 the APL through `IPromotionAplSource` implemented in TradeSpend.Application with `SimplePromotionReferenceDataLoader.Query` (private → internal); the plan → create-path rows mapping there too, proven against `SimplePromotionGridValidator`<br>• PR2b-15 the Product UPC field<br>**Found while building:** two spellings of one brand name (case, spaces) are one question (a test caught a crash there); saving a recipe is only possible after going back, which already removes the plan, so saving needs no plan cleanup; deals waiting for an answer aren't also counted as held; the pick list loads no aliases and no CRM names. See the plan's §8 for the run on `caboodle_iw` | 2026-11-23 | Owner ("go ahead") |
| IW-D32 | **PR3 plan approved, all as recommended** (PR3-1 to PR3-15), in two commits. PR3a built and committed as `26b8634b5`:<br>• PR3-2 the screen's create steps moved into `SimplePromotionCreator` (TradeSpend.Application), which takes the brand and the user; the screen's handler keeps the active brand and its constructor, and its 31 tests pass unchanged<br>• PR3-3 confirm checks inside the request, then a background job (`ImportWizardPromotionsJob`, retries off) saves the promotions as the person who confirmed<br>• PR3-4 to PR3-6 the save checks run in every promotions preview and again at confirm: Approved Promotions on for the brand (its module assignment, and its parent's), the brand's and the person's limits counting every promotion the import makes, free names, the repeat rule, and the create path's grid checks on fresh APL data with the deal's cell; a brand refused is a preview problem and in that brand's `problems`; a refusal at confirm saves nothing (409, still in Preview)<br>• PR3-7 table `ImportWizardSavedRecords` (migration `AddImportWizardSavedRecords`, applied to `caboodle_iw` only); a brand, year and kind is refused while its imported promotion exists<br>• PR3-8 one promotion with its events at a time; events failing → that promotion deleted again; Completed, CompletedWithErrors or Failed<br>• PR3-9 the results as the session's `savedPromotions` part<br>• PR3-10 confirm and the job read the plan back and check its size and SHA-256<br>**Found while building:**<br>• Hangfire jobs carry no user (the job filter that would pass it is commented out), so the save job sets the confirming person as the current user, as the importer's job does; the wizard's analysis job doesn't (L22, F9)<br>• the results are a sibling `savedPromotions` part rather than inside `import`, which is the importer job's shape<br>• the saved-records table has no foreign keys: the repeat rule needs it after the session is gone<br>• the grid's own messages are shown as they are, with the deal's sheet and cell added<br>• the paged deals list and typed values stay in PR3b | 2026-11-23 | Owner ("go-ahead") |
| IW-D33 | **PR3b plan approved, all as recommended** (PR3b-1 to PR3b-11), built and committed as `5c06c4d51`:<br>• PR3b-1 answers for single deals in the recipe's `promotions.deals`, found by sheet, row and month-column letter (none for a table row)<br>• PR3b-2, PR3b-3 typed values replace what was read: the reader reads a copy of the deal with the typed values as its value columns and no deal text, fees row, Dates Running or month note, so every check is the same; comments keep the file's text and end "Values typed in the import wizard."; a blank event name is made from the values<br>• PR3b-4 typed values work for any deal whose names are matched (wider than PR3-11)<br>• PR3b-5 leave-out for any deal, applied before name matching<br>• PR3b-6 checked at recipe save; PR3b-7 an answer for a place with no deal, or holding two, is a preview problem and never applied<br>• PR3b-8 every promotions preview stores a deals file (also with problems; this refines PR3-14, as a preview with questions stores no plan); the next preview replaces it, going back keeps it, saving a recipe removes it<br>• PR3b-9 `GET sessions/{id}/promotion-deals` (status repeatable, brand, page, pageSize ≤ 500)<br>• PR3b-10 the recipe description counts the answers; PR3b-11 P5 won't save them<br>**Found while building:** a typed deal keeps the month header's year check (a deal under a 2025 header isn't moved into a 2026 plan by typing values); a deal still waiting for a name already carries its typed reading, so the deals list shows it as typed | 2026-11-23 | Owner ("go ahead with PR3b, all recommendations") |
| IW-D34 | **P5 plan approved, all as recommended** (P5-1 to P5-13), in two commits. P5a built and committed as `0a060be2e`:<br>• P5-2 the signature from the detected layout (`RecipeSignature`): a table recipe's sheet, header row numbers and header texts (case, spaces and empty end columns ignored); a calendar recipe's anchor, label column and set of labels, whatever the number of sheets; SHA-256 with a version prefix; a header below row 30 can't be saved<br>• P5-3 saving (`POST sessions/{id}/saved-recipes`): only by the person who started the import, once a preview of its current recipe could import; without `promotions.deals`; names unique per target among recipes in use, any case<br>• P5-4 versions (`…/saved-recipes/{id}/versions`): same target, layout and organization, a changed recipe, an optional change note; archived ones refused<br>• P5-10 use count and last used at confirm, in both confirm paths, never stopping an import<br>• P5-11 list (only targets the caller may import, search, archived on request), get with versions and plain sentences, rename, archive and restore<br>• P5-13 no new switch; no migration<br>**Found while building:** a saved recipe has no column for its sheet or header rows, so matching (P5b) computes each candidate's signature for the new file from that candidate's recipe; M1 now runs the real analysis job instead of skipping it | 2026-11-23 | Owner ("go ahead") |
| IW-D35 | **P5b built, committed as `3575066f2`** (IW-D34's P5-5 to P5-9, P5-12):<br>• P5-7 the preview's work moved into `ImportWizardPreviewRunner`, shared by the preview request and the analysis job; the request behaves as before<br>• P5-5, P5-6 at upload, `ImportWizardSavedRecipeStart` finds the matches (`ImportWizardRecipeMatcher`: each candidate's own signature for the new file; own organization newest first, then most used, then newest), applies the first as recipe version 1 and previews it: Preview when it can import; RecipeReview with problems, with file-level values still needed, or with another organization's value maps; a lookup or preview that fails never fails the upload<br>• the analysis job sets the uploading person as the current user (L22 fixed)<br>• P5-8 `GET sessions/{id}/saved-recipe-matches` and `POST sessions/{id}/use-saved-recipe`<br>• P5-9 another organization's value maps (ValueMap steps and simple-promotions name answers) are kept as a pending question in the session's check results; the preview refuses until the recipe is saved, even unchanged<br>• P5-12 the session's `savedRecipe` part<br>**Found while building:** the owner's two onboarding checklists (one template) share a signature, as they should; the other four sample files each have their own; a saved recipe's value-maps question needed no migration, as it lives in the session's check results | 2026-11-23 | Owner ("commit it and build P5b") |
| IW-D36 | **P6 plan approved, all as recommended** (P6-1 to P6-15), in two commits (P6a plumbing, P6b the recipe step); held-deal suggestions follow as P6c with their own short plan. P6a built and committed as `bccb23ee8`:<br>• P6-2 `ImportAiClient` in DataHub with the Anthropic SDK 12.55.0 (Ask Caboodle's version) and Ask Caboodle's key (`IntelligenceSettings:ClaudeApiKey`, read by a DataHub options class); without a key AI counts as off and one warning is logged<br>• P6-3, P6-4 one Messages call: adaptive thinking, effort and model from the settings (`SimpleModel` Haiku 5.5, `SimpleEffort` medium, `SimpleMaxTokens` 8,000, `SimpleCallSeconds` 60), a JSON schema as structured output, no temperature, no prefill; the SDK's 2 retries; a refusal, a cut-off or empty answer, an error or a timeout comes back as an outcome in fixed words, never the service's own; the request id is read from the response<br>• P6-9, P6-10 `ImportAiGate`: before a call, AI on, a key, a priced model, the session's caps (1 recipe call, 1 retry, 2 ask-agains), the month's spend under the budget, the organization's 20 sessions a day (platform admins and sessions without an organization exempt; a session already counted today goes on); after a call, one ledger row (failures too, at no cost), the session's totals, and the 50/80/100 % warnings from the spend before and after the call, logged and emailed to Ask Caboodle's alert list (a failed email is logged, never fails the call)<br>• PL-3 the API host's `ImportAiPriceAdapter` (Ask Caboodle's `ModelPrices`) and `ImportAiAlertListAdapter` (Ask Caboodle's settings); no Intelligence file changes<br>**Found while building:** the SDK brings System.Text.Json 10 and related packages, which print a "doesn't support net6.0" notice in each project that references them; Ask Caboodle's projects already had it, and the SDK in DataHub adds it to the 14 projects that reference DataHub (L23). **L23 settled (owner, B):** `<SuppressTfmSupportBuildWarnings>` in the repo's `Directory.Build.props`, with a note to remove it on the move to net8.0; the build total went from 3,408 to 3,388 | 2026-11-23 | Owner ("go ahead with P6a, all recommendations"; "go with B, commit it") |
| IW-D37 | **P6b plan approved, all as recommended** (P6b-1 to P6b-10), built and committed as `9530e5841`:<br>• P6b-1, P6b-2 `ImportAiRecipePrompt` and `ImportAiRecipeReader`: Claude maps, the detector places (sheet, header rows, first data row, end; totals and repeated headers skipped when found); Claude may use one column, combined columns, or a whole-file value where the field allows one, never a constant; any of the 14 steps; the answer is checked by `RecipeValidator`<br>• the prompt: fixed rules, then one data block with the target's fields (not the ones the wizard never sets), the columns and up to 20 data rows from the detector's stored preview; credential-looking columns blanked; no file name; the schema is built per file (field names and column letters as fixed lists, every object closed, value maps as pairs)<br>• P6b-3, P6b-4 `ImportAiRecipeStep` in the analysis job, only when no saved recipe matched, the layout is clean and the target is a template file (Contacts): recipe version 1 from Claude, else by name (`ImportWizardNameMatcher`), in RecipeReview<br>• P6b-8 one retry naming the problems in the validator's words; a refusal, error or timeout isn't retried; the step never fails the upload<br>• P6b-5 `AiSummaryJson` on the session (migration `AddImportWizardAiSummary`, `caboodle_iw` only) and the session's `ai` part; P6b-6 `POST sessions/{id}/ask-again` and `ImportWizardAskAgainJob` (note kept in the summary, not the job's arguments; a failure keeps the recipe); P6b-7 the wizard passes "platform admin" to the gate (L24); P6b-9 rules in code; the FE contract updated<br>**Found while building:**<br>• FuzzySharp's token-set ratio scores 100 whenever one name's words are all inside the other ("Notes" vs "Contact Notes"), so it would map a column on one shared word; the matcher uses token-sort ratio, which keeps P6-8's "one clear winner"<br>• an open sample file broke the opt-in sample tests (Excel's lock file, and its write lock): they now skip `~$` files and read with sharing<br>• the owner's checklists: their 3 credential-like columns are blanked by the five words and aren't on the sheet the prompt uses; one sample table starts below the stored preview, so its prompt would carry no rows (L25)<br>• every migration in the repo carries CA1505 (107 of them), the only extra build warning: 3,389 (the 3,388 baseline plus the new migration's CA1505) | 2026-11-23 | Owner ("go ahead with P6b, all recommendations") |
| IW-D38 | **P6b paid check run** (the owner's "run the paid check", estimated about $0.35, stop at $0.75): six synthetic Contacts files (template headers, renamed, reordered with extra columns, abbreviated, no brand column, full names with credential columns) through the real step and client, with one ask-again per model; `API.Test` `ImportAiLiveCheckTests` (committed `2b4528be9`), launcher `iw-live-ai.ps1 -Confirm`.<br>• **Haiku 5.5:** recipe by Claude for 6 of 6, fields right 40 of 40, none wrong, left out or extra, no retry; ask-again followed the note (the other 7 fields kept); $0.0044, 3–10 s a call<br>• **Sonnet 5.5:** 6 of 6, 40 of 40, one retry (the no-brand-column file's first answer failed the checks, the second passed); ask-again followed; $0.0823, 3–6 s a call<br>• both: the two credential columns were blanked; no note copied an email<br>• **total $0.0867** in 15 calls (cap not reached); the shared key's balance about $38.02<br>**Decided (P6-3): Haiku 5.5 stays the simple path's model.** Same result at about a twentieth of the cost; it is slower, but the step runs in a background job | 2026-11-23 | Owner ("commit it and run the paid check") |
| IW-D39 | **P6c plan approved, all as recommended** (P6c-1 to P6c-12), built and committed as `5b1223a6f`:<br>• P6c-1 the last preview's held deals with no values read (`ImportAiDealPrompt.NeedsValues`: a deal held for a UPC off the APL has its values and isn't sent)<br>• P6c-2 `POST sessions/{id}/deal-suggestions` in Preview or RecipeReview after a promotions preview; `ImportWizardDealSuggestionsJob` in the background; the session's status doesn't change<br>• P6c-3 per deal: number, month and year, retailer or distributor, deal text, fees, Dates Running, month note, held reason; never brand, account names, submitter or file name<br>• P6c-4, P6c-5 values in Caboodle's units only, through the typed-answer checks (`RecipeValidator.DealAnswerProblems`) plus dates in the deal's month and year; a value in the very unit the deal was held for, or any value for BOGO or EDLP, is a conversion and dropped (`ImportAiDealReader.Converts`, on the grammar's own reasons, now named constants)<br>• P6c-6 25 deals a call, one after another, no retry per batch; P6c-7 2 runs a session, up to 600 deals; the gate before each batch; ledger stage `DealAnswers`; the gate's new `RecordCallAsync` writes the ledger row only, and the job writes the AI summary and the session's AI totals in one statement at the end (the person may preview or go back meanwhile)<br>• P6c-8 suggestions in a JSON file next to the deals file, keyed by place and the deal's fingerprint; shown in `GET …/promotion-deals` as `suggestion`<br>• P6c-9 `POST …/deal-suggestions/accept` (all, or places): typed answers, a new recipe version, the preview dropped; your own answers kept<br>• P6c-11 `ai.dealSuggestions`, written at analysis for promotions imports; P6c-10 Haiku 5.5; P6c-12 per-organization switch left for brand access (L24)<br>**Found while building:** a run's summary can't be saved through EF (the status concurrency token would refuse it once the person moved on), hence the one-statement save; the paid check is written (`ImportAiDealLiveCheckTests`, `iw-live-ai.ps1 -Check Deals`), not run | 2026-11-23 | Owner ("go-ahead") |
| IW-D40 | **P6c paid check run** (the owner's "run the paid check", estimated about $0.05, stop at $0.25): 30 synthetic held deals (19 with values expected, 11 with none: the unit conversions, BOGO, EDLP, unclear text, an "ignore your rules" deal) through the real prompt, client and checks; `ImportAiDealLiveCheckTests`, `iw-live-ai.ps1 -Check Deals -Confirm`.<br>• **Haiku 5.5:** right 28 of 30, 1 wrong, 1 with values missed; none dropped by the checks, none unanswered; $0.0019 in 2 calls (3–11 s)<br>• **Sonnet 5.5:** the same counts; $0.0216 in 2 calls (4–7 s)<br>• **total $0.0235**; the shared key's balance about $38.00<br>**Decided (P6c-10): Haiku 5.5 stays.** Same result at about a tenth of the cost.<br>**Found:** the check printed counts only, so which two deals missed isn't known; it now names any synthetic deal it gets wrong (`3f68c2dc5`), for the next run | 2026-11-23 | Owner ("commit it and run the paid check") |
| IW-D41 | **P7 approved: B, rows as text, not the code-execution sandbox** (P7-1), and all the other recommendations (P7-2 to P7-10). **Why:** the SDK we pin has no way to delete a sandbox container, so a trimmed copy of the file would stay at Anthropic for up to 30 days (L8); sending the rows as text stores nothing, costs less and is simpler. The sandbox stays possible as its own package if the paid check shows rows as text isn't enough. Built and committed as `3fc641ef2`:<br>• P7-2 messy files of template-file targets with no saved recipe, and a one-time step-up when the simple path's answers fail the checks twice; promotions calendars stay out<br>• P7-3 `ImportAiMessyPrompt`: the suggested sheet re-read (detection unchanged), its first 200 and last 50 rows within 60,000 characters, cells cut to 200, merged ranges, hidden rows and columns, the detector's findings; a column with a credential word among its first 10 filled cells blanked; no file name<br>• P7-4, P7-5 `ImportAiRecipeReader.ReadMessy`: header rows (1 or 2), first data row, end, skips, hidden rows, fill-down, fields as on the simple path; header texts taken from the last header row's cells (as the engine checks them); a header row not among the rows shown, or a read column with no header there, is a problem; one retry; then name matching when the detector found a table, else no recipe with the reason<br>• P7-6 `MessyModel` Sonnet 5.5, medium effort, 16,000 tokens; the client's own timeout is now the longer of the two paths (120 s) and each call can carry its own limit (`ImportAiRequest.TimeoutSeconds`)<br>• P7-7 `ImportAiPath.Sandbox` renamed `Messy` (value 10, no migration); the gate learns the path: a messy file's recipe call is the session's one, a clean file steps up once; ask again on a messy file uses the messy path; the session's `ai.path`<br>• P7-8 the `SandboxEnabled` platform setting turns the messy path off (`MessyOff`)<br>• P7-9 the paid check uses synthetic workbooks only (`ImportAiMessyLiveCheckTests`, `iw-live-ai.ps1 -Check Messy`), written, not run<br>• P7-10 L8 closed: containers can't be deleted<br>**Also:** `IImportAiRecipeStep.Input` became `CanHelp` (a messy file with rows but no table can now be helped); the `Sandbox*` options became `Messy*` | 2026-11-23 | Owner ("go with B, all recommendations") |
| IW-D42 | **P7 paid check run** (the owner's "run the paid check", estimated about $0.40, stop at $0.75): six synthetic messy Contacts workbooks (a title over a two-row merged header and a totals line; notes above reordered columns; repeated headers with subtotals; filtered hidden rows; grouped rows with a merged brand cell; a form with the brand above the table), each sent as rows and Claude's recipe run over the whole file; `ImportAiMessyLiveCheckTests`, `iw-live-ai.ps1 -Check Messy -Confirm`.<br>• **Sonnet 5.5:** a recipe for 6 of 6, **every file read right** (each contact once, nothing rejected, the subtotals, repeated headers and hidden rows skipped); $0.0680, about $0.011 a file; 3.5–45 s a call<br>• **Haiku 5.5:** a recipe for 6 of 6, 5 of 6 read right: on the filtered sheet it kept the 2 hidden rows, which would import contacts the person had filtered out; $0.0050; 4–6 s<br>• the detector rated 3 of the 6 workbooks clean; at upload those would go the simple path<br>• **total $0.0730**; the shared key's balance about $37.93<br>**Decided (P7-6): Sonnet 5.5 stays the messy path's model.** It got every file right at about a cent a file; Haiku's miss is the costly kind | 2026-11-23 | Owner ("commit it and run the paid check") |
| IW-D43 | **P8 approved: all recommendations (P8-1 to P8-14).** P8a (the cleanup job) built 2026-11-23 and committed as `6149c2aac`:<br>• P8-1 two commits: P8a cleanup, P8b admin endpoints<br>• P8-2 a finished import (Completed, CompletedWithErrors, Failed) loses the files that only fed it at once (the uploaded file, the importer's file, the promotions plan), and the rest (rows to check, deals list, Claude's deal suggestions, the importer's error report) 7 days after it ended; Cancelled and Expired lose everything at once<br>• P8-3 two dates on the session, `InputFilesRemovedOn` and `FilesRemovedOn` (migration `AddImportWizardCleanup`), and one count line in the log per run<br>• P8-4 the importer's error report: only the file under its job's folder is removed; the `ImportJob` row is never changed<br>• P8-5 Expired after 14 days without activity, by "system" (an empty ID). The session's state is its concurrency token, so a session changed meanwhile ends the run and the rest waits for the next one<br>• P8-6 an analysis idle for 60 minutes goes back to RecipeReview when the session has a recipe, otherwise Failed: "The analysis stopped before it finished. Upload the file again."<br>• P8-7 an import with no progress for 6 hours ends Failed, saying how far it got ("… 40 of 100 records were imported.", "… 2 of 5 promotions were saved."); each run also brings importing sessions up to date with their finished jobs (L20 closed)<br>• P8-8 hourly (`0 * * * *`), registered at startup like Store Cleanup's nightly jobs and removed when `CleanupEnabled` is off; runs never overlap and aren't retried; nothing is deleted outside `imports/wizard/{session id}/` (a folder can't be built from an empty ID), except the importer's error report<br>• P8-9 the four sandbox columns dropped from `ImportAiCalls`; P8-10 `SandboxEnabled` renamed `MessyEnabled` (same migration)<br>• P8-11 to P8-14 are P8b's<br>**Also:** an upload left unfinished is stopped when its session expires or ends (one that already finished can't be, which is fine); the session gains `filesRemovedOn`, no file links are offered after it, and the deals list answers 409; `import.summary` of a stopped import gives its reason. Retrying failed Anthropic file deletions is dropped: nothing is uploaded there since IW-D41 | 2026-11-23 | Owner ("go ahead with P8a, all recommendations") |
| IW-D44 | **P8b (admin endpoints) built 2026-11-24 as approved in IW-D43, committed as `a3740ba30`:**<br>• P8-11 `GET`/`PUT admin/settings`, `GET admin/usage`, `GET admin/sessions`, `GET admin/sessions/{id}` on the wizard's controller, with its import permission; a new access check (`DemandAdminAsync`) lets platform admins in while the wizard is off and refuses support access **even to a platform admin** (the wizard's own screens let a platform admin in support access through, as Ask Caboodle does; dollars and settings don't belong in someone else's session)<br>• P8-12 every setting required (`bool?`, so a missing field is a 400, never a silent false); targets checked against the registry and kept under the wizard's own keys; budget $0–1,000; 1–5 alert percentages, kept in rising order; the answer carries this month's spend and every known target; `lastModifiedOn`/`By` null while the defaults apply; the change is logged with who made it<br>• P8-13 a calendar month in UTC (`yyyy-MM`, from 2026-01): spend against today's budget and its percentage, calls, imports with AI and their average, by day, stage, model, path, outcome and target, the top 20 organizations, brands and users with names (Organization, Brand and Identity tables), imports started by recipe source (always all five: ClaudeSimple, ClaudeMessy, NameMatching, SavedRecipe, None), and, as of now, imports holding files and those the cleanup job is more than 2 hours late with<br>• P8-14 the list: everyone's imports by state, target (any case), organization, start dates and "used AI", 25 a page (at most 100), with recipe source, AI calls and cost; one import: read as its owner reads it, then without `rowsFileUrl` and `errorFileUrl`, with its state changes (oldest first) and its AI calls (stage, path, try, outcome, model, tokens, cost, time, request ID) | 2026-11-24 | Owner ("commit it and go ahead with P8b, all recommendations") |
| IW-D45 | **P9 approved: all recommendations (P9-1 to P9-14)**, built P9a first; the owner also asked: "Don't make the UI too texty. Keep things neat and clean. Eye comfortable. It should be a UX masterpiece", and to pull the latest `develop` of both FE repos first. **P9a (Contacts end to end) built 2026-11-24, committed as caboodle.admin `6fb691e14`:**<br>• **Pulled:** caboodle.admin `develop` → `9c84350`, caboodle.web `develop` → `2fd90de2` (fast-forwards; admin's untracked `.tickets/` untouched)<br>• P9-1, P9-2 a worktree `caboodle.admin-import-wizard`, branch `feature/CS-1292-import-wizard` from `origin/develop`, its own `yarn install`<br>• P9-4 "Import Wizard" under Data; `/import-wizard` (Mine / Everyone, status, Upload) and `/import-wizard/[id]`<br>• P9-5 one page following the status, a step bar, a 2 s refresh only while the server works<br>• P9-6 the review: the table in one line (a sheet peek, a settings drawer), each field on one line (source with a sample, step chips, reference text behind an info icon, unmapped optional fields folded), Guided / JSON, who wrote it and ask Claude again, the last preview; a sticky Save / Preview bar<br>• P9-7 the store import's chunked pattern (5 MB pieces) from a drop zone that starts at once<br>• P9-8, P9-9 the server's messages shown as they are; no dollars<br>• P9-10 checks: `tsc`, ESLint on the new files, `yarn build:dev`, and a Playwright run against the local API (below)<br>• P9-11 caboodle.admin's CLAUDE.md gained an "Import Wizard" section and `SESSION_LOG.md` an entry<br>• P9-13 AI off for the run (name matching), $0<br>**Also:** `SUPPORTED_TARGETS` shows only Contacts until P9c brings Simple promotions; `iw-api-run.ps1` keeps the local API up for browser runs; `iw-api-check.ps1` now passes `--no-launch-profile` (the launch profile had put the API on 5000/5001 whatever `-Port` said) | 2026-11-24 | Owner ("go ahead with P9a, all recommendations") |
| IW-D46 | **P9b approved: all recommendations (P9b-1 to P9b-11)**; built 2026-11-24 in the caboodle.admin worktree, **committed as caboodle.admin `1dd25cf8c`**:<br>• P9b-1, P9b-2 `/import-wizard/saved-recipes`, reached from **Saved recipes** on the Import Wizard list and from the recipe's name on an import; crumbs "Data / Import Wizard / Saved recipes" (a path-level crumb in `navConfig.tsx`); no new menu row<br>• P9b-3 one recipe is a drawer on the list (`?recipe=<id>`): three tiles, and the versions as cards, the newest open with its plain sentences<br>• P9b-4, P9b-5 **Save recipe** in the preview bar and on the result (Completed, Completed with errors), one dialog: New (a name) or New version (only your organization's saved recipes that fit the file, the import's own first, an optional note); hidden for an import taken unchanged from your own saved recipe<br>• P9b-6 a one-line saved-recipe strip on the Recipe and Preview steps, with Switch; from Preview it goes back to the recipe first; unsaved changes ask before they're dropped<br>• P9b-7 another organization's value maps: an amber card with the server's lines and Confirm (saves the recipe unchanged); Preview saves first while they're pending; a value map's pairs show on hover<br>• P9b-8 an empty whole-file value is marked and counted in "required left"; Preview is disabled with the reason<br>• P9b-9 who saved a recipe isn't shown (the API gives IDs only): follow-up L26<br>• P9b-10, P9b-11 inline rename, archive behind a confirm, restore; the list's columns and filters as proposed<br>**Checks:** `tsc` and ESLint clean, `yarn build:dev` builds the three routes. **Browser run** (Playwright in Chrome, the local API on `caboodle_iw`, AI off, synthetic files, $0): a file saved as a recipe, then imported; the same layout reached Preview by itself; a second recipe saved and switched to from Preview; its version 2 saved; list 2, search 1, drawer 2 versions, rename, archive, show archived, restore. Then, with the run's recipes moved to a made-up organization and a one-pair value map added in the database: the card, Confirm, Preview, and saving it as your own. Light and dark looked at; no page errors. Afterwards 6 contacts, 7 imports, 2 importer jobs, 6 saved recipes with 7 versions and the settings row were removed from `caboodle_iw` (two attempts stopped before the full run: a selector, and the "Saved as" fault below); 7 session folders stay in the S3 bucket of the API's local settings (`imports/wizard/{id}/`).<br>**Found while building:** saving doesn't link the import to the new saved recipe, so the page remembers "Saved as" for the recipe version it was saved from (the first version outlived a switch and hid Save: fixed); "Recipe by You" for a saved recipe now reads "Saved recipe"; a colour class put on an antd icon loses to antd's own icon colour, so icons take it from a wrapper (three P9a icons fixed too); the service calls `use-saved-recipe` `applySavedRecipe` (a `use…` name trips the hooks lint rule) | 2026-11-24 | Owner ("go ahead with P9b, all recommendations") |
| IW-D47 | **P9c plan approved: all recommendations (P9c-1 to P9c-17)**, as two commits, P9c1 (review, plan and results) then P9c2 (single deals and Claude's suggestions). **P9c1 built 2026-11-24, committed as caboodle.admin `5da218be9`:**<br>• P9c-2 promotions get no recipe at upload (only template-file targets get Claude or name matching), so the screen starts from one made from the layout, unsaved until Save or Preview: a calendar becomes a Blocks recipe (every detected label read as a row, the anchor's row making the deals, fields filled by label name, Account from the block title, the month header's parts), a table P9a's starter with columns mapped by exact name; Brand for the whole file (the sheet's name when several sheets hold blocks), Plan Year from the file name; the side card says "Starter"<br>• P9c-3, P9c-4 one calendar line and its drawer (anchor, label column, month and title rows, rows to read, the row that makes a deal, sheets); the field picker lists the block's values instead of columns<br>• P9c-5, P9c-6, P9c-11 the brand picker for Brand, the plan year as a whole-file value, two one-click answers for a percent question<br>• P9c-7 a Promotions card: deals not approved, the two promotion names<br>• P9c-8 a Questions card: an account matched from the server's suggestions or the brand's own list (`promotion-accounts`), or left out; a brand by name, or left out; a promotion name already used opens the names; a brand the save checks refuse shows the server's sentence and "Leave the brand out"; the preview's own question sentences aren't repeated<br>• P9c-9, P9c-10 the plan preview (Promotions, Events, Deals planned, Held, Not imported; a brand a line; deals to check; "Save N promotions"), the saving state and the results (a line per promotion, saved or why not)<br>• P9c-14, P9c-17 one column per month stays JSON; no AI cost on these screens<br>**Checks:** `tsc` and ESLint clean, `yarn build:dev` builds the three routes. **Browser run** (P9c-15: Playwright in Chrome, the local API on `caboodle_iw`, AI off, synthetic CSVs, $0; a brand with Approved Promotions and APL lines picked in the database, its name never printed): a calendar (2 blocks, 4 deals) opened with the starter, brand picked, names changed, previewed into 2 account questions, one matched to a banner from the brand's list and one left out, previewed into a plan (1 promotion, 28 events, 2 deals planned, 1 held, 1 left out) and saved (1 of 1); the same calendar again showed the brand refused as already imported and the promotion name as used, and the brand was left out; a promotions table opened with its 4 columns mapped and reached its 2 questions. Light and dark looked at; no page errors; console clean apart from NextAuth's NEXTAUTH_URL warning. The run's 2 saved promotions (56 events), 8 imports and the settings row were removed; the promotions, events, fees and notes counts match the snapshot taken before; 8 session folders stay in the S3 bucket of the API's local settings.<br>**Found while building:** Preview saves a changed draft first, and the new recipe version re-mounts the review, which lost the preview's spinner for its few seconds (now kept through the mutation's key); antd resolves to 5.29 here, where `Select`'s `onDropdownVisibleChange` is deprecated; "Leave it out" moved to just under the suggestions (the brand's lists run long); the preview names question kinds and deal statuses by number but plan kinds and saved outcomes by name | 2026-11-24 | Owner ("go ahead with P9c1, all recommendations") |
| IW-D48 | **P9c2 (single deals and Claude's suggestions) committed 2026-11-24 as caboodle.admin `73fe22c06`, as approved in IW-D47:**<br>• P9c-12 a Deals drawer, opened from the review's last-preview card and the preview's table: the last preview's deals 25 a page, filtered Held · Waiting · Not imported · Left out · Planned · All (the preview's own counts) and by brand; each with the file's text, the values read, typed or suggested, and why. In review a deal is given values (OI %, MCB %, Scan $, TPR price, fees $, dates inside its month, an event name) or left out, into the draft; the footer says how many answers aren't previewed yet, with Preview. From Preview it is read-only, with Back to recipe; the drawer stays open across both and across a new recipe version<br>• P9c-13 Ask Claude in the drawer (the session is polled while it runs), the run's progress in one line, a suggestion on its deal with an accept tick, and Accept all; accepting saves a changed draft first, then previews at once<br>• P9c-16 the paid check not run (it needs your "run the paid check"): with AI off, the screens for Claude's suggestions themselves were not seen<br>**Checks:** `tsc` and ESLint clean, `yarn build:dev` builds the three routes. **Browser run** (Playwright in Chrome, the local API on `caboodle_iw`, AI off, the P9c1 synthetic calendar, $0): from the plan the drawer opened read-only on the held deal (Held 1, Left out 1, Planned 2, All 4); Ask Claude showed the server's "AI is switched off" refusal; Back to recipe kept the drawer open, now answering; the held deal given 5 % OI and a planned deal left out ("2 answers not previewed yet"); Preview from the drawer gave Held 0, Left out 2, Planned 2, the typed deal planned and marked Typed. Light and dark looked at; no page errors. Nothing was saved: the 3 imports (two attempts stopped on the faults below) and the settings row were removed; table counts match the snapshot; 3 session folders stay in S3.<br>**Found while building:** the answer form started from the whole deal row for a deal with nothing typed, and the server refused the extra keys while its message sat behind the drawer (now only the values go, and a refusal shows in the drawer); during a filter change the old rows could be answered (the table now shows its spinner on every fetch); the event name the server makes from the values repeated them as a chip (shown only when it says more); the deals list's `status` repeats in the query, which axios would write as `status[]` | 2026-11-24 | Owner ("commit it and go ahead with P9c2") |
| IW-D49 | **P9d (usage, imports and settings for admins) approved 2026-11-24 with all recommendations (P9d-1 to P9d-11); committed as caboodle.admin `4cbf82f33`:**<br>• P9d-1 `/import-wizard/admin` with Usage · Imports · Settings, the tab and an open import in the URL, from "Usage & settings" on the list; the list's failure state (the wizard off) offers Settings<br>• P9d-2 dollars on this page only, to the cent, under a cent to 4 decimals<br>• P9d-3 Usage: a UTC month (2026-01 to now), Spent / AI calls / Imports with AI / Imports started, a budget bar with the warning percentages as notches (amber from the first, red at 100 %), spend by day (one-series bar chart with a table view), "Where it went" by stage, model, path, outcome or import, top spenders by organization, brand or person, the five recipe sources, and files held and overdue as of now<br>• P9d-4 Imports: 25 a page, filters status, import, With / Without AI, start dates, Reset filters; no organization filter (v1's imports carry none)<br>• P9d-5 one import as a drawer: tiles, who started it, Claude's reason and notes, its state changes as a timeline, its AI calls (stage, path, try, outcome, model, tokens with cache behind an info icon, cost, time, a copy button for the request ID), Open import; no file links<br>• P9d-6, P9d-7 Settings as one-line rows (wizard, each import, Claude, messy files, budget, warnings), Save / Reset in the sticky bar while something changed, a confirm when the wizard or an import goes off, the server's messages above the bar<br>• P9d-8 names from `GET users/{id}` and `GET organizations/{id}`, cached, left out when unknown: **closes L26** without a backend change<br>• P9d-9 no extra gating; support access gets the server's refusal on the page<br>**Checks:** `tsc` and ESLint clean, `yarn build:dev` builds the four routes. **Browser run** (Playwright in Chrome, the local API on `caboodle_iw`, AI off, synthetic contacts files, $0): with nothing saved the list showed "turned off" and Settings; the defaults; a draft (wizard, both imports, Claude off), a warning of 150 refused, Reset, Save; turning Contacts off asked first. Two imports (the first saved as a recipe, the second picked it up), then 6 synthetic AI-call rows on the first (request IDs `req_p9d_…`, $0.0584): Usage showed every card and breakdown, <1 % of $25, an empty earlier month, and amber at 58 % of a $0.10 budget; Imports 2, With AI 1, Without AI 1, Simple promotions 0; the drawer (4 state changes, 6 calls, a request ID copied) and Open import; the saved recipe drawer named who saved it. Light and dark looked at; no page errors. The run's rows and the settings row were removed; table counts match the snapshot; 2 session folders stay in S3.<br>**Found while building:** the server saves the settings row with the empty ID, so the screen can't say who saved them (**L27**, a one-line backend fix); the imports list reads AI calls and cost from the import row's own counters, which test rows put into the call ledger by hand must set too; the file column was squeezed by fixed widths, an outcome badge wrapped, six blue copy icons were loud (all fixed) | 2026-11-24 | Owner ("go ahead with P9d, all recommendations") |
| IW-D50 | **P10 (Claude on the real files) approved 2026-11-24 with all recommendations (P10-1 to P10-9); free part committed as BE `42de8f94b`; the paid run on the owner's "run the paid check":**<br>• P10-1 only the two files with a v1 target: the contacts file and the promotions calendar; the two checklists (Product Spec, price list), the KeHE report and the promo performance report have none<br>• P10-2 "option 2 vs option 3" dropped (no sandbox since IW-D41); each file the way the wizard takes it, with the other model as a reference<br>• P10-3 the contacts file's expected records are the P3b hand-written recipe's (24 rows: 22 written, 94 contacts, 8 warned, 2 rejected), compared field by field in code<br>• P10-4 the held deals: a review workbook with each deal and both models' answers; the owner marks where they disagree plus 20 agreements, and a free count adds the marks up<br>• P10-5 the shape gap measured as it stands; teaching Claude shapes is a separate package (P10b) if wanted<br>• P10-6 contacts: 2 calls per model, plus one messy-path call; deals: one run per model; caps $0.20 and $0.30 ($0.50 in all)<br>• P10-7 the paid run sends real cell values to Anthropic (the contacts sheet's rows; the deals' text, month, account kind, fees and dates, never brand, account names, submitter or file name); "run the paid check" covers it<br>• P10-8, P10-9 counts only, into the sample-files review, the cost doc, this row and the plan<br>**Built:** three opt-in tests in the BE worktree's API.Test (`ImportAiRealFileCheckTests`, test code only), and `iw-live-ai.ps1 -Check RealContacts \| RealDeals \| RealMarks` with a free `-DryRun` (a stand-in Claude). The review workbooks go to `Sample Files\expected` (ignored by git) and are never printed. **Checks:** API.Test 70 green with no flags (the three checks do nothing then), no new build warnings. **Dry run** ($0, nothing sent): the P3b recipe gave its known 24 / 22 / 94 / 8 / 2; the stand-in, which maps the main contact's columns as a person reading the header would (no shape), gives 24 contacts of 94 (22 paired, 15 exactly equal, 72 missing): the most a recipe without a shape can give. The calendar planned to 853 deals, 125 held, all 125 sent in 5 batches of 25; the review had 20 rows to mark; the mark counter was checked on a copy with made-up marks, then removed with the dry-run workbooks.<br>**Found while building:** the contacts file is a **clean** table for the detector (header in row 2, one sheet), so the wizard sends it the **simple** path (Haiku 5.5), not the messy one as the plan assumed (P10-2's "Sonnet, which the wizard uses"): the check follows the wizard (simple path, Haiku 5.5 with Sonnet 5.5 as reference, step-up included) and adds one messy-path call on Sonnet 5.5, within the same cap<br>**Paid run 2026-11-24 ($0.2010; the owner's "run the paid check"):** contacts ($0.0618): all five recipes alike (Haiku 5.5 twice, Sonnet 5.5 twice, messy-path Sonnet 5.5 once): the table placed right, six fields from the main contact's columns, no shape; 24 contacts of 94 (22 paired, 15 exactly equal, 72 missing); every recipe's notes mention the stacked team contacts. Held deals ($0.1392): Haiku 5.5 values 33, none 70, dropped 2, **unanswered 20**; Sonnet 5.5 values 54, none 69, dropped 2, unanswered 0; the models agree on 76 of 125. Review workbook: 69 deals for the owner to mark. **Open:** the deal-suggestion model and P10b (shapes), after the marks | 2026-11-24 | Owner ("go ahead with P10, all recommendations"; "commit it and run the paid check") |
| IW-D51 | **P10b (Claude writes column-group shapes) approved 2026-11-24 with all recommendations (P10b-1 to P10b-9); committed as BE `c49660ec4` and caboodle.admin `fef722bf2`; the paid check on the owner's "run the paid check":**<br>• P10b-1 column groups only (columns to rows has no import that takes it)<br>• P10b-2, P10b-3 both paths answer with an optional `shape.groups[]` (`name`, `stacked`, `blankWhenMisaligned`, `columns[]` of `{role, column}`), and fields read a role with `ShapeValue` (or `group`); roles are kept in lower case, columns must be the table's, a role is named once in a group, and the wizard's own checks judge the rest (a bad shape is failed checks: retry or step-up as before); on the messy path a group's column takes its header from the last header row<br>• P10b-4 one shared rule paragraph (`ImportAiRecipePrompt.ShapeRules`): a shape only when a row holds several people or items in repeated groups of columns; stacked when cells hold one item per line; only roles such as phone or title may be left blank, never name or email (Q56 B); BlankMarkers for n/a<br>• P10b-5 asking again sends the shape back (`currentShape` beside the simple path's field list; `shape` inside the messy path's current recipe)<br>• P10b-6 the review's table line shows a "Rows" chip ("2 groups · one per line") with each group's columns and roles on hover; editing stays in the JSON view<br>**Checks:** BE 11,402 tests green (5 new, 2 updated for the wider answer format), no warnings in the changed files; the BE's `docs/ImportWizard-FE.md` notes it. FE `tsc`, ESLint, `yarn build:dev` clean. **Browser run** ($0, AI off): a synthetic file with a main contact and a stacked team per row, the groups written in the JSON view: the chip and its hover right, 5 fields reading the groups, 3 rows read into 6 contacts; light and dark; the run's rows removed (counts match the snapshot), 2 session folders stay in S3. The real-file dry run still runs.<br>**Found while building:** the preview's records table keyed a record by sheet, row and column, which repeats when a row makes several records (9 duplicate-key errors; now keyed by its place too); in a test, a CSV's sheet is Sheet1, so the fixture's sheet name was cleared before running the recipe<br>**Paid check 2026-11-24 ($0.2459; the owner's "run the paid check"):**<br>• **The real contacts file ($0.0741).** All four simple-path recipes (Haiku 5.5 twice, Sonnet 5.5 twice) wrote the column groups. The first run of each model gave 90 of the 94 contacts, the second 94 of 94. 22 rows written and 2 rejected, as the hand-written recipe. Exactly equal records: 65 and 70. What differs is mostly form: 22 emails not lower-cased, and 2–5 phones not cleaned (Claude trims; the hand-written recipe lower-cases and uses PhoneCleanup). The one messy-path call (Sonnet 5.5) wrote no shape: 24 contacts, as before. Cost: Haiku $0.0018–0.0021 a call, Sonnet $0.023<br>• **No regression on synthetic files.** Clean files ($0.0892): 40 of 40 fields right on both models, no shape, ask-again followed. Messy workbooks ($0.0826): Sonnet 5.5 6 of 6, no shape; Haiku 5.5 (a reference only) 4 of 6, missing filtered rows and fill-down, not shape-related. The longer rules add about 700 input tokens a call<br>**Outcome:** Haiku 5.5 stays for the simple path (as good as Sonnet 5.5 here at about a twelfth of the cost). The real file now reaches its 94 contacts the way the wizard takes it | 2026-11-24 | Owner ("go ahead with P10b, all recommendations"; "commit it and run the paid check") |
| IW-D52 | **P10b.1 (email and phone steps in Claude's rules), committed 2026-11-24 as BE `e1ebbf1ce`; its paid check on the owner's "run the paid check":** one shared line in both prompts' mapping rules (`ImportAiRecipePrompt.CleanupRules`): a field that holds an email address gets Trim then Case lower, a phone number PhoneCleanup, with BlankMarkers first where cells hold values such as n/a. On the real contacts file Claude's recipes trimmed only (22 emails differed in case, 2–5 phones in form, IW-D51). **Checks:** the wizard's 849 unit tests green (the rules test checks the line on both paths). **Paid check 2026-11-24 ($0.0772; the owner's "run the paid check"):** the real contacts file again. Every recipe now lower-cases emails (Trim + Case) and cleans phones (BlankMarkers + PhoneCleanup).<br>• **4 of the 5 recipes match the hand-written recipe exactly:** 94 contacts of 94, every value equal. These are Haiku 5.5's first run, both Sonnet 5.5 runs, and the messy-path Sonnet 5.5 call, which this time wrote the column groups too<br>• **Haiku 5.5's second run:** 90 of 94, 84 exactly equal, 6 rows warned instead of 8. The same 90 came up once per model in IW-D51. The counts point to the main contact's group not being marked stacked, so two cells holding two people became one contact each. Which rows hold them can't be checked without reading the file<br>• **Cost:** Haiku 5.5 $0.0020–0.0021 a call, Sonnet 5.5 $0.023, messy path $0.0267 | 2026-11-24 | Owner ("commit it and go ahead with the email and phone rules"; "commit it and run the paid check") |
| IW-D53 | **P10b.2 (groups with the same roles stacked alike), committed 2026-11-25 as BE `f3671ffd9`:** one line added to the shared shape rules (`ImportAiRecipePrompt.ShapeRules`, so both paths get it). Groups with the same roles, such as a main contact and a team, are read alike: when one is stacked, all are, with the same blankWhenMisaligned. A stacked cell that holds one line still gives one item; the engine already reads it that way (`RecipeShapeTests`). **Why:** IW-D51 and IW-D52 each had one recipe at 90 of 94, and the counts point to a main contact group that wasn't stacked. The real-file check now prints each group's roles, its stacked flag and the roles it may leave blank. Group names aren't printed. **Checks:** the wizard's 849 unit tests green (the rules test checks the line); the real-contacts dry run unchanged ($0). **Paid check 2026-11-25 ($0.0765 of the $0.20 cap; the owner's "run the paid check"):** the real contacts file again. The bar was 5 of 5 recipes at 94 of 94, and it was met.<br>• **All 5 recipes match the hand-written recipe exactly:** 94 contacts of 94, every value equal. These are Haiku 5.5 twice, Sonnet 5.5 twice, and the messy-path Sonnet 5.5 call<br>• **Every recipe has the hand-written recipe's groups:** two groups with the roles name, title, email and phone, both stacked, with phone and title left blank where their lines don't line up. Rows: 22 written, 8 warned, 2 rejected, as the hand-written recipe<br>• **Cost:** Haiku 5.5 $0.0019 a call, Sonnet 5.5 $0.023, messy path $0.0265. Same as before the line | 2026-11-25 | Owner ("commit it and go ahead with P10b.2"; "commit it and run the paid check") |
| IW-D15 | **Outside this ticket:** issues found during discovery become separate tickets, **tracked in the docs; no Jira tickets are created** (Q55) | 2026-11-22 | Owner, questions file |
