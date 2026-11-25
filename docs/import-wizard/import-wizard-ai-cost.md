# Import Wizard — AI Cost Tracking

**Date:** 2026-11-21, updated 2026-11-22 for the recipe approach (IW-D1) · **Status:** agreed 2026-11-22 (IW-D6, IW-D8). The key is shared with Ask Caboodle (Q35); the paid comparison waits for the owner's files and an explicit go-ahead (IW-D14).
**Who pays:** the platform for now. Every call is still attributed to user, organization and brand, so moving to per-organization credits later (the Ask Caboodle pricing direction) needs no data migration.

---

## 1. Which steps call Claude

Claude is used for one thing: **proposing a recipe** (decisions, [The recipe](import-wizard-decisions.md#the-recipe-iw-d1)). It never produces row data.

| Step | When it runs | What Claude gets |
|---|---|---|
| **Recipe, simple path** | A clean file: the detector finds one clear table and header | Target fields, source headers, at most 20 sample rows with cells cut to 200 characters. One call |
| **Recipe, messy path** (P7, IW-D41; was "sandbox") | A messy file: the detector is unsure, multi-row headers, merged cells, several tables, or the simple path's recipe failed the checks | Target fields plus the suggested sheet's first 200 + last 50 rows as text (within 60,000 characters). **One call, nothing stored at Anthropic**: the code-execution sandbox was dropped because its containers can't be deleted (L8) |
| **Ask again** | The user asks Claude again with a note | The previous recipe, the note and the same input as before. Capped per session |

**No call at all when:**
- a saved recipe matches the file's headers, which is **free and identical every time**;
- the budget is exhausted or AI is switched off. The wizard then uses name/synonym matching, and the user edits the recipe by hand.

## 2. What one import costs (estimate, to be measured)

Prices are the ones in `ModelPrices.cs`, which match Anthropic's current list. Token counts are estimates from the prompt shape, not measurements.

- **Simple path:** about 6–10k input tokens and 2–5k output, including thinking.
- **Sandbox path:** about 4–8 turns. Each turn re-sends the growing conversation, so about 40–80k input in total, and 5–15k output.

| Model | $/MTok in / out | Simple path | Sandbox path |
|---|---|---|---|
| Haiku 5.5 | 0.10 / 0.50 | ≈ $0.002–0.004 | ≈ $0.005–0.015 |
| Sonnet 5.5 | 2 / 10 | ≈ $0.03–0.07 | **≈ $0.10–0.30** |
| Opus 5.5 (only if both miss) | 4 / 20 | ≈ $0.06–0.14 | ≈ $0.25–0.60 |

A repeat layout with a saved recipe costs **$0**.

**Measured, simple path (P6b paid check, 2026-11-23, IW-D38):** six synthetic Contacts files of 5 rows, about 3,000–3,300 input and 350–760 output tokens a call (thinking included).

| Model | Per recipe call | Six files + one ask-again | Fields right | Retries | Seconds a call |
|---|---|---|---|---|---|
| Haiku 5.5 | ≈ $0.0006 | $0.0044 | 40 of 40 | 0 | 3–10 |
| Sonnet 5.5 | ≈ $0.010 | $0.0823 | 40 of 40 | 1 | 3–6 |

So the simple path costs well under the estimate above: on Haiku 5.5, $25 covers about 40,000 recipe calls.

**Measured, held-deal suggestions (P6c paid check, 2026-11-23, IW-D40):** 30 synthetic held deals in 2 calls (25 + 5). Haiku 5.5: $0.0019 (about $0.0015 for a batch of 25), 28 of 30 right. Sonnet 5.5: $0.0216, 28 of 30 right. A run on the owner's 125 held deals (5 batches) is about $0.01 on Haiku 5.5.

**Measured, messy path (P7 paid check, 2026-11-23, IW-D42):** six synthetic messy workbooks, about 3,700–3,900 input tokens each. Sonnet 5.5: $0.0680 (about $0.011 a file), every file read right, 3.5–45 s a call. Haiku 5.5: $0.0050, 5 of 6 right (it kept filtered rows). **Sonnet 5.5 stays.** Far below the sandbox estimate above, which no longer applies (IW-D41).

**Measured on the owner's real files (P10 paid check, 2026-11-24, IW-D50), $0.2010 in all:**

| Step | Haiku 5.5 | Sonnet 5.5 |
|---|---|---|
| Contacts file, simple path (7,105 tokens in) | $0.0012 a call, 5.5–13.3 s | $0.0186 a call, 3.6 s |
| Contacts file, messy path (8,618 in) | — | $0.0221, 33.8 s |
| 125 held deals (5 batches) | $0.0117, 20 left unanswered | $0.1275, all answered |

On the contacts file, both models wrote the same recipe. For the deals, quality waits for the owner's marks.

**After P10b (Claude writes column groups, 2026-11-24, IW-D51), $0.2459 in all:**
- **Real contacts file, simple path:** 7,905 tokens in. Haiku 5.5 $0.0018–0.0021 a call, Sonnet 5.5 $0.023. Both give 90–94 of 94 contacts.
- **The longer rules:** about 700 more input tokens on every recipe call, for example 4,068 against 3,300 on a synthetic file. That is about $0.0001 more a call on Haiku 5.5.

**Master-data lists (P12c and P13e paid checks, 2026-11-25, IW-D55, IW-D56):** synthetic lists of 3–5 rows, about 3,300–4,000 input tokens a recipe. Haiku 5.5: $0.0004–0.0010 a recipe, 22 of 22 recipes exactly right across both checks. Messy path, Sonnet 5.5: about $0.011 a list. $0.0155 and $0.0185 in all.

**Sandbox time.** Code execution is billed at $0.05 per hour after 1,550 free hours a month per Anthropic organization. A session uses a few minutes, so this is effectively $0. The free hours are shared with anything else in the organization that uses code execution.

**Example month:** 500 new-layout files, half clean and half messy.
- **Haiku 5.5:** ≈ $3.
- **Sonnet 5.5:** ≈ $40–90.
- Repeats are free on top of that.

**Choosing the model.** The paid comparison (Q54) decides. **Simple path: Haiku 5.5 (IW-D38)**, as accurate as Sonnet 5.5 on the check at about a twentieth of the cost. For the sandbox the likely outcome is Sonnet 5.5, with Opus 5.5 only if both miss.

**Caching and batching:**
- **Prompt caching is worth it inside one sandbox session**, because each turn re-reads the same growing prefix. Across sessions it isn't worth it: the cache lasts 5 minutes and imports are infrequent.
- The Batch API doesn't fit, because the user is waiting.

## 3. What we record: one row per Claude call

Table **`DataHub.ImportAiCalls`** (name follows IW-Q4):

| Column | Notes |
|---|---|
| `ID`, `SessionID` | FK to the wizard session |
| `Stage` | `Recipe` or `AskAgain` |
| `Path` | `Simple` or `Sandbox` |
| `Attempt`, `Outcome` | `Ok`, `InvalidOutput`, `FailedChecks`, `Refused`, `Error` or `Timeout`. Failed calls are billed too, so they are recorded |
| `Model` | Exact model id |
| `InputTokens`, `OutputTokens`, `CacheReadTokens`, `CacheWriteTokens`, `CacheWriteOneHourTokens` | From `LlmUsage`, the same shape as Ask Caboodle, summed over all turns of a sandbox session |
| `SandboxTurns`, `SandboxSeconds` | Sandbox path only. `SandboxSeconds` only if the API reports it; this is to be checked |
| `AnthropicFileId`, `FileDeletedOn` | Sandbox path only. Proves the uploaded copy was deleted (IW-Q42) |
| `CostUsd` | Computed with the shared `ModelPrices`. **There is one price list** |
| `AnthropicRequestId`, `LatencyMs` | For reconciliation and debugging |
| `UserID`, `OrganizationID`, `BrandID`, `TargetKey` | Attribution for reports and future credits |
| `PaidBy` | `Platform` for now |
| `CreatedOn` | |

The session row also keeps running totals (`AiCalls`, `AiCostUsd`), so lists don't need to sum the ledger. No sheet content is stored in the ledger, only counts and ids.

## 4. Guards

1. **Platform monthly budget for the wizard** (Q5): suggested **$25**.
   - Alerts go out at 50 / 80 / 100 % as one log entry and one email to the existing alert list, the same pattern as `AskBudgetMonitor`.
   - **At 100 %:** AI switches off for the rest of the month. The wizard keeps working with saved recipes, name/synonym matching and manual recipe editing.
   - On Sonnet 5.5, $25 covers roughly 100–250 sandbox sessions or 400–800 simple ones. That's plenty for the admin pilot. Revisit before brand rollout.
2. **Per-session cap** (Q43):
   - 1 recipe call;
   - plus one automatic step-up from the simple path to the sandbox;
   - plus 2 "ask again";
   - plus 1 retry on invalid output.

   Beyond that, the user edits the recipe by hand.
3. **Sandbox cap:** at most 10 turns and 3 minutes per session.
4. **Per-organization daily cap** on AI-assisted sessions, e.g. 20 a day, so one tenant can't use up the platform budget. It applies once brand users get access, and not to platform admins.
5. **Input caps:** sample rows, cell length, sandbox copy size and column count, as in decisions IW-Q12.
6. **AI kill switch:** a platform setting turns AI off without turning the wizard off.

## 5. Where it shows

- **Admin panel → Import Wizard → Usage:**
  - spend this month against the budget;
  - spend by day, organization, brand, user, target, model and path;
  - how many sessions reused a saved recipe, how many used the simple path, the sandbox, or no AI;
  - average cost per AI-assisted session.
  - It reuses the layout of Ask Caboodle's admin usage screen.
- **Session detail (admin):** each AI call with stage, path, model, tokens, cost and outcome.
- **Brand users:** see no dollars, following the Ask Caboodle pricing direction. Credits only come in if and when organizations are charged.

## 6. Checking against Anthropic's bill

**The wizard shares Ask Caboodle's API key** (Q35, the owner's answer). So:
- **Anthropic can't split the two features.** Its reports show one total for the key, and our two ledgers (Ask Caboodle's tables and `DataHub.ImportAiCalls`) are the only split.
- **Monthly check:** Anthropic's total for the key should equal the Ask Caboodle ledger plus the wizard ledger. A gap over a few percent means a call path is not being recorded in one of them.
- **Tracing a call:** the wizard's ledger keeps the Anthropic request id, so a single call can be traced if the totals ever disagree. Ask Caboodle's doesn't yet (follow-up F10).
- **Rate limits are shared.** The wizard's AI step runs in a background job and backs off on a rate-limit reply, so it can't fail an import. It does use some of the key's capacity at busy times.
- **Free sandbox hours are shared** with anything else on the organization that uses code execution.
- Whether the Console can put a hard spend limit on a workspace depends on the account. Our own budget guard is the control we can rely on.

