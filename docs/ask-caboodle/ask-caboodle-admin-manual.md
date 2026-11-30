# Ask Caboodle — Platform Admin manual

*For Caboodle's platform admins and for Constance. Written from the finished admin-panel screens (2026-11-30). Screenshots are added after the browser checks.*

Ask Caboodle answers questions about Caboodle's data in plain English. As a platform admin you ask questions yourself, and you look after it for everyone else: cost, limits, quality and the examples it learns from. Everything is in the admin panel's left menu, under **Platform → Ask Caboodle**:

| Menu item | What it is for |
|---|---|
| **Ask** | Ask questions; also your pinned reports, prompts and saved names. |
| **Flight Recorder** | How Ask Caboodle is doing, answers to fix, test results. |
| **Verified Examples** | Confirm good answers so they can be reused and suggested. |
| **Usage & Budgets** | Questions and spend, and this month's budgets. |
| **Settings** | The rules for the whole platform. |
| **Caboodle Guide** | What Ask Caboodle reads about how Caboodle works. |

Each screen starts with a short **"What is this?"** line. Only the Platform Admin can use these screens: Platform Staff don't see the menu, and a link shows them "Ask Caboodle is for the Platform Admin".

---

## Quick start

1. Open **Platform → Ask Caboodle → Ask**.
2. Check **Ask as** at the top: **All of Caboodle** asks about everything; an organization shows what its members would see.
3. Type a question and press **Enter**, or click a suggested question. Answers take 10 to 30 seconds.
4. Read the answer: the big figure, the **Scope**, **Period** and **Source** notes, the text and the table.
5. Rate it with thumbs up or down. Click **Pin** to keep it as a live report.
6. Every week: **Flight Recorder → To fix**, and **Verified Examples → Waiting for review**.
7. Every month: **Usage & Budgets → Budgets**.
8. Once, at the start: **Settings**. Check the limits and add the email addresses for spend warnings.

Each question is a real AI call, about $0.04, paid from the platform's budget. Pinned reports, re-checks, the Flight Recorder and the reports cost nothing.

[Screenshot: the left menu with the Ask Caboodle group open]

---

## 1. Ask

**What it's for.** Ask a question in plain words and get an answer from Caboodle's data, as all of Caboodle or as one organization would see it.

**What you see.**
- **Left panel:** **New question**; four views (**Ask**, **Prompt gallery**, **Pinned reports**, **Saved names**); your conversations by date; and how many questions you have left today.
- **Top:** the **Ask as** bar. **Middle:** "What do you want to know?" with the question box and suggested questions, or the conversation.

[Screenshot: the empty Ask screen, Ask as set to All of Caboodle, with the suggested questions]

### Choosing who you ask as

1. Click the box next to **Ask as**.
2. Choose **All of Caboodle**, or type to find an organization. Each one is tagged Brand or Brokerage.
3. For a brokerage, a second box appears. It reads **Every connected brand**; pick one brand to narrow the answers to it.
4. A brand company always asks about its own brand ("About its own brand").

**Good to know**
- Changing **Ask as** starts a new conversation and reloads the suggestions, so one organization's answers never mix with another's.
- **All of Caboodle:** "Answers can read everything in Caboodle except credentials", platform data included (organizations, users and roles, modules, the data pipeline).
- **An organization:** "Answers read what its members would read, on every brand it has", even if it doesn't have the Ask Caboodle module. Caboodle pays, not the organization, and your own daily limit applies.
- **A brokerage with no brand picked:** the answers cover every connected brand, one row per brand.

### Asking a question

1. Type in the box. **Enter** sends; **Shift + Enter** starts a new line (up to 2,000 characters).
2. Or click a suggested question. Four show; **More suggestions** shows the rest.
3. While it works you see its steps ("Looking up…", "Querying…"). **Stop** cancels; a stopped question still counts toward today's limit.
4. Ask a follow-up in the same box.

