# Ask Caboodle — owner's check, start to finish (2026-12-11)

One pass through everything, in the order a new customer would meet it. Each line is one check: do it, compare with "Should", and send feedback by number ("U7: no credits under the answer"). The screens are explained in the [admin manual](ask-caboodle-admin-manual.md) (A checks) and the [user guide](ask-caboodle-user-guide.md) (U, O, B checks); check those texts too.

**Cost.** About 35 questions at roughly $0.03–0.04 each: about $1.50 from the Claude balance. Pins, history, the gallery and the admin screens are free.

## 0. Setup

Run the **Ask Caboodle worktrees**, not the CS-1276 or Import Wizard ones. CS-1276's app has the 2026-12-06 revert (no new Ask Caboodle screens), and neither its admin panel nor Import Wizard's has the Ask Caboodle screens.

| Part | Folder | Branch / commit | Port |
|---|---|---|---|
| API | `D:\Fork\Caboodle BE Repository\caboodle.backend-ask-caboodle` | `feature/ask-caboodle` `4dd650dc2` (develop merged, guide and catalog synced, your 58 approvals committed, 2026-12-11) | 5000 |
| App | `D:\Fork\Caboodle FE Repository\caboodle.web-ask-caboodle` | `feature/CS-1362-ask-caboodle-restore` `ac063030` (from develop, 2026-12-11) | 3001 |
| Admin panel | `D:\Fork\Caboodle FE Admin Repository\caboodle.admin-ask-caboodle` | `feature/CS-1362-dashboard-ask-caboodle` `f23faa2` (develop merged 2026-12-11) | 3005 |

Start them as in the [demo runbook](ask-caboodle-demo-runbook.md) §1–§3, but on ports 3001 and 3005: each worktree's `.env.development.local` sends sign-in back to those ports. Use `npx next dev --webpack -p 3001` for the app (web `develop` is Next 16 now) and `npx next dev --webpack -p 3005` for the admin panel, not `yarn dev`. These ports don't clash with the CS-1276 or Import Wizard dev servers on 3000/3004. The API reads the Claude key from the Windows `ANTHROPIC_API_KEY`.

Database `caboodle_dev` (checked read-only today): at the Ask branch's last migration (`AddAskCaboodleGuideReviews`, applied 2026-12-11 for approving guide entries in the panel, D302); **Organizations can ask** on, **Reuse verified answers** off, **Search the web** off, 20 questions per conversation, 50 a day for platform admins. The API build includes your uncommitted `guide.yaml` approvals (80 of 90), so the Caboodle Guide screen shows them as approved.

Use separate Chrome windows (or profiles) for the app and the admin panel: both run on localhost and would sign each other out. The app's login takes `?email=`.

**Accounts** (local copies). The emails are in the chat, not in this file.

| Who | Where |
|---|---|
| Platform admin | Admin panel |
| Brand member: Bubbies Ice Cream, *Brand Member* | App |
| Brand organization admin: Bubbies Ice Cream, *Organization Admin* | App |
| Brokerage member: Caboodle Admin, *Broker* (connected to Bubbies, Rise & Puff, …) | App |

The data ends around September 2026, so name the months.

## A. Admin panel (platform admin)

| # | Do | Should |
|---|---|---|
| A1 | Open the left menu, **Platform → Ask Caboodle**. | Six items: Ask, Flight Recorder, Verified Examples, Usage & Budgets, Settings, Caboodle Guide. |
| A2 | **Settings**. Switch **Search the web** on, **Save changes**. | Values as in Setup; "Last changed …" updates. |
| A3 | **Ask**, Ask as **All of Caboodle**: "Which organizations have Ask Caboodle switched on?" | A table of organizations; Scope / Period / Source; cost line with $ and credits. |
| A4 | **Run trace** on that answer; open one call. | Steps and Time meters, the query, and totals with tokens, cost and model. |
| A5 | Thumbs down → **Wrong number** → a note → **Send**. | "Feedback sent"; the item appears in **Flight Recorder → To fix** (A13). |
| A6 | Ask as **Bubbies Ice Cream**: "How many cases did we ship in September 2026, and how does that compare to September 2025?" | A new conversation; a headline figure with the change. |
| A7 | **Pin** it with period **Last quarter**, then open **Pinned reports**. | The card runs; switch the period; **Refresh** works. |
| A8 | "How are we doing at Fresh?" → pick a choice → **Remember**. | Choices first; after the pick an answer; the name shows in **Saved names** for this organization. |
| A9 | "How do I invite a colleague to our organization in Caboodle?" | Steps in the app; Source names the Caboodle guide. |
| A10 | Ask as **Caboodle Admin**, no brand: "Which of my brands shipped the most cases in September 2026?" | One row per brand. |
| A11 | **New question** → **Search the web** on → "What are the latest trends in frozen dessert sales in US grocery?" | Banner "public web sources", a **Sources** list; a globe beside it in history. |
| A12 | **Prompt gallery**: **Run** a "Suggested by Caboodle" card; then **New prompt** with {retailer} and {period}, **Improve with AI**, **Save prompt**, **Run** it. | Each run is a new conversation; the prompt lists under **Mine**. |
| A13 | Under A6's answer: **More** (⋯) → **Propose as example** → **Verified Examples → Waiting for review** → open it → confirm. | It moves to **In use**. |
| A14 | **Flight Recorder**: Overview, To fix, Test runs. | Today's questions and costs; A5's item in To fix. |
| A15 | **Usage & Budgets**: Usage by user; Budgets. | Your questions under "Caboodle platform admins"; Bubbies' budget row. |
| A16 | **Caboodle Guide**: filter **Not yet reviewed**, then **How-to**. | 32 not reviewed: your 58 approvals in; the 10 approved entries reworded after develop merge 8 (D303) and the 12 changed when the how-tos were re-read against the screens (D304) are back to draft for you to approve again; entries grouped by topic. |
| A16a | On a not-reviewed entry select **Approve**; then **Back to draft** on the same entry. | Approve: the badge says Approved with today's date, and a line says "Approved by {you} on …"; the header count drops by one. Back to draft asks first, then the line says "Put back to draft by {you} on …". |
| A17 | **Platform → Module Settings → By organization → Bubbies Ice Cream**. | Ask Caboodle lines: Questions per day 20, Monthly budget $25, Stop at the monthly budget on. |
| A18 | History: reopen a Bubbies conversation; rename it; delete another. | **Ask as** switches to Bubbies; rename saves; delete asks first. |

