# Import Wizard

An AI-assisted import:
1. The user uploads their own CSV or XLSX, however messy.
2. Claude studies the file and proposes a **recipe**: where the table is, which rows to skip, which column feeds which field, and how values are converted. Claude never produces the row data itself.
3. The user approves the recipe.
4. Caboodle's own code applies the recipe to every row. Checks reconcile rows and totals, and the result is written in the exact template layout.
5. The **existing** importer runs on it, unchanged.

The approved recipe is saved, so the next file with the same layout needs no AI call.

**Status (2026-11-25):**
- **Jira: CS-1292.** Contacts, simple promotions, since P12 retailers, distributors, regions and categories, since P13b banners, delivery methods, distributor DCs and retailer regions, and since P13c banner SKUs; for platform admins only, switched off until an admin turns it on.
- **Every package of the [plan](import-wizard-plan.md) is built (P0–P11).** On the owner's real contacts file, Claude's recipes now give all 94 contacts exactly (IW-D53).
- **Next, the owner's steps:** see the [pilot checklist](import-wizard-pilot-checklist.md). Push, then open the PRs after Ask Caboodle's next `develop` merge. Send DevOps the S3 request and switch the wizard on. Mark the 69 held deals, which decide the deal-suggestion model.

## Files

| File | What it holds |
|---|---|
| [import-wizard-plan.md](import-wizard-plan.md) | **The implementation plan:** how to work, facts checked in the BE, architecture, packages P0–P11, milestones, risks, status. Start here in a new session |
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

- **BE:** the worktree `D:\Fork\Caboodle BE Repository\caboodle.backend-import-wizard`, branch `feature/CS-1292-import-wizard` from `feature/ask-caboodle` (`0d09ed0e3`).
  - Its own local database is `caboodle_iw`.
  - How to run the API from it: plan §0 item 4. Launchers are in [tools/](tools/).
- **Docs:** this folder, in the main Onboarding-Journey tree with no worktree.
- **FE:** caboodle.admin, the worktree `D:\Fork\Caboodle FE Admin Repository\caboodle.admin-import-wizard`, branch `feature/CS-1292-import-wizard` from `origin/develop`.
