# Ask Caboodle — User guide

*For people who use the Caboodle app: brand members, brokerage members and organization admins. Written from the finished app screens (caboodle.web, branch `feature/CS-1362-dashboard-ask-caboodle`, `aa29de45`), 2026-12-11; the answer's buttons and notes updated the same day for branch `feature/CS-1362-ask-caboodle-restore` (`acd06dd3`). Not yet checked in a browser. Screenshots are added after the check. Platform admins have their own manual: [ask-caboodle-admin-manual.md](ask-caboodle-admin-manual.md).*

Ask Caboodle answers questions about your Caboodle data in plain English: sales, promotions, trade spend, your products, retailers and distributors, and how to do things in the app. Each answer says what it covers (**Scope**), the dates (**Period**) and where the figures come from (**Source**).

---

## Quick start

1. Open your **Dashboard**. At the top: "Your data has answers. Ask away."
2. Type a question in the box and press **Enter**, or click one of the suggested questions under it. The Ask Caboodle screen opens and starts answering.
3. Wait 10 to 30 seconds. You see what it is doing while it works.
4. Read the answer: the big figure, the text and the table. What the figures cover (**Scope**, **Period**, **Source**) is in the answer's trace (the list icon under it).
5. Ask a follow-up in the same box, or click a question under **Ask next**.
6. Rate the answer with thumbs up or down. Click **Pin** to keep it as a report that updates itself.

**Who can use it.** Your organization needs the Ask Caboodle module, and your role must include it. If you don't see the section on your dashboard, ask your organization admin.

[Screenshot: the dashboard with the Ask Caboodle section at the top]

---

## 1. Where to find it

- **The dashboard section.** The question box at the top of your dashboard. On a brand's dashboard it reads "Ask Caboodle about *brand*". On a brokerage's own dashboard it reads "Ask Caboodle about your connected brands". The three questions under it are suggestions; click one to ask it.
- **The clock button** at the right of the box ("Past conversations") opens the Ask Caboodle screen without asking anything.
- There is no menu item. The address is your organization's address followed by `/ask-caboodle`.

---

## 2. The Ask Caboodle screen

**Left panel**
- **New question** starts a new conversation.
- Four views: **Ask**, **Prompt gallery**, **Pinned reports**, **Saved names**.
- Your conversations, grouped by date. Point at one to see the bin (delete). **Show more** loads older ones.
- At the bottom: credits left this month (for example "21,580 credits left this month · of 25,000") and questions left today (for example "14 questions left today · of 20").

**Middle**
- An empty conversation shows "What do you want to know?", the question box and four suggested questions. **More suggestions** shows the rest.
- Once you ask, the conversation fills the middle and the box moves to the bottom. The title of the conversation is at the top, with the pencil (**Rename**) and **Run trace**.

On a narrow window the left panel is hidden. Click the menu button at the top left to open it.

[Screenshot: the empty Ask screen with the suggested questions]

### What you are asking about

Under the question box, next to **Prompts**, Ask Caboodle shows what your questions are about.

| You are on | What it says | What the answers cover |
|---|---|---|
| A brand company's pages | The brand's name | Your own brand. |
| A brokerage's own pages, with two or more brands that have Ask Caboodle | **Ask about**: **All your brands**, or one brand | All your brands (one row per brand), or the brand you pick. |
| A brokerage's own pages, with one such brand | That brand's name | That brand. |
| A brokerage, inside one brand's pages | That brand's name | That brand. |

**Good to know**
- Picking another brand starts a new conversation. Answers about one brand never mix with another's.
- When you reopen an old conversation, **Ask about** moves to the brand it was asked about.
- Your history and your pinned reports list every brand. Each conversation names its brand under its title.

---

## 3. Asking a question

1. Type in the box. **Enter** sends; **Shift + Enter** starts a new line. Up to 2,000 characters; the count shows when 200 are left.
2. Or click a suggested question.
3. While it works you see its current step ("Looking up…", "Querying…", "Writing"), with the steps already done above it. Click **Stop** to cancel. A stopped question still counts toward today's questions.
4. Ask a follow-up in the same box. Follow-ups keep the conversation's brand and know what was said before.

