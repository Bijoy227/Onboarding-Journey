# Import Wizard

An AI-assisted import:
1. The user uploads their own CSV or XLSX, however messy.
2. Claude studies the file and proposes a **recipe**: where the table is, which rows to skip, which column feeds which field, and how values are converted. Claude never produces the row data itself.
3. The user approves the recipe.
4. Caboodle's own code applies the recipe to every row. Checks reconcile rows and totals, and the result is written in the exact template layout.
5. The **existing** importer runs on it, unchanged.

The approved recipe is saved, so the next file with the same layout needs no AI call.

**Status (2026-12-07): paused (IW-D65) except Distributor Sales Records (P19, IW-D66).**
- **Jira: CS-1292.** 23 imports are built (P0–P18, except P18d): master data, the brand pages, the brokerage pages and Simple promotions. All are committed and tested, and all are **switched off**.
- **Now: Distributor Sales Records** (KeHE and UNFI data combined): [the plan](import-wizard-dsr-plan.md) (P19), approved with all recommendations (IW-D66). P19a committed (BE `b108f5e5b`); P19b committed (BE `ee3bddac9`); P19c committed (BE `da9ffa8d7`); P19d committed (BE `947c6d23e`, `362178d4f`; caboodle.web `22cd05fd`, `cae57499`; caboodle.admin `251a4a1`), browser run passed; P19e free part committed (BE `77ce2fa0b`); the paid check waits for the owner's real KeHE and UNFI files.
- **develop merged into the BE branch on 2026-12-07** (BE only; merge `5ba1879b4`, sync `c9cd00e15`; not pushed; IW-D67). Banner SKUs and Price lists are out of the wizard's list until they follow develop's templates (L52); contacts' new required fields: L53.
- **Ask Caboodle merged into the BE branch on 2026-12-07** (merge `0306e6a38`, syncs `70313a7de` and `4d9781079`; not pushed; IW-D68). The whole suite is green again (L54 closed).
- **Local `caboodle_iw` was reset on 2026-12-06:** no wizard settings, modules, AI rows or test imports. The switches as they were are in IW-D65. On 2026-12-07 it got develop's and Ask Caboodle's migrations (none pending), and every wizard database test passes on it (BE `23f734625`; plan §8).
- **Paused items:** see the plan, §8 "Paused".
- **Platform admins import for an organization** ([the plan](import-wizard-admin-for-organization-plan.md), P20, approved 2026-12-07, IW-D69). In the admin panel: import → organization that fits it (brands only for Distributor Sales Records) → distributor → file, then the brand pages' flow. Built on the CS-1276 branch:
  - **P20a, BE:** `8c0a40294`, `ac17e1e81`, `676141e12`;
  - **P20b, caboodle.admin:** `f8ce956`;
  - **P20c, caboodle.web:** `8d867703`.
  - **P20d, the browser run:** prepared, not run yet. It needs the owner signed in (plan §10).

## Files

| File | What it holds |
|---|---|
| [import-wizard-plan.md](import-wizard-plan.md) | **The implementation plan:** how to work, facts checked in the BE, architecture, packages P0–P18, milestones, risks, status and what is paused. Start here in a new session |
| [import-wizard-dsr-plan.md](import-wizard-dsr-plan.md) | **P19, Distributor Sales Records:** how KeHE and UNFI files are saved today, which columns come from the file and which are worked out, the packages and decisions |
| [import-wizard-admin-for-organization-plan.md](import-wizard-admin-for-organization-plan.md) | **P20, platform admins import for an organization:** which imports need a brand or a brokerage, the admin flow, the backend approach, packages P20a–P20d and decisions P20-1 to P20-9 |
| [import-wizard-qa-run-2026-12-14.md](import-wizard-qa-run-2026-12-14.md) | **QA run before staging QA (2026-12-14):** the two reported bugs and 9 more fixed on `fix/CS-1276-import-wizard-qa` (local), what was tested, what the owner decides, the state left on caboodle_iw |
| [import-wizard-qa-run-2026-12-19.md](import-wizard-qa-run-2026-12-19.md) | **Role run (2026-12-19):** admin and brand user with complex files (brokerage not run); bug F-01 (Threshold recipes) and 10 smaller findings; the first-sale side effect that made 60 items Active; real rows sent to Claude once; cleanup |
| [import-wizard-qa-guide.md](import-wizard-qa-guide.md) | **For QA, testing on staging (2026-12-19):** setup, test cases for Distributor Sales Records and Retail Sales Records, known items not to file, and what isn't on staging yet |
| [import-wizard-pilot-checklist.md](import-wizard-pilot-checklist.md) | **Before the pilot (P11):** how it ships with Ask Caboodle, what the release brings, steps per environment, the DevOps request, open items, when the pilot is proven |
| [import-wizard-admin-guide.md](import-wizard-admin-guide.md) | **For platform admins:** switching it on, one import from start to finish, saved recipes, what Claude sees and costs, what to do when it says no |
| [import-wizard-sample-files-review.md](import-wizard-sample-files-review.md) | What the owner's five real files hold, what the wizard can extract, the promotions analysis, and the design changes that came from it (IW-D18–IW-D23). Structure only, no customer data |
| [import-wizard-questions.md](import-wizard-questions.md) | Every question by category, with the recommendation and the **owner's answer** (2026-11-22) |
| [import-wizard-followups.md](import-wizard-followups.md) | Items deliberately left for later, and issues found outside this ticket. Tracked here; no Jira tickets are created |
| [import-wizard-decisions.md](import-wizard-decisions.md) | The agreed approach, the recipe design, the checks, the Claude and sandbox design, the reasoning behind each question, and the decisions log |
| [import-wizard-ai-cost.md](import-wizard-ai-cost.md) | How AI cost is estimated, recorded, capped and reconciled, plus the paid comparison. The platform pays for now |
| [import-wizard-discovery.md](import-wizard-discovery.md) | What the BE, both FEs, the Python crawler and the Python Boilerplate have today, plus answers to architecture §20 |
| [import-wizard-architecture-v2.md](import-wizard-architecture-v2.md) | The proposed architecture as received. Unchanged; deviations are recorded in the decisions file |

## Related

- **CS-1276 generic DSR upload analysis:** `D:\Fork\Caboodle BE Repository\caboodle.backend\caboodle\docs\business\CS-1276-generic-dsr-upload-analysis.md`. It is untracked in the BE working tree. It overlaps heavily with this work; see decisions IW-Q2.
- **Ask Caboodle docs:** [../ask-caboodle/](../ask-caboodle/). The price list and the budget pattern come from there.

## Working setup

- **BE:** the worktree `D:\Fork\Caboodle BE Repository\caboodle.backend-import-wizard`, branch `feature/CS-1292-import-wizard` from `feature/ask-caboodle` (`0d09ed0e3`); develop merged in on 2026-12-07 (`5ba1879b4`), then `feature/ask-caboodle` (`0306e6a38`).
  - Its own local database is `caboodle_iw`.
  - How to run the API from it: plan §0 item 4. Launchers are in [tools/](tools/).
- **Docs:** this folder, in the main Onboarding-Journey tree with no worktree.
- **FE:** caboodle.admin, the worktree `D:\Fork\Caboodle FE Admin Repository\caboodle.admin-import-wizard`, and caboodle.web, the worktree `D:\Fork\Caboodle FE Repository\caboodle.web-import-wizard`; both on branch `feature/CS-1292-import-wizard` from `origin/develop`.
