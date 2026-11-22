# Import Wizard — All Questions

**Date:** 2026-11-22 · **Status: answered by the owner on 2026-11-22.** The answers are recorded as decisions IW-D3–IW-D15 in [import-wizard-decisions.md](import-wizard-decisions.md#decisions-log). Items still waiting on an action are listed at the end.

`Q3` here is `IW-Q3` in the other files. "Agreed" means the owner accepted the recommendation as written.

**Decided before this list (2026-11-22):**
- **IW-D1, the recipe approach.** Claude studies the file and returns a *recipe*, never row data. The user approves it, our code applies it to every row, and checks reconcile the result before the existing importer runs.
- **IW-D2, .NET only.** We build no Python service. Python runs only inside Anthropic's sandbox, when Claude studies a messy file.
- These answer the old IW-Q1.

---

## A. Scope and rollout → IW-D3

| ID | Question | Recommendation | Answer |
|---|---|---|---|
| Q3 | Which target do we build first? | Master-data Contacts in caboodle.admin (moduleType 6). Then Brand Products or Monthly Report Actual | **Agreed** |
| Q18 | Who uses the wizard in v1? | Platform admins only until the pilot is proven | **Agreed** |
| Q19 | Which file types in v1? | CSV and XLSX; XLS and XLSB come free with the reader. No PDF, no ODS | **Agreed** |
| Q20 | Targets with a synchronous importer? | Not in v1; each needs a small adapter first | **Agreed** |
| Q21 | Error report in the user's own layout? | Not in v1; the importer's error file is reused | **Agreed** |

## B. The recipe → IW-D4

| ID | Question | Recommendation | Answer |
|---|---|---|---|
| Q22 | Which recipe operations does v1 need? | The proposed list in [The recipe](import-wizard-decisions.md#the-recipe-iw-d1); real files decide what's missing | **Agreed** |
| Q23 | A file the recipe can't express? | v1 says so plainly and logs it; an admin-only script escape hatch later, if needed | **Agreed** |
| Q24 | Who can reuse a saved recipe? | Per brand by default; a platform admin can share one with everyone | **Owner:** saved **platform-wide**, with organization and user tracked through "created by". Details in [Saved recipes](import-wizard-decisions.md#saved-recipes-iw-q10-iw-q24-iw-q27) |
| Q10 | When is a saved recipe reused? | Only on an exact header match. Versioned. Repeats make no AI call | **Agreed** |
| Q25 | What can the user change before approving? | Column → field, header rows, data end, skip rules, formats, file-level values; "ask Claude again" (capped) | **Agreed** |
| Q26 | Who can approve a recipe? | Anyone with the target's own import permission; recorded | **Agreed** |
| Q27 | Does a saved recipe import without asking? | No: preview, counts and one confirm click | **Agreed** |

## C. Checks and fault tolerance → IW-D5

| ID | Question | Recommendation | Answer |
|---|---|---|---|
| Q28 | When do rejected rows stop the import? | Over 10 % → back to recipe review; otherwise listed and confirmed | **Agreed** |
| Q29 | Some rows fail: import the good ones? | Follow today's importer (PartiallyDone) | **Agreed** |
| Q30 | A UPC that lost its leading zero: pad or reject? | Reject the row with a clear message | **Agreed for now. To be revisited** (tracked in [follow-ups](import-wizard-followups.md)) |
| Q31 | Which checks block the import? | Row accounting, totals, round trip | **Agreed** |
| Q32 | A date like 01/02/2026 where day and month can't be told apart? | Ask the user, never guess | **Owner:** work it out from other rows. **Refined:** the engine reads every value in the column (not just the samples), and real Excel date cells are never ambiguous. The user is asked only when the whole column can't tell. Details in [Checks](import-wizard-decisions.md#checks-that-keep-bad-data-out) |
| Q33 | Excel turned an ID into scientific notation? | Reject the row; never repair | **Agreed** |

## D. Claude and the sandbox → IW-D6

| ID | Question | Recommendation | Answer |
|---|---|---|---|
| Q34 | Where does the Claude-calling code live? | A small client owned by the wizard; Ask Caboodle's `ILlmClient` untouched | **Agreed** |
| Q35 | Separate API key, or share Ask Caboodle's? | A dedicated key in its own workspace | **Owner: share Ask Caboodle's key.** Our two ledgers are then the only split between the features ([cost doc §6](import-wizard-ai-cost.md#6-checking-against-anthropics-bill)) |
| Q36 | When does Claude use the sandbox? | Only for messy files, or when the simple path fails the checks | **Agreed** |
| Q16 | What may Claude return? | Only a recipe, schema-checked; AI never approves | **Agreed** (kept as a default) |
| Q37 | Which model? | Decided by the paid comparison | **Agreed** |

## E. Customer data sent to Anthropic → IW-D7

| ID | Question | Recommendation | Answer |
|---|---|---|---|
| Q38 | May customer files go to Anthropic's sandbox? | Yes, as a trimmed copy, deleted after the AI step | **Agreed: a trimmed copy** |
| Q39 | Trimmed copy or the whole file? | Trimmed: first 200 + last 50 rows per sheet | **Agreed** |
| Q40 | Zero data retention, or contract limits on AI processing? | You or the client know this | **Agreed.** Recorded as: no restriction known to the owner. The trimmed-copy sandbox is approved (Q38) |
| Q41 | Tell users a sample is analysed by AI? | Yes, a one-line notice | **Agreed** (before brand rollout) |
| Q42 | What happens to the copy at Anthropic? | Deleted through the Files API right after the AI step | **Agreed** |

## F. AI cost and budget → IW-D8

| ID | Question | Recommendation | Answer |
|---|---|---|---|
| Q5 | Budget, separate or shared, and what happens at 100 %? | $25 a month, separate; at 100 % AI switches off and the wizard keeps working | **Agreed** |
| Q43 | Caps? | Per session, per sandbox session, per organization a day | **Agreed** |
| Q44 | Who sees the cost? | Platform admins only; alerts to the Ask Caboodle alert list | **Agreed** |

## G. Access and security → IW-D9

| ID | Question | Recommendation | Answer |
|---|---|---|---|
| Q45 | May support access run wizard imports? | No, as in Ask Caboodle (D251) | **Agreed** |
| Q46 | Brand-side permission model? | New IAM module "Import Wizard" plus the target's own permission | **Agreed** (before brand rollout) |
| Q47 | Per-organization switch for AI suggestions? | Yes, off by default | **Agreed** (before brand rollout) |
| Q14 | Feature flag and kill switch? | Wizard on/off, per-target switch, separate AI switch | **Agreed** |

## H. Files, storage and limits → IW-D10

| ID | Question | Recommendation | Answer |
|---|---|---|---|
| Q11 | Add ExcelDataReader? | Yes | **Agreed** |
| Q12 | Limits? | 50 MB, 500 MB uncompressed, 50 sheets, 200 columns, 200,000 rows, … | **Agreed** |
| Q13 | How long are files kept? | Until terminal or expired; error report 7 days; inactive session 14 days; S3 lifecycle rule needs DevOps | **Agreed** |
| Q7 | How do files upload? | The existing chunked upload | **Agreed** |

## I. DSR and CS-1276 → IW-D11

| ID | Question | Recommendation | Answer |
|---|---|---|---|
| Q2 | Does the wizard build the shared intake core that CS-1276 plugs into? | Yes; the wizard never writes DSR rows | **Agreed** |
| Q48 | Is CS-1276 scheduled, or being built in parallel? | — | **Owner: CS-1276 comes after the wizard.** Nobody builds it in parallel, so the wizard defines the shared core |
| Q49 | Who updates CS-1276 §8.2? | The owner | **Agreed: the owner** (tracked in [follow-ups](import-wizard-followups.md)) |

## J. Code, branch and release → IW-D12

| ID | Question | Recommendation | Answer |
|---|---|---|---|
| Q4 | Where does the code live? | DataHub module, folder `ImportWizard/` | **Agreed** |
| Q6 | Jira key, base branch, coupling? | Branch from `feature/ask-caboodle`; ships after Ask Caboodle | **Owner: CS-1292, from `feature/ask-caboodle`.** Branch `feature/CS-1292-import-wizard`, worktree `caboodle.backend-import-wizard` |
| Q50 | Commit these docs? | A separate commit with only this folder | **Agreed** |
| Q8 | Handoff to the importer? | Generated CSV + `ImportJob` + the same job method; idempotent | **Agreed** |
| Q9 | Target field lists? | Reflection over the DTOs plus an overlay, with a drift test | **Agreed** |
| Q15 | Session states? | 10 states; a matched saved recipe skips RecipeReview | **Agreed** |

## K. Frontend → IW-D13

| ID | Question | Recommendation | Answer |
|---|---|---|---|
| Q51 | Who builds the screens, and when? | After the BE contracts exist; admin app first | **Owner: I (Claude) build them** |
| Q52 | What does recipe review show? | The recipe in plain sentences, a 50-row preview and the counts | **Agreed** |

## L. Testing and proof → IW-D14

| ID | Question | Recommendation | Answer |
|---|---|---|---|
| Q53 | Real messy files, and where they're kept? | 5–10 files, kept outside the repo or anonymised | **Agreed.** Waiting for the files |
| Q54 | Run the paid comparison? | About $5; only after "run the paid check" | **Agreed.** It still runs only on an explicit "run the paid check", once the AI path is built |
| Q17 | What gets tested? | Unit, DB, regression, a fake for AI calls | **Agreed** |

## M. Outside this ticket → IW-D15

| ID | Question | Recommendation | Answer |
|---|---|---|---|
| Q55 | Separate tickets for the issues found during discovery? | Yes, separate tickets | **Owner: yes, separate tickets. Keep track, but create nothing in Jira.** Listed in [import-wizard-followups.md](import-wizard-followups.md) |

## N. Raised during the build

| ID | Question | Recommendation | Answer |
|---|---|---|---|
| Q56 | **Stacked cells that don't line up (P3-3), seen on the real contacts file.**<br>A hand-written recipe on "JSC Clients and Contact Info" gives 48 contacts from 14 brands but rejects **10 of 24 brand rows (42 %)**, so the preview stops at the 10 % threshold.<br>• 7 of the 10 differ only in the **phone** column (e.g. 3 names, titles and emails, but 1 phone)<br>• 1 differs only in **title**<br>• 2 differ in **email**<br>Options:<br>**A.** Keep P3-3 as is: the file must be fixed before it can be imported.<br>**B.** A recipe may mark columns that are dropped when they don't line up (here phone and title). For that row, those values are left blank and the row is listed with a warning; name and email must still line up. On this file: **2 of 24 rejected (8 %)**, under the threshold.<br>**C.** B, plus a single value in such a column is copied to every line (a shared office phone). That is a guess. | **B.** It never guesses who a phone belongs to, and it still catches name and email mix-ups | **Owner (2026-11-23): B.** Recorded as IW-D26; on the real file 22 of 24 rows are written and 2 rejected |

---

## Still waiting on an action

| Item | Who | What |
|---|---|---|
| P4-7 | Owner | Optional: say whether to run the M1 import once through the local API. It would upload a synthetic file to the AWS bucket the local settings point at |
| Q53 | Owner | Put 5–10 real messy files in a folder outside the repo, e.g. `D:\Fork\import-wizard-samples\`. They may be any targets, but Contacts-like files help slice 1 most |
| Q54 | Owner | Say "run the paid check" when it's proposed, after the AI path is built |
| Q49 | Owner | One-line update to CS-1276 §8.2: saved recipes live in the shared `MappingProfiles` |
| Q13 | DevOps | S3 lifecycle rule on `imports/wizard/` (safety net) |