## 7. The paid comparison (Q53, Q54)

**Re-scoped as P10 (2026-11-24, IW-D50).** The sandbox ("option 2") was dropped (IW-D41), and the models were chosen on synthetic files (IW-D38, IW-D40, IW-D42). What's left is Claude on the owner's real files, the way the wizard takes them.

**What:**
- **The contacts file:** a clean table, so the simple path. Haiku 5.5 twice (the wizard's model) and Sonnet 5.5 twice (a reference), step-up included, plus one messy-path call on Sonnet 5.5.
- **The promotions calendar's 125 held deals:** Haiku 5.5 (the wizard's) and Sonnet 5.5 (a reference).

**What's measured:**
- **Contacts:** where the table was placed; rows written, warned and rejected; contacts against the 94 the hand-written recipe gives; equal, different, missing and extra values per field.
- **Deals:** values, no values, dropped and unanswered per model; how often the models agree; then right per model from the owner's marks.
- **Both:** cost and time per call.

**Cost:** about **$0.20**, capped at $0.20 for the contacts file and $0.30 for the deals. It sends the files' rows to Anthropic (Q38), and runs only after you say **"run the paid check"**. A free dry run with a stand-in Claude proves the checks first.

**Output:** whether the model choices hold on real data, measured real-file costs here, and whether to teach Claude shapes (P10b).