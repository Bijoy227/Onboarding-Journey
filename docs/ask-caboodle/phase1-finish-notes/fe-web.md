# FE web (caboodle.web) — Ask Caboodle for members, 2026-11-30

Worktree `D:\Fork\Caboodle FE Repository\caboodle.web-ask-caboodle`, branch `feature/CS-1362-dashboard-ask-caboodle` (was `a8d1d379`). Nothing pushed.

## Commits (oldest first)

| Commit | Step |
|---|---|
| `76ad4651` | 1. Merge `develop` (74c4bc7a). Conflicts: CLAUDE.md, SESSION_LOG.md (both kept), globals.css (both appended blocks kept), BrokerDashboard.tsx (`AskCaboodleBar` + `DestinationGridSkeleton` + `isPipelineVisible`), ModuleRouteGuard.tsx (Ask bypass moved inside develop's `isOpen(path)`, `isPlatformAdmin` in its deps). tsc, lint, build green. |
| `fb94e88b` | Three develop suites the merge broke: `ModuleRouteGuard.test` (guard now calls `useAccess`; mocked, plus 2 Ask cases), `BrandDashboardLoading.test` (mocked the deleted `DashboardAskInput`), `BrokerDashboardLoading.test` (bar needs the router; mocked). |
| `bb8bc0da` | 2. `USE_ASK_CABOODLE_MOCK = false` (mock kept: its own suite uses it, and a local review). Also the open app items of FE-Updates 2026-11-16 / 11-17: plain-text 404 bodies and 409 limit keys (`showAskErrorNotification`), UTC days for `resetsAt`/`renewsOn` (`formatUtcDay`), saved names `entityID`/`brandID`, "Some figures or statements …" note, "Correcting what didn't match the data", a 403 on `POST ask` shown as information. |
| `643c7630` | 3. Members: shown where `useModuleAccess` has `ask-caboodle`; every 403 (`messages.Access`) is a calm `EmptyState` in the server's words on the screen, and the dashboard section hides; brokerage own page: scope "All your brands" + native select of brands granting the module (sends `BrandID`); a conversation keeps its brand for follow-ups; brand / organization / route-brand change starts a new conversation; reopening a conversation moves the picker to its brand; history rows name their brand; history and pins stay across all brands. |
| `3440ce32` | 4. "Show as chart" / "Show as table" button (replaces the Table / Chart segmented switch), rows already received; tables over 25 rows fold open and shut. |
| `7ae9010a` | 5. Waiting visuals: current step from `step` / `tool-start` (trail without "Thinking"), running track, table skeleton from `present_answer`'s `tool-start` until the text is typed (fades in 300 ms late so a clarify never flashes it). Reveal order unchanged. Mock now plays `present_answer`. |
| `39ef4523` | F3 credits + `organizationID` (see below). |
| `dc1dfc67` | CLAUDE.md bullet + SESSION_LOG entry. |
| `1397a479` | Credits beside the answer's time; "credits left" only when `monthlyCredits` is set. |
| `4a233428` | Organization admins' "Ask Caboodle usage" tab (see below). |
| `aa29de45` | Verified answers and verified follow-ups (see below). |

6. Platform admins: unchanged (guard bypass kept; IAM guards still send them to `/use-admin-app`).

## Credits (F3) and organizationID

- `done.credits` / history `credits` shown small at the end of each answer's actions, beside its time ("2:05 PM · 38 credits"; "Nov 28, 9:30 AM" for older); nothing when absent. No tokens or dollars anywhere in the app (they never were drawn).
- Rail usage footer: "21,580 credits left this month · of 25,000" (from `GET usage`), only when `monthlyCredits` is set, above today's questions; month-stopped copy now says credits.
- The organization admin's usage page (credits per member) does not exist in caboodle.web (never built here); nothing changed for it.
- `costBreakdown` not drawn (platform-admin only; admin panel's job).
- Sessions' `organizationID`: a conversation reopened from another org is named in history and by the box ("Asked in Acme Foods. A follow-up here starts a new conversation."), and its follow-ups start a new conversation.

## Organization admins' usage page (`4a233428`)

- A tab of the Organization area: `/{org}/organization/ask-caboodle-usage`, "Ask Caboodle usage", only for `organization.update` holders, only in the organization's own area (not a connected brand's: the endpoint reads the selected organization), and not in Production (like the dashboard section).
- "What is this?" line; two tiles: questions today (used of the pool, left; "No daily limit"), credits this month (used of the allowance, left, renewal day; "This month's credits are used. They renew on …" when stopped; "No monthly limit").
- "By member" table for a quick range (This month default, Last month, Last 30 / 90 days, This year; UTC days, both ends): member (name, or the email only when no name), questions, credits, the server's totals row; an empty period says so. No dollars, tokens or model.

## Verified answers (FE updates 2026-11-30 evening)

- `done.reused` / history `reused`: a small "Verified answer" mark beside the answer's time and credits. The "Reusing a verified answer" step shows as the working label when it arrives.
- `suggestions.verified` / history `verifiedSuggestions`: verified follow-ups first, with a "Verified" tag; a click asks the text exactly as written.
- No-table answers (F4): checked that an answer with text only shows no table, no skeleton after `present_answer` ends, and no Pin (Pin needs a table or a headline, per the contract).

## Verification

- `tsc`: no errors in `src` (test files show only the repo-wide jest-dom matcher typings, as before).
- `next lint`: 0 errors. `yarn build` (env production): green after every step.
- Jest: all Ask suites green (170 tests in `ask-caboodle` + mock, plus the guard, dashboard-loading, apiError and error-handler suites). Full run on `dc1dfc67`: 487 suites, 475 passed; the 11 other failures were timeouts under load and all pass re-run (244/244, `--maxWorkers=2 --testTimeout=30000`). Pre-existing, not from this branch: `noBareWorkspaceLinks.test.ts` fails on Windows path separators (files untouched here); a handful of suites time out only under the full parallel run (`ProfilePage`, `PromotionalManagementRows`, `NotifyBrandsModal`, `FileExplorer*` …) and pass alone.

## For the owner to check in a browser (real backend, a member account)

1. With "Organizations can ask" OFF: the dashboard has no Ask section; `/{org}/ask-caboodle` shows the calm notice "Ask Caboodle isn't open to organizations yet."
2. Switch ON, a brokerage member with 2+ brands holding the module: the scope select ("Ask about") in the composer, its look in light and dark (native `<select>` in the pill; the open list is the OS's), a question for "All your brands" (one row per brand) and one for a picked brand; changing the brand mid-conversation starts a new one; history rows show the brand.
3. A brand company member: the chip names the brand, no select.
4. A member without the module on the brand route: redirected by the guard; on the org page the screen is hidden when no brand grants it.
5. The waiting visuals on a real stream: step labels as they change, the trail, the running track, the table skeleton appearing at "Preparing the answer" and staying until the table fades in; a clarify answer should show no skeleton flash.
6. "Show as chart" / "Show as table" on a chartable answer; "Show all N rows" / "Show fewer rows" on a long table.
7. Credits under an answer and "credits left this month" in the rail; after an answer the rail refreshes.
8. An organization admin: Organization → "Ask Caboodle usage" (tiles, the period select, the member table); a member without `organization.update` doesn't see the tab.
9. A reused verified answer: the "Verified answer" mark; a verified follow-up chip with its tag.
10. A member in two organizations: reopen a conversation from the other org (if `GET sessions` lists it) and check the note and that the follow-up starts a new conversation.

## Answered by the coordinator (2026-11-30)

- `GET sessions` lists all the person's conversations across organizations (each with `organizationID`): handled (history names the other organization; follow-ups start a new conversation).
- 0 credits left when overspent is right; IAM's module refusal text as the notice title is fine.

## Unclear in the contract

- No credits message for "Improve with AI" in the app (it draws on the month too; nothing in the contract to show per use).