## U. App, Bubbies Brand Member

| # | Do | Should |
|---|---|---|
| U1 | Dashboard. | "Your data has answers. Ask away.", a box "Ask Caboodle about Bubbies Ice Cream", 3 suggestions. |
| U2 | Click a suggestion. | The Ask screen opens and answers it. |
| U3 | Look at the screen. | Left panel (New question, 4 views, history, credits left of 25,000, questions left today of 20); the brand's name under the box; no **Search the web**. |
| U4 | "How much did we ship to Albertsons in Q3 2026?" | The answer; time · credits under **More** (⋯); no dollars or tokens anywhere. |
| U5 | **Show as chart** / **Show as table**; on a long table **Show all N rows**. | They switch and fold. |
| U6 | **View trace** (the list icon under the answer). | **Scope, period and source** at the top; then plain steps only: no query, table names, cost or model. |
| U7 | Thumbs down: the reasons. | Known: the app says "Wrong entity"; the admin panel says "Wrong retailer, product or brand". Your call which. |
| U8 | **Pin** → **Pinned reports**. | As A7; the card's ⓘ shows its question, scope, period and source. No **Propose as example** under **More** for members. |
| U9 | **Prompt gallery → New prompt**, **My organization**, save. | "Prompt saved", "An organization admin reviews it…"; under **Mine** as Waiting for review. |
| U10 | **Saved names → Add a name** ("TJ" → Trader Joe's, Retailer). | Listed as **Your organization**. |
| U11 | "What is the weather forecast for next week in Chicago?" | **Not answerable from Caboodle data**, with What it would need / What is available now. |
| U12 | "How did Rise & Puff sell at Whole Foods in September 2026?" | No Rise & Puff figures: Bubbies can't see another brand. |
| U13 | "Who are the members of our organization?" | No member list: that is for admins (O3). |
| U14 | Ask a broad question and click **Stop** at once. | "Stopped. … counts toward today's limit", **Ask again**. |
| U15 | Rename, delete, reopen a conversation. | As in the guide; history refreshes. |

## O. App, Bubbies Organization Admin

| # | Do | Should |
|---|---|---|
| O1 | **Organization → Ask Caboodle usage**. | Questions today, Credits this month, By member with U's questions and credits; the period box works. |
| O2 | **Prompt gallery → Pending review** → U9's prompt → **Approve**. | It moves to **Organization**; the member sees it there too. |
| O3 | "Who are the members of our organization and their roles?" | Names and roles; no emails or phone numbers. |
| O4 | As the member (U account): confirm the Organization page has no **Ask Caboodle usage** tab. | Admins only. |

## B. App, Caboodle Admin brokerage member

| # | Do | Should |
|---|---|---|
| B1 | Dashboard. | "Ask Caboodle about your connected brands". |
| B2 | Ask screen: the **Ask about** box. | **All your brands** plus each connected brand with the module. |
| B3 | All your brands: "Which of my brands shipped the most cases in September 2026?" | One row per brand. |
| B4 | Pick Bubbies in **Ask about**. | A new conversation; history rows name their brand. |
| B5 | Open Bubbies inside the brokerage, then its `…/ask-caboodle` (or its dashboard box). | Scope is Bubbies, no picker. |

## S. Switches and limits (admin panel changes, app checks; put each back)

| # | Do | Should |
|---|---|---|
| S1 | Settings: **Organizations can ask** off. App as U. | No dashboard section; the Ask screen shows the calm notice in the server's words. Switch back on. |
| S2 | Module Settings, Bubbies: **Questions per day** = today's count + 1. Ask twice as U. | The second: "Today's questions are used. They reset on …". Put back **Use the default**. |
| S3 | Bubbies' **Monthly budget** very low (for example $0.01), stop on. Ask as U. | "This month's Ask Caboodle credits are used. They renew on …"; the rail says so too. Put back. |
| S4 | Settings: **Reuse verified answers** on. As U, ask A13's question word for word. | A **Verified answer** mark. Switch back off. |
| S5 | Optional: Rise & Puff's **Modules** tab, Ask Caboodle off; app as a Rise & Puff member. | No section; the `/ask-caboodle` address is refused. Put back. |

## N. Not covered yet (expected, for the knowledge update later)

| # | Ask (as U) | Today |
|---|---|---|
| N1 | "How do I import a file with the Import Wizard?" | No steps (no guide entry yet). |
| N2 | "Show my distributor sales records from other distributors than KeHE and UNFI." | Not answerable (not on this branch). |
| N3 | "What does the Retail Sales Report show?" | Not answerable (not on this branch). |

## Already known (no need to report again)

- App: the thumbs-down reason "Wrong entity" (U7).
- App: after an organization admin saves an organization prompt, the notice still says "An organization admin reviews it…", though an admin's prompt is approved at once.
