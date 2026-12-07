# Import Wizard — Pilot checklist

**Date:** 2026-11-25 (P11, IW-D54), refreshed after P15 · **For:** the owner, and DevOps for step 3 · **Admin guide:** [import-wizard-admin-guide.md](import-wizard-admin-guide.md)

The wizard ships **switched off**. Pushing the branches, opening the PRs, and switching it on in an environment are the owner's steps.

---

## 1. How it ships (P11-1)

The backend branch `feature/CS-1292-import-wizard` was cut from `feature/ask-caboodle` (IW-D12). It is the local `feature/ask-caboodle` (`0d09ed0e3`) plus the wizard's 40 commits (up to `d3eef8376`). **Neither branch is pushed.**

- **The wizard follows Ask Caboodle.** Open its backend PR to `develop` after Ask Caboodle's next merge there. Then only the wizard's own commits are left in it.
  - Merging `origin/develop` (as last fetched, `e68c923dc`, 2026-11-24) into the wizard branch is clean. This was checked again after P15 with `git merge-tree`, without touching a tree.
- **Why not on its own:** taking the wizard's commits onto `develop` without Ask Caboodle conflicts on the model snapshot. Worse, the wizard's 5 migrations carry Ask Caboodle's tables in their snapshots. Splitting means rebuilding those migrations (size M), so do it only if the wizard has to ship first.
- **The admin screens** (caboodle.admin, `feature/CS-1292-import-wizard`, up to `652e77c`) are 11 commits on `origin/develop` and merge cleanly. **Their PR goes after the backend**, because they call the wizard's new endpoints.

## 2. What the release brings

| Part | What |
|---|---|
| **Imports** | 13, each off until an admin switches it on: Contacts, Simple promotions, Retailers, Distributors, Regions, Categories, Banners, Delivery methods, Distributor DCs, Retailer regions, Banner SKUs, Price lists and Product specs |
| **Database** | 5 migrations, applied by the Migrator as usual: `20261122143458_AddImportWizard`, `20261122152648_ImportWizardSessionStatusConcurrency`, `20261123095838_AddImportWizardSavedRecords`, `20261123142703_AddImportWizardAiSummary`, `20261123173143_AddImportWizardCleanup`. They add tables in the `DataHub` schema only; none since P11. No data is seeded: without a settings row the wizard is **off** |
| **Settings** | None needed. The limits, models and cleanup schedule are defaults in code (`ImportWizardSettings` can override them). Claude uses Ask Caboodle's key (`IntelligenceSettings:ClaudeApiKey`, set per environment as `IntelligenceSettings__ClaudeApiKey` since Ask Caboodle's F9; where it is empty, `ANTHROPIC_API_KEY`); without a key, AI is off and the wizard matches columns by name |
| **Background jobs** | Hangfire: the file analysis, the import, Claude's deal suggestions, and an **hourly cleanup** (expires inactive imports after 14 days and removes their files; error reports go after 7 days) |
| **Files** | S3, under `imports/wizard/{import}/` in the environment's bucket |
| **Who can use it** | Platform admins only, never in support access. Each import also needs the target's own import permission |

## 3. Steps per environment

1. **Deploy the backend.** The migrations run, and the wizard is off.
2. **Deploy caboodle.admin.** "Import Wizard" appears under *Data*. While the wizard is off, its list page says so and links to Settings.
3. **DevOps: the S3 rule (L7, P11-3).** Send them the request in §4. It is a safety net behind the cleanup job; the pilot can start before it's in place, but production needs it.
4. **Check the Claude key** reaches Haiku 5.5 and Sonnet 5.5. It's the key Ask Caboodle already uses.
5. **Check Ask Caboodle's alert list** has the right people. The wizard's budget warnings go to the same list.
6. **Switch it on:** *Import Wizard → Usage & settings → Settings*: the wizard on, Claude on, Messy files on, the monthly budget ($25 by default), warnings at 50 / 80 / 100 %. Then the imports, in two rounds:
   - **First:** Contacts, Simple promotions and the lists Caboodle shares or links (Retailers, Distributors, Regions, Categories, Banners, Delivery methods, Distributor DCs, Retailer regions, Banner SKUs).
   - **After a first good file of each:** Price lists and Product specs. They change a brand's prices and products, a new price re-prices promotions, and a new product gets an empty price at each of its brand's distributors and a Not Active SKU at every banner.
7. **A first import with a known file:** a contacts file a person has imported before. Check the counts on the Preview against what you expect, import, then open the brand's contacts. For Price lists and Product specs, start with one brand's file and check the brand's prices or products afterwards.
8. **Watch:** *Usage & settings → Usage* (spend, calls, imports with AI) and *Imports* (each import's history and AI calls).

## 4. Request to DevOps (L7)

> **S3 lifecycle rule for the Import Wizard.** In each environment's bucket, please add a lifecycle rule on the prefix `imports/wizard/` that **expires objects 30 days after creation** (current versions; also noncurrent versions after 1 day if the bucket is versioned, and incomplete multipart uploads after 1 day). The app removes these files itself after 14 days without activity; the rule only catches anything it misses. No other prefix is affected.

## 5. Open before or during the pilot

| Item | Status |
|---|---|
| **Claude's deal suggestions** (simple promotions) | Haiku 5.5 for the pilot (P11-6). The owner's marks on 69 held deals ([sample files review](import-wizard-sample-files-review.md), P10) decide whether they move to Sonnet 5.5. The person reviews every suggestion, so the pilot doesn't wait |
| **Security items found outside this ticket** (P11-5) | F1 (`datahub/import/unified/retailer` and `/store` are anonymous and write data), F2 (`banners/promorules/import` has no auth attribute) and F4 (the webcrawler's committed `.env.*` files) are high risk and not part of the wizard. **For the owner to raise as tickets**; see [import-wizard-followups.md](import-wizard-followups.md) §1 |
| **Rejected rows on a blocked preview** (L35) | When more rows are rejected than allowed, the import stays on the recipe and shows the counts, not the rows' reasons. Not a blocker; showing them is L35 |
| **The importers' own limits** (L28–L34) | Names the importers can't tell apart, products they can't price, UPCs matched across brands. The wizard refuses or warns about each; fixing them is for the importers' owners. Not blockers |
| Follow-ups | Reviewed in [import-wizard-followups.md](import-wizard-followups.md) §3. Before the pilot: L27 (fixed in P11) and L7 (above) |

## 6. When the pilot counts as proven (P11-7)

All three:

- **10 real imports** by platform admins through the wizard;
- **no wrong record** found afterwards (a wrong brand, a wrong person, a value in the wrong field);
- **AI spend within the monthly budget.**

Then the brand rollout (follow-up L6: brand users importing their own data, a per-organization AI switch, the AI notice on upload, the per-organization daily cap) follows. Its plan is P16 in the [plan](import-wizard-plan.md) (approved 2026-11-26, IW-D59): every import on the brand pages; the broker pages are P17.