**What an answer can look like**
- **An answer:** a big figure (the headline), the **Scope**, **Period** and **Source** notes, the text and a table, with **Show as chart** / **Show as table**, **Highest** and **Lowest** marks and a totals row.
- **A question back:** two to five choices as buttons. Click one.
- **"Not answerable from Caboodle data":** with **What it would need** and **What is available now**.
- **"Some figures in this answer couldn't be checked against the data: …"** Every figure is checked against the data before it is shown; this note names the few that couldn't be matched. Treat them with care. The answer also goes on the to-fix list.
- **"Verified answer":** the answer reused a confirmed example (section 5).
- **Ask next:** follow-up questions to click. **Verified** ones match a confirmed example.

[Screenshot: an answer with headline, Scope / Period / Source, a table and the actions under it]

### The actions under an answer

- **Thumbs up** ("Helpful").
- **Thumbs down** ("Not helpful"): pick a reason (**Wrong number**; **Wrong retailer, product or brand**; **Missing context**; **Other**), add a note if you like, and click **Send**. It goes on the Flight Recorder's to-fix list.
- **Copy:** copies the answer with its scope, period and source.
- **View trace** / **Hide trace:** how the answer was worked out (below).
- **Propose as example:** sends it to Verified Examples for review. The button then reads **Proposed**.
- **Pin:** keeps it as a live report (section 2).
- **The cost line** on the right, for example "$0.0412 · 42 credits".

Pin and **Propose as example** appear only on answers with a table or a headline figure that didn't use the web.

### The trace

Click **Run trace** above the conversation, or **View trace** under an answer. A panel opens on the right with:
- **Running** or **Finished**, and two meters: **Steps** (out of 12) and **Time** (out of 180 seconds);
- each step and its calls ("Looking up…", "Querying…", "Reading the Caboodle guide…"), with **Retried after an error** or **Failed** where something went wrong. Click a call to see what it found and the database query it ran;
- at the end: **Steps**, **Tool calls**, **Time**, **Tokens**, **Cost**, **Credits**, **Model** and **Cost by kind**.

**Good to know:** only platform admins see the queries, cost and model. Organization members see a simpler trace, and credits instead of dollars.

[Screenshot: the Run trace panel for a finished answer, with one call opened]

### Remember a name

When Ask Caboodle asks which retailer or product you mean and you pick one, a line may appear: *Remember "Fresh Market" as The Fresh Market for every organization?* (or "for this organization" when you ask as one). Click **Remember** or **Not now**. See section 4.

### Prompts and the "/" picker

