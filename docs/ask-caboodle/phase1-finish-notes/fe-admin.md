# Ask Caboodle in caboodle.admin (CS-1362) — FE notes

Worktree: `D:\Fork\Caboodle FE Admin Repository\caboodle.admin-ask-caboodle`, branch `feature/CS-1362-dashboard-ask-caboodle` (started at `5b8b9e6`). Never pushed.

Gates used (repo rules: `yarn lint` is broken in Next 16, so `npx eslint`; no test framework in this repo):
- `npx tsc --noEmit`
- `npx eslint src` (develop baseline: 0 errors, 14 warnings, none in Ask files)
- `yarn build` (`env-cmd -f .env.production next build`)
- Unit tests: the repo has no test framework (CLAUDE.md "Testing"; adding one needs owner approval, Working Rule 1). None run.

## Step 1 — merge develop (7529283)

- Commit `4e0429a` "CS-1362: Merge develop (7529283), keep both query-key sets and restore the SettingOutlined import".
- Conflicts: `CLAUDE.md` (kept both sections: Ask Caboodle admin, then CS-1571 CRM drawers), `SESSION_LOG.md` (kept both, CS-1362 entry first), `src/enums/index.ts` (develop's `getPlatformStaffInvitations` in the Platform Staff block, then the 11 `getAsk*` keys).
- `navConfig.tsx`: added `SettingOutlined` back to the icon import (develop had removed it; `/ask-settings` uses it).
- `yarn install --frozen-lockfile`; tsc clean; eslint 0 errors / 14 warnings (all pre-existing, none Ask); `yarn build` green (all five `/ask-*` routes built).

## Step 2 — real backend (commit `2849880`)

- `ASK_CABOODLE_ADMIN_CONFIG.USE_MOCK_DATA: false`. The mock file stays until the screens are walked against the API (repo's own go-live rule).
- Also applied the outstanding FE items of `AskCaboodle-FE-Updates.md` for this repo (2026-11-16 admin items 1–7, plus G2):
  - "No limit" budgets (`budgetUsd`/`percentUsed`/`thresholdReached` null);
  - periods 366 days counting both ends; date presets are UTC days;
  - to-fix tab's empty period says "All time";
  - `evalCase` max 20; `table_unavailable` sentence;
  - plain-text 404 bodies shown as their sentence (default error handler of the Ask hooks, inline errors, the decision form);
  - Settings: "Organizations can ask" switch (`organizationsCanAsk`), sent on every PUT.
- NOT done: item 8 (hide the Ask menu from Platform Staff). The repo's Working Rule 16 forbids declarative gating without the owner's explicit approval (open decision 10). Owner decision needed.
- Gates: tsc clean; eslint clean on Ask files; `yarn build` green.

## Step 3 — the Ask screen (commit `504105e`)

- Menu: Platform → Ask Caboodle → **Ask** (`/ask-caboodle`), first in the group.
- **Ask as** bar above the conversation: `OrganizationSelect showType` with a new `allOptionLabel` prop ("All of Caboodle" first, reports undefined), active organizations, searchable, tagged Brand/Brokerage. Brokerage → optional brand filter of its **active** connections (`GET /brandconnections?brokerageId&status=5`); brand company → its own brand ID as `BrandID`. Headers per call through `askScopeHeaders` (`organizationScopedHeaders` + `BrandID`), on every `askcaboodle/*` call (ask, suggestions, picker, sessions list/detail/rename/delete, trace, feedback, pins, aliases, usage). `POST askcaboodleadmin/examples` gets none. Changing scope = new conversation + starters reload. "Asking as …" under the composer.
- Ported from caboodle.web (`origin/feature/CS-1362-dashboard-ask-caboodle`, a8d1d379): SSE via `fetch` + reader (bearer from `AuthClientService`, one refresh+retry on 401), all events (session ×2, progress, step, tool-start/end, frame, data, suggestions, sources, text-sentence/rewind, text, done, error), typed text, history (grouped, reopen, rename after the stream closes, delete, show more), trace drawer (live; SQL, cost, model, cache split), thumbs + reason + note, Copy, Pin dialog (period tokens), Propose as example, Remember after a clarify, starters (4 + more), `/` picker, web-search switch (only while settings.webSearch is on), conversation/daily hints, every error code with its action.
- Deliberately not ported (keep it simple, §10.10): charts (tables only, as the other admin screens), pinned-reports page, prompt gallery, saved-names page, phone layout (rail hidden below `md`).
- Gates: tsc clean, eslint clean on touched files, `yarn build` green (`/ask-caboodle` built).

### What the owner must check in a browser (Ask screen)
1. Platform → Ask Caboodle → Ask opens; "Ask as" shows "All of Caboodle" first, then organizations with Brand/Brokerage tags; search works.
2. All of Caboodle: starters load (platform starters), a question streams (progress → headline/notes → typed text → table → suggestions → actions), the title arrives after done, history shows it, Rename works after the stream closes.
3. Pick a brand company: new conversation, brand starters, answer scoped to that brand; history narrows to that brand (BrandID sent on the list).
4. Pick a brokerage: brand filter lists its active connected brands; with none chosen answers cover every brand (brand column); with one chosen, that brand only.
5. Run trace drawer while answering (live steps, "Running…") and after (SQL under each call, cost, model, cache split); reopen a past answer's trace.
6. Thumbs down with a reason → appears on Flight Recorder → To fix. Propose as example → appears under Verified Examples → Waiting for review. Pin → success toast (no pins page in admin; check in the app or the DB).
7. Reopen a conversation asked as another scope and ask a follow-up → the notice "This question started a new conversation…" shows and only the new turn remains.
8. Dark mode on the Ask screen.

### Contract questions (Ask screen)
- `GET sessions` / `GET sessions/{id}` return `brandID` but not the **organization** a conversation was asked as. The admin panel can't reopen a conversation under its organization, nor filter history by organization (the list filters by `BrandID` only; with no brand it lists every conversation of the admin). Proposal: add `organizationID` (+ `organizationName`) to both, and optionally filter the list by the `OrganizationID` header.
- Which brokerage connections may be sent as `BrandID` when asking as a brokerage: the screen offers **active** connections only. Confirm suspended ones are refused (or should be offered).

## Step F3 — credits and the cost breakdown (commit below, after `504105e`)

Backend F3 `5d96850ee` (contract "Credits (F3…)", FE-updates "2026-11-30 (F3)"):
- Ask screen: each answer's action row shows "$0.0412 · 41 credits" (`done.credits` / history `credits`); the trace done card adds **Credits** and **Cost by kind** from `done.costBreakdown` (new input, output, cache read, cache write, shared cache write "hourly, the platform pays", web search).
- To-fix detail trace: the answer's credits.
- Usage report: Credits column + total (`credits` on rows/totals).
- Budgets: per organization "creditsUsed of monthlyCredits" ("· no limit" when `monthlyCredits` null; "—" when null, i.e. the platform).
- Settings note: organization budgets are set in dollars and seen by members as credits (1,000 per dollar); daily pool default 20.
- New: `IAskCostBreakdown`, `formatCredits`, `ASK_CREDITS_PER_USD`. All new fields typed optional/nullable.
- Gates: tsc clean, eslint clean, `yarn build` green.
- Browser checks: an answer's cost+credits line; the trace's Credits and Cost by kind; Budgets' Credits column; Usage report's Credits column/total.
- F3 commit: `818e369`.

## Step 4 — simpler admin screens, plan §10.10 (commit `0ff1528`)

- Verified example detail: question + the answer the user saw + one "Who gets it" sentence (the scope radio only behind "Change who gets it") + **"Yes, this is right, use it" / "No, it's wrong"** (optional note → "It's wrong, don't use it"). Suggested question = one switch + topic. Under the collapsed **Technical details**: Re-check now (moved out of the review card), where it came from, template, how it was shown, tables, fill-ins, steps, the starter's data checks, similar examples, ID, Delete. Statuses were already plain words (Waiting for review / In use / Needs attention / Not used).
- "What is this?" line (`AskWhatIsThis`) on: Ask, Flight Recorder, Verified Examples (list + detail), To-fix detail, Usage & Budgets, Settings, Guide.
- Browser checks: an example in Waiting for review → Yes / No buttons work (No asks for a note); "Change who gets it" opens the scope choice; the suggest switch + topic saves (a verified "every brand" example); Technical details → Re-check now; each Ask screen shows its "What is this?" line (light and dark).

## Final state

Commits on `feature/CS-1362-dashboard-ask-caboodle` (not pushed): `4e0429a` merge develop, `2849880` real backend + contract fixes, `504105e` Ask screen, `818e369` F3 credits, `0ff1528` simpler screens.
Final gates: `npx tsc --noEmit` clean; `npx eslint src` 0 errors / 14 warnings (the develop baseline, none in Ask files); `yarn build` green; unit tests: none (no test framework in this repo — CLAUDE.md "Testing"; adding one needs the owner's approval). CLAUDE.md and SESSION_LOG.md updated per the repo's protocol in each step.

### Owner decisions / questions (all)
1. FE-updates admin item 8 (hide the Ask menu from Platform Staff) not done: Working Rule 16 needs explicit approval for declarative gating.
2. Contract: `GET sessions` / `sessions/{id}` don't return the conversation's organization → reopening keeps the current "Ask as"; a follow-up for another scope starts a new conversation (the screen says so). Proposal: add `organizationID`/`organizationName`, optionally filter the list by the `OrganizationID` header.
3. Contract: brokerage brand filter offers active connections only; confirm suspended ones are refused.
4. No pinned-reports page, prompt gallery or saved-names page in the admin panel (the app has them, but platform admins can't open the app): pins/prompts made here can't be seen here. Build them in admin? (D243's list included them.)
5. Charts not drawn (tables only, the admin convention).

## Follow-ups (coordinator, 2026-11-30)

Answers received: organizationID now on sessions (BE `2a70889a3`); brokerage brand filter = active connections only (confirmed); build pins / prompt gallery / saved names in admin; don't hide the menu from Platform Staff yet (owner asked); add charts if straightforward.

| Commit | What |
|---|---|
| `bff2a42` | Reopening a conversation switches "Ask as" to its `organizationID` (null = All of Caboodle) and a brokerage's `brandID`, without starting over (`lastScopeKey` moved first), so follow-ups continue it. History items say who they were asked as. The notice stays for what the picker can't express (an organization no longer active; an old All-of-Caboodle conversation with a brand). |
| `c2286f1` | Charts: `AskDataTable` opens in the server's view (`block.chart`), "Show as chart / Show as table" toggle, hidden unless chartable. `helper/askChart.helper.ts` copied from the app (imports adapted), `AskDataChart.tsx` (ECharts via `next/dynamic`, light/dark inks). Applies to every answer view (Ask, to-fix, examples, pins). The "Shown to the user as a bar chart" note is gone. |
| `d9f3a68` | Rail views (`?view=`): Ask, Prompt gallery, Pinned reports, Saved names — all under the same "Ask as" headers. **Pinned reports**: list, render on fresh data, delta chip, data note (never 0), problem + Refresh, broken + "Re-ask to repair" (admin also sees `brokenDetail`), period switch, rename, delete. |
| `6b0f3b1` | **Prompt gallery**: tabs (Organization + Caboodle's starters, Mine, Shared with me, Pending review when `canReview`), fill-in pills (select / type-ahead over `prompts/values` / date range / text), Run (new conversation with `promptId`; a `{brand}` pick moves "Ask as" to that brand and asks under it), Approve / Reject with note, Edit / Delete. Editor: title, one question box with `{fill-ins}`, More options (type, label), Improve with AI (before/after, Use this / Keep mine, Make it a fill-in), sharing as one choice (members via support access); private only under All of Caboodle. **Starts from each fill-in's `saved`** (D239; the app's editor still doesn't). |
| `d97fc9e` | **Saved names**: the organization's then Caboodle's names, Remove (`canRemove`), Add a name (`canAdd`; word + type + record from `prompts/values`). |

Gates after the last commit: `npx tsc --noEmit` clean; `npx eslint src` 0 errors / 14 warnings (develop baseline, none in Ask files); `yarn build` green; no unit tests (no framework).

### Browser checks for the follow-ups
1. Reopen a conversation asked as an organization while "Ask as" is All of Caboodle → the picker switches to it (and the brand for a brokerage), the conversation stays, a follow-up continues it (no notice).
2. An answer with a bar/line/pie default opens as a chart; "Show as table" / "Show as chart" switch; a non-chartable result has no toggle; dark mode inks.
3. Rail views: Prompt gallery / Pinned reports / Saved names each follow "Ask as" (switch organization → lists change).
4. Pins: pin an answer, see it under Pinned reports; Refresh, period switch, rename, delete; a broken pin's Re-ask.
5. Gallery: New prompt as an organization (each visibility), Improve with AI (costs ~$0.0001), Run (with a `{retailer}` type-ahead and a `{period}`), edit an approved organization prompt's title only → it stays approved; Pending review → Approve / Reject.
6. Saved names: Add a name (as an organization and as All of Caboodle → "every organization"), Remove.

### Still open
- Hiding the Ask menu from Platform Staff: waiting for the owner (not done).
- caboodle.web's prompt editor still starts from `choices`/`default`, not `saved` (FE-team item, not this repo).

## Last round — backend "2026-11-30 (evening)" (commit below)

- **Verified answer** mark (`done.reused` / history `reused`) on the Ask screen, in history and on the to-fix detail; the to-fix list tags reused items; the trace (live and saved) says a verified answer was reused above the steps (the server's first step is "Reusing a verified answer"); Flight recorder → Questions tile hint counts `questions.reused`.
- **Verified follow-ups**: `suggestions.verified` / history `verifiedSuggestions` first, tagged "Verified" (each suggestion once, whether or not the server also lists it in `suggestions`).
- **Settings**: "Reuse verified answers" (`reuseVerifiedExamples`), on by default, sent on every PUT.
- **Guide**: how-to entries (How-to tag, "Who can do it", numbered steps; `screenFiles` under Technical details), kind filter All / Explanations / How-to; the 6 new topics come from `topics`.
- F4 needs nothing here: a `chart: "table"` / `chartable: false` block simply has no chart toggle.
- Menu for Platform Staff: still not hidden (owner hasn't answered).
- Gates: tsc clean; `npx eslint src` 0 errors / 14 warnings (baseline); `yarn build` green.
- Browser checks: ask a starter worded as a verified example → "Verified answer" mark + trace note; a verified follow-up chip shows first with "Verified"; Settings switch saves; Guide → How-to filter shows steps and "Who can do it"; Flight recorder Questions hint shows the reused count; a reused to-fix item shows the tag.
