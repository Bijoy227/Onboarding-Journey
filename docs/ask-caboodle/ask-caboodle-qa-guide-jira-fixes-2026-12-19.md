# Ask Caboodle: QA test guide for the Jira fixes of 19 Dec 2026

**For:** QA · **Written:** 2026-12-19 · **Tickets:** CS-2038, CS-2039, CS-2040, CS-2041, CS-2054, CS-2055

**Not on staging yet.** The fixes are on `feature/CS-1963-sales-prospect-report` in the backend, web and admin repos, together with the Sales Prospect Report. No PR is open. Use this guide once that branch is deployed to staging. What was already checked locally is in [the fixes report](ask-caboodle-qa-fixes-2026-12-19.md).

CS-2042 to CS-2046 (Efti's front-end tickets) were fixed earlier and are not covered here.

---

## 1. What changed

| Ticket | What QA saw | What it does now |
|---|---|---|
| CS-2038 | "Reuse verified answers" had no effect on an example proposed from the admin panel. Proposing it again gave a red "Error" | An example made from an answer asked **as a brand** is for that brand's members, whoever proposed it, so it is reused. A question already in the library gives a notice "Already in the library", not an error. A reused answer has no "Propose as example" |
| CS-2039 | Picking another period in the Pin dialog gave a red "pins on its own dates". Some answers had no Pin | The dialog lists other periods only when the answer can follow one. Otherwise it says why in grey, before you pick. A two-period comparison is now written so it can follow another period, and it gets a headline figure and Pin |
| CS-2040 | "Fresh" was answered with a guess, no question back, so "Remember …" was never offered | A partial name that fits several retailers or banners is asked about first, with the choices. After the pick, the Remember line shows |
| CS-2041 | After Log out in one tab, another tab could still ask, be answered and be charged | Log out ends that app's sign-in at once. Any request with the old token gets 401 before anything runs, and the app goes to sign in |
| CS-2054 (1) | A web-search answer showed "couldn't be checked against the data" and went on Flight Recorder → To fix | A web-only answer no longer goes on To fix. If it shows a note, the note is about its web sources (see 2054-01) |
| CS-2054 (2) | Settings "Last changed" didn't move after a save | It shows the latest save |
| CS-2054 (3) | Source said "KeHE + UNFI" for a period with KeHE rows only | Source and text name only the distributors with rows in the period asked |
| CS-2055 | Leaving the Ask page mid-answer stopped it with no answer, and it still counted | The answer keeps running while you use other pages and is there when you come back. Reloading or closing the tab mid-answer asks first |

## 2. Setup

### Done by a developer after the deploy

Nothing for these fixes: no migration and no new setting. The Sales Prospect Report on the same branch has its own steps; see its QA guide.

### Settings (admin → Ask Caboodle → Settings)

| Setting | Value |
|---|---|
| Organizations can ask | On |
| Reuse verified answers | On (CS-2038) |
| Search the web | On (2054-01) |

### Accounts

| Account | App | Used for |
|---|---|---|
| Platform admin | admin | Ask as a brand, Verified Examples, Saved names, Settings, Flight Recorder |
| Keya Prod Test1, brand member of Zucchini Beanie Demo Brand | web | CS-2041, CS-2054 (3), CS-2055 |
| A brand member of Bubbies Ice Cream, if there is one | web | 2038-02. Without one, use the admin's "Ask as Bubbies Ice Cream" |

**Each question uses credits and one of the organization's questions for the day.** The whole guide asks about 20 questions.

## 3. Test cases

### CS-2038: Reuse verified answers

| ID | Steps | Expected |
|---|---|---|
| 2038-01 | Admin → Ask → New question → Ask as **Bubbies Ice Cream** → ask a question nobody has proposed, e.g. "How many cases did we ship in August 2026?" → ⋮ → **Propose as example** → Verified Examples → Waiting for review → open it → **Yes, this is right, use it** | "Example is now in use". The **Who gets it** card names Bubbies Ice Cream. It must **not** say "Only platform admins can get this example" |
| 2038-02 | As a Bubbies member in the app (or admin, Ask as Bubbies), ask the same question word for word | The green **Verified answer** mark next to the time. View trace shows no new queries. Flight Recorder → Overview counts it under "reused a verified answer" |
| 2038-03 | On the 2038-02 answer, open ⋮ | No **Propose as example** |
| 2038-04 | Settings: Reuse verified answers **Off** → Save. Admin, Ask as Bubbies: ask the 2038-01 question again | Answered fresh: new queries in the trace, no Verified answer mark |
| 2038-05 | On that answer: ⋮ → **Propose as example** | A blue notice **"Already in the library"** ("The library already has this question for this brand."), no red Error. The menu item then reads "Already an example" and is greyed out. Turn Reuse verified answers back **On** |

### CS-2039: Pin with another period

| ID | Steps | Expected |
|---|---|---|
| 2039-01 | Admin, Ask as **Bubbies Ice Cream**: "How many cases did we ship in September 2026, and how does that compare to September 2025?" | A headline figure for September 2026, the comparison, and a **Pin** icon |
| 2039-02 | **Pin** on that answer | The dialog briefly says "Checking which periods it can follow…", then lists the periods (Last month, Last quarter …) |
| 2039-03 | Pick **Last quarter** → **Pin report** → Pinned reports | Saved, no red message. The card follows Last quarter: the later period becomes last quarter and the earlier one moves with it, keeping the same gap (a year). The card has a Period box, and changing it changes the figures |
| 2039-04 | Ask the 2039-01 question again in a new conversation, two or three times | Every answer has a headline or a table, and Pin. Only web-search answers have no Pin |
| 2039-05 | Pin an answer from an older conversation, made before this release (one whose dates are written into its queries) | Only "The answer's own period", with a grey reason under it, e.g. "This answer's queries have their dates written in, so it pins on its own dates." **Pin report** works and the card keeps the answer's dates |

The grey reasons you may see, all correct:
- "This answer's queries don't take a period, so it pins on its own dates."
- "This answer's queries cover different periods, so it pins on its own dates."
- "This answer's queries have their dates written in, so it pins on its own dates."

If an answer can't be pinned at all, **Pin report** is off and a yellow box says why.

### CS-2040: A name that fits several retailers

| ID | Steps | Expected |
|---|---|---|
| 2040-01 | Admin → Ask → Saved names, Ask as **Zucchini Beanie Demo Brand**: check there is **no** "Fresh", neither for this organization nor for every organization. Remove it if there is | — |
| 2040-02 | New question, Ask as Zucchini: "How are we doing at Fresh?" | A question back first ("Which one do you mean?"), with two to five choices, Fresh Thyme Market and Fresh Plus among them. View trace: a name search only, no data query yet |
| 2040-03 | Pick **Fresh Thyme Market** | An answer about Fresh Thyme Market, then **Remember "Fresh" as Fresh Thyme Market for this organization?** with **Remember** |
| 2040-04 | **Remember** → Saved names | "Fresh → Fresh Thyme Market", Retailer, This organization |
| 2040-05 | New question: "How did we do at Fresh in 2025?" | Answered for Fresh Thyme Market straight away, no question back |
| 2040-06 | Flight Recorder → Overview | "Asked back" counts the 2040-02 question |
| 2040-07 | App, as Keya: "How are we doing at Fresh Market?" | A question back with the stores that fit, or an answer straight away if the organization already saved a name for it |

Afterwards, remove the "Fresh" saved name if other testers need the question back.

### CS-2041: Log out in another tab

| ID | Steps | Expected |
|---|---|---|
| 2041-01 | App as Keya. Note **Questions used today** and the credits. Tab 1: Ask Caboodle, type "How many cases did we ship in December 2025 compared with November 2025?", don't send. Tab 2: account menu → **Log out**. Tab 1: press Enter | Tab 1 goes to sign in. No answer. Questions used today and credits (Usage & Budgets, and the organization's Ask Caboodle usage tab) are unchanged |
| 2041-02 | Sign in. Open DevTools → Network, copy the `Authorization` header of any API request. Call `GET /api/v1/me/access` with it (Postman or curl) | 200 |
| 2041-03 | **Log out**, then call it again with the same header, right away and a minute later | 401 both times |
| 2041-04 | Sign in again right after logging out and use the app | Works at once |
| 2041-05 | Stay signed in and keep using the app for an hour or more, or leave a tab idle that long and come back | Still works, with no sign-in. The token refreshes as before |
| 2041-06 | Admin panel in two tabs. Log out in one, then do anything in the other | The other tab goes to sign in |
| 2041-07 | Signed in to both the app and the admin panel. Log out of the app only | The admin panel keeps working. The two apps sign out separately |