Type **/** in an empty box, or click **Prompts** under it, to open "Saved prompts and suggested questions". Type to filter, press **Enter** to insert and **Esc** to close. A prompt's first changeable word, such as {retailer}, is selected so you can type over it.

### Search the web

1. Click **New question**.
2. Before the first question, click **Search the web** under the box. It turns blue.
3. Ask. The conversation shows **Web search on**, and a globe marks it in your history.

**Good to know**
- It can only be chosen at the start, and the whole conversation keeps it. It is hidden when switched off in Settings.
- Up to 3 searches a question, about $0.01 each on top of the normal cost.
- A web answer carries a banner ("This answer uses public web sources, cited below. It is not Caboodle data.") and a **Sources** list.
- When a market question can't be answered from Caboodle's data, **Search the web for this** asks it again in a new web conversation.

### Your history

- Click a conversation to reopen it. **Ask as** switches to what it was asked as, so a follow-up continues it.
- Rename it with the pencil next to its title. Delete it with the bin that appears when you point at it ("Its questions still count toward the usage.").

**Good to know: limits**
- **Per conversation:** 20 questions (Settings). When it is full, **Start a new conversation** copies your question across.
- **Per day:** your own limit, 50 by default. At zero: "No questions left today. They reset at midnight UTC."
- On a narrow window the left panel is hidden. Widen the window to see it.

---

## 2. Pinned reports

**What it's for.** Answers you saved as live reports. Each time a report is shown it runs again on today's data. No AI call, and it doesn't count as a question.

**To pin an answer**
1. Under an answer with a table or headline figure, click **Pin**.
2. In **Pin as a live report**, check the **Title**.
3. Choose the **Period**: **The answer's own period**, or a moving one such as **Last month**, **Last quarter**, **Year to date** or **Last 30 days**. **Fixed dates** keeps the answer's own dates.
4. Click **Pin report**. The button now reads **Pinned**.

**To use your pins:** click **Pinned reports** in the left panel. Each card shows its figures, when it last ran and a **Refresh** button. Change the period with the box on the card; rename with the pencil; delete with the bin ("The conversation it came from is kept.").

**Good to know**
- Pins are yours only, up to 50. A pin that shows "Its own dates" can't change its period.
- A nightly check flags pins that stopped working: **Broken** and "This report can't run", with the reason. **Re-ask to repair** asks the question again; pin the new answer.
- The list follows **Ask as**. On **All of Caboodle** you see all your pins.

[Screenshot: Pinned reports with two cards, one of them showing the period box]

---

## 3. Prompt gallery

**What it's for.** Saved questions with words you can change each time, such as "Cases at {retailer} in {period}". Running one asks the question in a new conversation.

**What you see.** The **New prompt** button and tabs: **Organization** (with **Suggested by Caboodle** below), **Mine**, **Shared with me**, and **Pending review** when you may review. Each card shows the question with a drop-down for each changeable word, a **Verified**, **Waiting for review** or **Not approved** label, and **Run**.

[Screenshot: the Prompt gallery, Organization tab, with one prompt's drop-downs open]

**To run a prompt**
1. Pick a value in each drop-down (a calendar for dates; long lists can be searched).
2. Click **Run**.

If the prompt names a brand and you ask as a brokerage, **Ask as** moves to that brand.

**To create or change a prompt**
1. Click **New prompt**, or the pencil on one of yours.
2. Give it a **Title**.
3. Under **Write your question as you'd ask it**, type the question. Put each word people may change in curly braces, like {retailer} or {period}. Up to 5.
4. Optional: click **Improve with AI**. You see **Yours** and **Suggested**; click **Use this** or **Keep mine**. If it asks "Should people be able to change …?", **Make it a fill-in** turns that word into a choice.
5. Optional: **More options** sets each word's type (Retailer, Period, Product…) and label.
6. Choose **Who can use it**: **Just me**, **The organization** (once an admin approves it) or **Specific people** (pick them under **Share with**).
7. Click **Save prompt**.

**To review an organization's prompts:** ask as that organization, open **Pending review**, read (or run) the prompt, then click **Approve**, or **Reject** with a **Note for the author**.

**Good to know**
- Asking as **All of Caboodle**, a prompt is yours only. Pick an organization under **Ask as** to share one; you then count as its admin and can review its prompts.
- **Improve with AI** is a small AI call (30 a day per person). It never changes your text unless you click **Use this**.

---

## 4. Saved names

**What it's for.** The short names people use for retailers, products and other records ("Fresh Market", "TJR"). Ask Caboodle then finds the right one by that word, without asking.

**What you see.** Each name and what it means ("Fresh Market → The Fresh Market"), its type, who saved it and when, and **Every organization** or **This organization**.

**To add a name**
1. Click **Add a name**.
2. Type **The name people use** (2 to 60 characters).
3. Choose the **Type** (Retailer, Banner, Distributor, Product, Category, Region or Promotion).
4. Under **What it means**, search and pick the record.
5. Click **Save name**.

**To remove one:** click the bin, then **Remove**. It can be saved again at any time.

**Good to know**
- Asking as **All of Caboodle**, a name serves every organization; asking as an organization, only that organization.
- Names work at once; there is no review.

---

## 5. Verified Examples

**What it's for.** "Answers that someone thought were good. Once you confirm one is right, Ask Caboodle can follow it when a similar question is asked."

**What you see.** Four tabs with counts, and a table with **Question**, **Who Gets It**, **Source**, **Last Checked** and **Open the example**.

| Tab | Meaning |
|---|---|
| **Waiting for review** | Proposed, not decided yet. |
| **In use** | You confirmed it is right. |
| **Needs attention** | It stopped working, or the description of its data changed. Out of use until it passes a re-check or is confirmed again. |
| **Not used** | Judged wrong. Never used. |

**Source** says where it came from: **Proposed by an admin**, **Thumbs up**, **Test question** (with its number) or **Organization prompt**.

[Screenshot: Verified Examples, Waiting for review tab]

**To review an example**
1. Open one from **Waiting for review**.
2. Read **The answer the user saw**, exactly as it was shown.
3. Read the sentence under **Who gets it**, for example "Every brand can get this example."
4. On the right, under **Is this answer right?**:
   - click **Yes, this is right, use it**; or
   - click **No, it's wrong**, say what is wrong if you like, and click **It's wrong, don't use it**.

The status at the top right changes at once.

[Screenshot: an example's page, with the answer on the left and "Is this answer right?" on the right]

**To change who gets it:** click **Change who gets it** and choose **Only its own brand**, **Its organization** or **Every brand**, then **Done**. An example that mentions a brand's own products can't be shared wider; the screen lists why.

**To suggest it on the empty screen** (an In use example that every brand can get)
1. Switch on **Suggest it on an empty conversation**.
2. Pick a topic (Sales, Promotions, …) or type a new one.
3. Click **Save**. To stop suggesting it, switch it off and click **Save**.

**Technical details** (folded away) hold **Re-check now** (free), the steps the example runs, **Suggest it only to brands that have** (for example "Distributor sales in the last 12 months"), **Find similar examples** and **Delete example** (for good).

**Good to know**
- Judge an example by its answer. Check its figures against the screen they come from.
- A nightly check runs every In use example again, with no AI call.
- Today a confirmed example is used three ways: as a suggested question (when switched on above); to answer a question worded exactly like it, when **Reuse verified answers** is on in Settings; and to mark a matching follow-up **Verified**. Sending examples to the AI with each question is off for now: tests showed no gain in accuracy.

---

## 6. Flight Recorder

**What it's for.** How Ask Caboodle is doing (cost, wait, quality), the answers someone should look at, and the test results. Nothing here costs anything.

**Tabs:** **Overview**, **To fix** and **Test runs**. **Filters** on the first two: a period (empty means this month so far on Overview and **All time** on To fix; quick picks **Today**, **Last 7 days**, **Last 30 days**, **Last month**), **All organizations** or one, and **Reset filters**. Days are UTC days.

### Overview

| Tile | What it tells you |
|---|---|
| **Questions** | How many were asked; how many were answered, used the web or reused a verified answer. |
| **Cost per question** | The average, the total, and the cost 95 % of questions stay under. |
| **The wait** | The typical wait, and the time 95 % of answers arrive within. |
| **Thumbs up** | The share of rated answers with a thumbs up. |
| **Caught by the fact check** | Answers corrected before sending; answers sent with unchecked figures. |
| **Can't answer** | The share answered "not answerable", their thumbs down, and how the tests' refusals did. |
| **Asked back** | The share that needed a choice from the user. |
| **No answer** | Ran out of steps, timed out or failed. |
| **Cache share** | How much the AI reused from its memory. Higher is cheaper. |

Below the tiles: **Questions per day**, **Spend per day**, and the **Test questions** card ("… of … passed" in the last full test run, and whether anything changed since).

[Screenshot: Flight Recorder Overview, this month]

### To fix

Answers someone marked as wrong, answers sent with figures that couldn't be checked, and questions that got no answer. Choose **Open**, **Fixed**, **No fix needed** or **All**. Each row shows labels (**Thumbs down**, **Unchecked figures**, **No answer**, **Verified answer**), who asked, when, and the decision.

**To decide one**
1. Click the question, or **Open the answer**.
2. Read **Why it is on the list** and **What the user saw**. **Technical details** hold the cost and the trace.
3. In **Decision**, under **What did you find?**, choose **Open**, **Fixed** ("The answer was wrong and the cause has been fixed") or **No fix needed** ("The answer was right").
4. Write a **Note** for the next person. Leave **Test question ID (optional)** to the developer.
5. Click **Save decision** (or **Discard changes**).

**Good to know**
- After a fix, a developer adds a test question and enters its ID; its latest result then shows by the decision ("Q75 passed").
- You see who asked, from any organization, because you need it to fix the answer. The customers' data-handling statement says so.
- A conversation its owner deleted leaves the list.

[Screenshot: a to-fix item with the Decision card]

### Test runs

The automated test runs that ship with each release, with how many passed, the cost and the typical wait. Click a row to see **Questions that failed**. This is developer material; the Overview's **Test questions** card is the summary.

---

## 7. Usage & Budgets

**What it's for.** How many questions each organization and person asked and what they cost, and this month's spend against each budget. You see dollars here; organizations only ever see credits.

### Usage tab

The **Usage report**: pick a period and an organization, then **By organization**, **By user** or **By day**. It shows **Questions**, **Tool Calls**, **Tokens**, **Cost** and **Credits**, with a total. The row **Caboodle platform admins** holds the platform admins' own questions.

### Budgets tab

- **Platform budget:** this month's spend against the platform budget, with a bar and a mark at each warning level. It "only sends warnings; it never stops questions."
- **Organization budgets:** each organization that asked this month, with **Spent**, **Budget**, **Credits** ("12,400 of 25,000"), **Used**, **Questions Today** ("8 of 20 used") and **Status**: **Within budget**, **Passed 80%**, **Stopped** or **No limit**. The button at the end of a row opens that organization's settings (section 10).

[Screenshot: the Budgets tab]

### Credits, in short

- $1 = 1,000 credits. An answer's credits are its AI cost times 1,000, rounded up, at least 1: a $0.04 answer is about 40 credits.
- An organization's monthly allowance is its budget times 1,000: $25, so **25,000 credits**, by default. It pays for its members' questions, corrections, titles and **Improve with AI**; the platform pays the AI's shared memory cost.
- The **daily pool** is 20 questions a day by default, shared by the whole organization, first come, first served.
- When the allowance is used and its stop switch is on (the default), members can't ask until the 1st, or until you raise the budget. They see "Your organization has used this month's 25,000 Ask Caboodle credits. They renew on 1 December." Never dollars.
- **Warnings:** when the platform or an organization passes a warning level (50, 80 and 100 % by default), an email goes to the addresses in Settings and the bar turns amber (red at 100 %).

**Good to know**
- Questions from deleted conversations still count, and so do stopped and failed ones that used the AI.
- While **Organizations can ask** is off, the organization table stays empty: your questions, even asked as an organization, count under **Caboodle platform admins** and the platform budget.

---

## 8. Settings

**What it's for.** "The rules for the whole platform: how much Caboodle's own admins can ask, when to warn about spend, how long a conversation can get, and whether organizations can ask." The top right says **Last changed …**, or **Defaults apply**.

| Setting | Default | What it does |
|---|---|---|
| **Daily questions for each platform admin** | 50 | Each platform admin's own limit. 0 means they can't ask. |
| **Questions per conversation** | 20 | For everyone. Lowering it applies at once. |
| **Search the web** | On | Lets platform admins start web conversations. Ones already started keep what they had. |
| **Organizations can ask** | Off | Lets members of organizations with the Ask Caboodle module ask in the Caboodle app. Platform admins can ask either way. |
| **Reuse verified answers** | Off | A question worded exactly like a confirmed example is answered by running that example again: faster and cheaper. If anything fails, a normal answer follows. |
| **Platform monthly budget** | $50 | Only sends warnings; never stops questions. |
| **Warn when this much of a budget is used (%)** | 50, 80, 100 | One to five whole numbers, for the platform and every organization. |
| **Send the warnings to** | empty | Up to 20 email addresses. Empty sends no emails. |

**To change a setting:** change the value or switch (for percentages and emails, type one and press **Enter**), then click **Save changes**. **Discard changes** puts back what was saved.

**Good to know**
- **Organizations can ask** opens Ask Caboodle to customers. Switch it on only when Caboodle decides to go live.
- **Reuse verified answers** is off because a reused answer's short write-up isn't yet checked as closely as a normal answer. Turn it on only when the Caboodle team says it is ready.
- Each organization's own limits are in Module Settings (section 10), linked at the bottom of the page.

[Screenshot: the Settings page]

---

## 9. Caboodle Guide

**What it's for.** The short explanations and how-to steps Ask Caboodle reads when someone asks how Caboodle works or how to do something in the app. Read only: the guide ships with the app and changes only with a release.

**What you see.** How many entries there are and how many are not yet reviewed; filters (**Search entries**, **All topics**, **Not yet reviewed** / **Approved**, **Explanations** / **How-to**); and the entries, grouped by topic. Each entry shows **Approved** (with the date) or **Not yet reviewed**, **For:** (Everyone, Organization admins or Platform admins), the text, **Who can do it** and numbered steps for how-to entries, an **Example**, and **Question for the reviewer**.

**To review the guide**
1. Choose **Not yet reviewed** and a topic.
2. Read each entry. Answer its **Question for the reviewer**.
3. Send corrections to the Caboodle team.

**Good to know**
- You can't edit or approve entries here. Constance reviews them in batches, and changes arrive with the next release.
- Entries not yet reviewed reach platform admins only. An answer that read one shows the source "Caboodle guide (not yet reviewed)". Organization members get approved entries only.
- Ask Caboodle gives steps in the app only from how-to entries.

[Screenshot: the Caboodle guide, filtered to Not yet reviewed]

---

## 10. An organization's own Ask Caboodle settings

**Where they live.** Not under the Ask Caboodle menu, but in **Platform → Module Settings → By organization** (then **Choose an organization**), on the organization's page under **Settings**, or from a row of **Usage & Budgets → Budgets**. They show only when the organization has the Ask Caboodle module turned on (the organization page's **Modules** tab).

**The three settings**, under the **Ask Caboodle** heading:

| Setting | Default | Meaning |
|---|---|---|
| **Questions per day** | 20 | How many questions the whole organization can ask each day, shared, first come, first served. Its admins see this one. |
| **Monthly budget** | $25 (25,000 credits) | What Ask Caboodle may spend on this organization each month. Marked **Platform Admin only**: its admins never see it. |
| **Stop at the monthly budget** | On | When on, questions stop for the rest of the month once the budget is used. When off, they continue and only warnings go out. **Platform Admin only.** |

**To change one**
1. Find the line and click **Set own value** (or **Change**).
2. Choose **Give this organization its own value** and enter it. Add a note if you like.
3. Check the line "After saving, its admins will read: …".
4. Click **Save changes** in the bar at the bottom (or **Discard**).

To go back, choose **Use the default**. **History** shows every change; the **Default** link changes the default for every organization.

**Good to know:** these limits apply to the organization's members. Your own questions, even asked as that organization, use your daily limit and the platform budget. Raising a stopped organization's budget lets it ask again at once.

[Screenshot: Module Settings, By organization, the Ask Caboodle lines]

---

## 11. How Ask Caboodle keeps data safe

- **It only reads.** It uses its own read-only connection to the database, with a time limit on each query. It can't change anything in Caboodle.
- **Each organization sees only its own data.** When members ask, the database itself returns only the rows for their brands and the modules they have. This doesn't rely on the AI's instructions.
- **Never read, for anyone:** email addresses, phone numbers, contact notes, passwords, logins and other credentials, and uploaded files. Emails or phone numbers typed into notes show as [email] or [phone].
- **Platform admins see all of Caboodle only under "All of Caboodle".** Asking as an organization, you see exactly what its members would see, no more.
- **Conversations are private.** Ask Caboodle never reads anyone's questions. Platform admins see a question, its answer and who asked only when it lands on the to-fix list.
- **Web search sends only public words** (category, brand, retailer and competitor names), never figures, plans or people. Web figures never go into Caboodle's tables or totals.
- **Unreviewed guide entries** reach platform admins only.

The statement for customers is [ask-caboodle-data-handling-statement.md](ask-caboodle-data-handling-statement.md).

---

## Glossary

- **Ask as** — who a question is asked as: All of Caboodle, or one organization (and, for a brokerage, one of its brands).
- **Credit** — the unit organizations see instead of dollars. $1 = 1,000 credits; 25,000 a month by default.
- **Fact check** — every figure in an answer is matched against the data before it is shown.
- **Fill-in** — a word in a prompt that people can change each time, such as {retailer}.
- **Pin** — an answer kept as a live report that runs again on today's data, with no AI call.
- **Prompt** — a saved question with fill-ins, kept for yourself, an organization or chosen people.
- **Saved name** — a short name people use for a record, such as "Fresh Market" for The Fresh Market.
- **Suggested question** — a question offered on an empty conversation, or after an answer under **Ask next**.
- **To-fix item** — an answer on the Flight Recorder's list: a thumbs down, unchecked figures, or no answer.
- **Trace** — the step-by-step record of how one answer was worked out.
- **Verified example** — an answer a platform admin confirmed as right. It can be suggested, and reused for the same question.