**Tips**
- Name the months: "in September 2026" works better than "last month" when you mean a specific month.
- Name the retailer, product or distributor the way you'd say it. If Ask Caboodle isn't sure which one you mean, it asks.
- One question at a time works best. A narrow question is faster than a broad one.

### Prompts and the "/" key

Type **/** in the empty box, or click **Prompts** under it, to open "Saved prompts". It lists your prompts and the suggested questions. Type to filter, use **↑ ↓** to choose, **Enter** to insert, **Esc** to close. After inserting, the first word in curly braces, such as {retailer}, is selected so you can type over it. See section 6.

---

## 4. Reading an answer

An answer can come in four forms.

**An answer with figures**
- **The headline:** one big figure that answers the question, with what it is ("Cases shipped · September 2026").
- **Scope**, **Period** and **Source:** what the figures cover, the dates, and where they come from (for example "Distributor sales (KeHE + UNFI)"). On the Ask screen they are at the top of the answer's trace; on the brand home page, under the headline.
- The text, then a table when a table helps. The table marks the **Highest** and **Lowest** values and may end with a **Total** row.
- **Show as chart** / **Show as table** switches between the two when the figures can be drawn.
- Long tables show their first rows; **Show all *N* rows** opens the rest and **Show fewer rows** closes them. A table shows at most 500 rows.

**A question back.** When your question could mean more than one thing ("Fresh" could be several retailers), Ask Caboodle offers two to five choices. Click one; it answers with that choice. It may then offer: *Remember "Fresh" as The Fresh Market for your organization?* Click **Remember** to save the name for everyone in your organization, or **Not now**. See section 8.

**Not answerable from Caboodle data.** The question needs data Caboodle doesn't have. Two boxes say **What it would need** and **What is available now**.

**A how-to answer.** Questions such as "How do I invite a colleague?" are answered with steps from the Caboodle guide. The **Source** says so.

**Notes you may see**
- *"Some figures … couldn't be checked against the data"* (a yellow note). Ask Caboodle checks every figure against the data before showing it; this note names any it couldn't match. Treat those with care, and rate the answer down if they look wrong.
- *"Correcting what didn't match the data"* while it works: it found a slip in its own draft and is fixing it before you see it.
- **Verified answer** (a green mark beside the time): the question was answered the same way as an answer Caboodle's team checked, run again on your own data.
- **Ask next:** follow-up questions to click. Those marked **Verified** are worded like a checked answer.

[Screenshot: an answer with the headline, a table and the row of icons under it]

### The buttons under an answer

A row of icons; hover over one to see its name.

| Button | What it does |
|---|---|
| **Thumbs up** ("Helpful") | Tells Caboodle the answer was good. |
| **Thumbs down** ("Not helpful") | Opens "What was wrong with this answer?": pick **Wrong number**, **Wrong entity**, **Missing context** or **Other**, add a note if you like, and click **Send**. Caboodle's team reviews these. |
| **Copy** | Copies the answer, with its scope, period and source, to paste elsewhere. |
| **View trace** / **Hide trace** | Shows what the answer covers and how it was worked out (below). |
| **Pin** | Keeps the answer as a live report (section 5). Only on answers with a table or a headline figure. |
| **More** (⋯) | When it was asked and the credits it used, for example "2:05 PM · 38 credits". |

### The trace

Click **View trace** under an answer, or **Run trace** at the top while it works. A panel opens on the right: the question, **Scope, period and source**, **Running** or **Finished**, two meters (**Steps** and **Time**), and each step in plain words ("Looking up…", "Querying…", "Reading the Caboodle guide…"). A step that went wrong and was retried says **Retried after an error**. The trace never shows database queries, table names or costs.

### Your conversations

- Click a conversation in the left panel to reopen it and carry on.
- **Rename:** the pencil next to the title. **Delete:** the bin that appears when you point at a conversation. Its questions still count toward your usage.
- A conversation asked in another of your organizations shows that organization's name. A follow-up there starts a new conversation in the organization you are in now.

---

## 5. Pinned reports

**What they are.** Answers you kept. Each time you open one, it runs again on today's data. Opening or refreshing a pin is free: it is not a question and uses no credits.

**To pin an answer**
1. Under an answer with a table or a headline figure, click **Pin**.
2. In **Pin as a live report**, check the **Title**.
3. Choose the **Period**: **The answer's own period**, or one that moves with the calendar (**Last month**, **Last quarter**, **Last year**, **Last 3 months**, **Last 12 months**, **Year to date**, **This year**, **Next year**, **Next 3 months**, **Last 30 days**, **Last 90 days**), or **Fixed dates**.
4. Click **Pin report**. The button under the answer now reads **Pinned**.

**To use them:** click **Pinned reports** in the left panel. Each report shows its figures and "Run …", "Last checked …" and "Pinned …" times. Change the period with the **Period** box; **Refresh** runs it again; the pencil renames it; the bin deletes it (the conversation it came from is kept).

**Good to know**
- Pins are yours only. You can keep up to 50.
- A report marked **Broken** ("This report can't run") stopped working, for example because your access changed or a promotion it read was deleted. The reason is shown. **Re-ask to repair** asks the question again; pin the new answer.

[Screenshot: Pinned reports with two reports]

---

## 6. Prompt gallery

**What it is.** Saved questions with words you change each time, such as "Cases at {retailer} in {period}". Running one asks the question in a new conversation.

**Tabs:** **Organization** (your organization's approved prompts, with **Suggested by Caboodle** under them), **Mine**, **Shared with me**, and **Pending review** for organization admins.

**To run a prompt**
1. Pick a value for each fill-in (the drop-downs in the question). Long lists can be searched.
2. Click **Run**.

**To make a prompt**
1. Click **New prompt**.
2. Give it a **Title** ("Cases by retailer").
3. Write the question. Put each word people may change in curly braces, like {retailer} or {period}. Up to 5 fill-ins.
4. Optional: **Improve with AI** suggests a clearer wording. You see **Yours** and **Suggested** and choose one; your text never changes unless you choose the suggestion. It is a small AI call and uses a few credits.
5. Optional: **More options** sets each fill-in's type (Period, Retailer, Banner, Distributor, Product, Category, Region, Promotion, Brand or Any text) and its label.
6. Choose **Who can use it**:
   - **Just me**: only you can see and run it.
   - **My organization**: everyone in your organization, once an organization admin approves it. An admin's own prompt is approved at once.
   - **Specific people**: only the people you choose (search by name or email).
7. Click **Save prompt**.

Edit one of your prompts with its pencil; delete it with the bin (questions already asked from it stay in your history).

---

## 7. Limits and credits

| Limit | Usual setting | What you see |
|---|---|---|
| **Questions per conversation** | 20 | "3 questions left in this conversation" under the box near the end. When it is full: "This conversation is full" and **Start a new conversation**, which copies your question across. |
| **Questions per day** | 20, shared by your whole organization | "5 questions left today" under the box when few are left. At zero: "Today's questions are used. They reset on …". The day resets at midnight UTC. |
| **Credits per month** | 25,000 for your organization | Each answer shows the credits it used (under **More**). When they are used up: "This month's Ask Caboodle credits are used. They renew on …". |

**Good to know**
- Credits measure what an answer cost to work out. A typical answer uses a few dozen credits. Pinned reports, history and the gallery use none.
- Stopped questions and questions in deleted conversations still count.
- Your organization admin sees how many questions and credits each member used (section 9). Your Caboodle contact sets the limits.

---

## 8. Saved names

**What they are.** The short names your team uses for retailers, products and other records ("Fresh Market", "TJR"). Once saved, Ask Caboodle knows what you mean without asking.

The list shows each name, what it means ("Fresh Market **means** The Fresh Market"), its type, and **Your organization** (saved by your team) or **Caboodle** (saved by Caboodle's team for everyone).

**To add a name**
1. Click **Add a name**.
2. Type the name people use.
3. Choose the type: **Retailer**, **Banner**, **Distributor**, **Product**, **Category**, **Region** or **Promotion**.
4. Search for the record it means and pick it.
5. Click **Save name**.

You can also save one from an answer: pick a choice when Ask Caboodle asks which one you meant, then click **Remember**.

**To remove one:** click the bin, then **Remove**. Names work at once, for everyone in your organization.

---

## 9. For organization admins

**Ask Caboodle usage.** Go to **Organization**, then the **Ask Caboodle usage** tab (admins only). It shows:
- **Questions today:** used of your organization's daily questions, and how many are left.
- **Credits this month:** used of the monthly allowance, how many are left, and the day they renew.
- **By member:** each member's questions and credits for a period (**This month**, **Last month**, **Last 30 days**, **Last 90 days**, **This year**), with a total. Days are counted in UTC.

**Approving prompts.** In the **Prompt gallery**, open **Pending review**. Read or run the prompt, then click **Approve**, or **Reject** with a note for the author. An approved prompt appears under **Organization** for everyone.

**Questions about your team.** Admins can ask about their own organization's members, roles and invitations ("Who are the members of our organization and their roles?"). Email addresses and phone numbers are never shown.

[Screenshot: Organization → Ask Caboodle usage]

---

## 10. Your data is safe

- **It only reads.** Ask Caboodle can't change anything in Caboodle.
- **You see only what you may see.** The database itself returns only your brands' rows and the modules your role has. A brokerage sees only its connected brands.
- **Never read:** email addresses, phone numbers, contact notes, passwords and uploaded files.
- **Your conversations are private.** Caboodle's team sees a question and its answer only when it is flagged for review (for example after a thumbs down).

---

## 11. When Ask Caboodle says no

| Message | What it means | What to do |
|---|---|---|
| "Ask Caboodle isn't available for your account yet" | Your role doesn't include Ask Caboodle. | Ask your organization admin. |
| "Ask Caboodle isn't open to organizations yet" (or a similar line from Caboodle) | Caboodle hasn't opened Ask Caboodle to your organization, or the module is off. | Nothing; everything else works as usual. |
| "Today's questions are used." | Your organization's daily questions are used. | Try again after midnight UTC. |
| "This month's Ask Caboodle credits are used." | The monthly credits are used. | Wait for the renewal day, or ask your Caboodle contact. |
| "This conversation is full" | The conversation reached its question limit. | Click **Start a new conversation**. |
| "Ask Caboodle is busy. Try again in a minute." | Too many questions at once. | Wait a minute. |
| "That took too long. Try a narrower question." | The question needed too much work. | Ask about fewer brands, a shorter period or one retailer. |
| "Not answerable from Caboodle data" | Caboodle doesn't hold that data. | Read **What is available now**. |

---

## Not covered yet

Ask Caboodle doesn't yet know about these newer features. Questions about them may come back as "Not answerable" or without how-to steps until the next knowledge update:
- the **Import Wizard**;
- **Distributor Sales Records** from distributors other than KeHE and UNFI;
- the **Retail Sales Report** and its records.

---

## Glossary

- **Credit:** what an answer cost to work out. Your organization has a monthly allowance.
- **Fill-in:** a word in a prompt that changes each time, such as {retailer}.
- **Pin:** an answer kept as a report that runs again on today's data, for free.
- **Prompt:** a saved question with fill-ins, for you, your organization or chosen people.
- **Saved name:** your team's short name for a record, such as "Fresh Market" for The Fresh Market.
- **Scope, Period, Source:** what an answer's figures cover, their dates, and where they come from.
- **Trace:** the step-by-step record of how an answer was worked out.
- **Verified answer:** an answer worked out the same way as one Caboodle's team checked.