### CS-2054: Web answers, Settings, distributors

| ID | Steps | Expected |
|---|---|---|
| 2054-01 | Admin → Ask → New question → **Search the web** on → "What are the latest trends in frozen dessert sales in US grocery?" | The answer starts with "This answer uses public web sources, cited below. It is not Caboodle data." If a figure isn't in the cited passages, the note reads "Some figures in this answer aren't in the passages its web sources cite: … Check them in the sources below." It must **not** say "couldn't be checked against the data" |
| 2054-02 | Flight Recorder → To fix → Open | That answer is not listed as "Unchecked figures". Overview: "used the web" went up by 1, "sent with unchecked figures" did not |
| 2054-03 | Settings: note "Last changed" (top right). Toggle any setting → **Save changes** → reload | "Last changed" shows the time of this save. Save again a minute later: it moves again. Put the setting back |
| 2054-04 | App as Keya (Zucchini): "How many cases did we ship to Fresh Thyme Market in 2025?" → View trace | Source "Distributor sales (KeHE)". The text names KeHE only, no UNFI |
| 2054-05 | Same: "What were our total cases shipped in 2025?" | Same: KeHE only |
| 2054-06 | Admin, Ask as Bubbies: "How many cases did we ship in September 2026?" | Bubbies has both distributors for that month: KeHE and UNFI are both named |

### CS-2055: Leaving the page mid-answer

| ID | Steps | Expected |
|---|---|---|
| 2055-01 | App as Keya → Ask Caboodle. Note **Questions used today**. Ask "Which retailers did we ship the most cases to in December 2025?" While it shows **Writing…**, click **Dashboard** in the top menu, then go back to **Ask Caboodle** within a few seconds | The same conversation, still writing, finishes on screen. No "Stopped…" |
| 2055-02 | Same, but stay on the Dashboard for about a minute before going back | The finished answer is shown. Opening the conversation from the history shows it in full |
| 2055-03 | After 2055-01 and 2055-02 | Questions used today went up by 1 for each question, and each has its answer |
| 2055-04 | Ask a question and press **F5** (or close the tab) while it shows Writing… | The browser asks before leaving ("Leave site?"). **Cancel**: the answer goes on |
| 2055-05 | When an answer is finished, press F5 | No question. The page reloads |
| 2055-06 | Ask a question as one brand, switch to another brand while it is writing, open Ask Caboodle there | The running answer isn't shown in the other brand. Switch back: it is there |

## 4. Known items: don't file these

| ID | What you'll see | Status |
|---|---|---|
| K-01 | Examples proposed from an admin "Ask as" answer **before** this release still say "Only platform admins can get this example", for example the September 2026 example from CS-2045. The card now explains why | As designed. Make a new example for 2038-01 |
| K-02 | A saved name answers straight away, with no question back. This includes a name saved for every organization | As designed (2040-01 removes it) |
| K-03 | After a distributor import, an answer can name the old months for up to an hour | The distributor months are checked hourly |
| K-04 | A web-search answer can still show a note under it | As designed: its figures are checked against the cited passages. The note's wording and To fix are what changed |
| K-05 | Choosing **Leave** in the browser's warning still stops the answer, and the question counts | Unchanged rule: a question counts once it is sent. The warning is the fix |
| K-06 | The Dashboard's Ask box still answers in the Dashboard panel | Not part of these fixes (CS-2046) |
| K-07 | The pin's default title is the headline's label (e.g. "Cases shipped in the later month") | Not changed. Edit the title in the Pin dialog |
| K-08 | Logging out of the app in one browser signs that person out of the app in every browser and device, at once | As designed. Before, the other browsers stopped only when their token expired |
| K-09 | Whether a two-period comparison can follow another period depends on how that answer was written. Most new ones can. Some may keep their own dates, with the grey reason | Fine as long as the dialog says why and pinning works |

## 5. Reporting a bug

Include:
- the ticket and the test ID
- the app (web or admin), the account and the brand (or "Ask as" brand)
- the question, word for word, and the conversation's name
- what you saw and what you expected; for figures, how you worked out the right one
- View trace (screenshot), a screenshot of the screen and the time
