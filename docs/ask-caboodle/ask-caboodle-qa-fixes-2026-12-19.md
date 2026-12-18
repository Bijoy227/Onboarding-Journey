# Ask Caboodle — QA fixes, 2026-12-19

The six tickets from QA's 2026-12-17 round that were assigned to us (CS-2038, CS-2039, CS-2040, CS-2041, CS-2054, CS-2055). Efti's five front-end tickets (CS-2042 to CS-2046) were already fixed on develop.

Branch `fix/CS-1362-ask-caboodle-qa` in all three repos, from `origin/develop` (BE `2805c8a53`, web `2c078692`, admin `6d3fd0f`). **Not pushed.** Worktrees `caboodle.backend-ask-qa`, `caboodle.web-ask-qa`, `caboodle.admin-ask-qa`; local database `caboodle_askqa` (a copy of `caboodle_iw`, with develop's three newer migrations applied).

## What changed

| Ticket | Fix | Commits |
|---|---|---|
| CS-2038 | An example made from an answer asked as an organization goes to that organization's members, whoever proposes it (a platform admin asking as a brand included). A question already in the library is a notice ("Already in the library"), not "Limit reached". No "Propose as example" on a reused verified answer. The admin card text says where such an example came from. | BE `8fd04fa5f`, web `2b97f192`, admin `c31b9df` |
| CS-2039 | The Pin dialog asks the server what it may offer (`GET sessions/{id}/messages/{messageId}/pin-options`, worked out as pinning does, nothing run). Other periods are listed only when the answer's queries share one; otherwise the dialog says why the pin keeps its own dates, and "Pin report" is off with the reason when the answer can't be pinned. The prompt now has a two-period comparison show the later period's figure as the headline, from one query that takes the later period and works out the earlier one from it, so it can be pinned to follow another period. The guide's "Pin an answer" entry says both. | BE `2336da7c0`, `0f83e9ad9`; web `e9ab0ad6`; admin `99701c9` |
| CS-2040 | A partial name that several retailers or banners fit, with none named or saved as it, is asked about before any query: the name search says ASK BACK (a banner counts as its retailer) and the prompt follows it. The options offer to remember the word. Eval Q14 and Q74 now accept only a question back. | BE `08701877d` |
| CS-2041 | Log out ends that app's access tokens at once: each API request checks the sign-in its token came from, so another tab or client still holding the token gets 401 before anything runs. The app drops its token and goes to sign in; a 401 on the Ask Caboodle stream gets one refresh and retry, then ends the session. | BE `a3cd9a1cc`, web `192679ef`, admin `3c79972` |
| CS-2054 (1) | An answer from public web sources only still lists the figures outside its cited passages, worded for web sources ("Some figures in this answer aren't in the passages its web sources cite …"), but it no longer goes on To fix as unchecked figures or counts as sent unchecked. Answers with Caboodle data are checked as before (D184 stays). | BE `c493242fb`, web `692b4d69`, admin `4059b97` |
| CS-2054 (2) | Settings "Last changed" shows the latest save: every save records when and who. | BE `87f1aa028` |
| CS-2054 (3) | The brand's data line gives each distributor's first and last month of shipments (checked hourly), and answers name only the distributors with rows in the period asked. The source examples no longer say "KeHE + UNFI"; the sales table and glossary say distributors cover different months. | BE `6449d04bc` |
| CS-2055 | The Ask screen keeps an answer running when the user moves to another page in the app and shows it on return (still writing or finished), only in the organization and brand it was asked in. A reload or closed tab while an answer is being written asks first (the browser's leave warning). The daily count rule (D47/D139) is unchanged. The dashboard's Ask bar is unchanged. | web `9c453e6d` |

Eval report: BE `9da718f88`.

**Merged into `feature/CS-1963-sales-prospect-report`** later on 19 Dec, so one branch holds everything (the CS-1963 front-end branches follow staging): BE merge `155f3783b`, web `b3bef37c`, admin `514f58d`. The merges were clean and brought only these commits. Not pushed. The QA guide for these tickets is [ask-caboodle-qa-guide-jira-fixes-2026-12-19.md](ask-caboodle-qa-guide-jira-fixes-2026-12-19.md).

## How it was checked

**Tests**

- BE: Intelligence 1,378 (including the live database tests on `caboodle_askqa`), Infrastructure 1,769, API 102.
  - One reference failed: Q59 "recorded 19 brands, now 20". It fails because the data in this database copy differs; the case's figures need re-recording.
- Web: all 15 Ask Caboodle suites (245 tests). The full web suite was not run.
- Admin: type check and lint on the changed files.

**Paid eval:** 12 cases, Sonnet 5.5 medium, $0.66, 11 of 12 passed.

- Q14 and Q74 ask back, with 4 and 5 options.
- Q01 and Q105 answer the two-month comparison from one last-month query with a headline.
- Q02 names KeHE and UNFI.
- Q15 left out the "masked by KeHE" mention. This case fails the same way in 5 of its last 8 runs, so it isn't a regression.

**Browser run:** API on 5288, app on 3010 and admin panel on 3014, all production builds. 11 questions, $0.53 (the Flight Recorder's count for the day).

| Ticket | What was done | Result |
|---|---|---|
| CS-2054 (2) | Saved the Settings. | "Last changed" moved from Nov 5 to the save time. The new time was stored and still shows after a reload. |
| CS-2040 | As Zucchini, asked "Fresh Market". | Asked "Which one do you mean?" with The Fresh Market, Acme, Yoke's and KJ's. It offered to remember the choice. |
| CS-2040 | As Zucchini, asked "Fresh". | Answered for The Fresh Market. That is right: `caboodle_askqa` has "Fresh" saved for every organization (since 2026-10-18), and a saved name skips the question. |
| CS-2054 (3) | As Zucchini, asked about 2025. | Zucchini's 2025 rows are KeHE only. Both answers' source is "Distributor sales (KeHE)", with no UNFI anywhere. One said "Your KeHE data runs from February 2025 to January 2026". |
| CS-2054 (3) | As Bubbies, asked about September 2026. | Bubbies has both distributors and still names KeHE and UNFI. |
| CS-2039 | Opened the Pin dialog on single-period answers. | It lists every period. This includes a "2025 vs January 2026" comparison written as one query, which follows the new rule. |
| CS-2039 | Opened the Pin dialog on an older answer whose queries had dates written in. | Only "The answer's own period", with "This answer's queries don't take a period, so it pins on its own dates." Pinning it worked. |
| CS-2038 | Asked as Bubbies in the admin panel, proposed the answer as an example, approved it in Verified Examples. | Listed as "Only Bubbies Ice Cream can get this example". |
| CS-2038 | A Bubbies brand member asked the same question in the app. | The approved example was reused: marked Verified, $0.0002, no new answer. |
| CS-2055 | Left the Ask screen through Home mid-answer, came back with Back. | The answer was still being written and finished on screen. |
| CS-2055 | Same, but stayed away 40 s. | The finished answer was shown on return. In both cases there was no page reload and the answer was saved as complete. |
| CS-2055 | Reloaded while an answer was being written. | The browser asked first, and staying kept the answer. After the answer was written, a reload asked nothing. |
| CS-2041 | Replayed the app's own token on `GET /api/v1/me/access` around Log out. | 200 before Log out, then 401 right after and again 16 s later. |
| CS-2054 (1) | Asked a "Search the web" question. | The note under the answer used the web wording. The Flight Recorder shows "1 used the web" and "0 sent with unchecked figures"; To fix shows Open (0). |

## Left as it was

- Pins keep the account-level audience.
- The guide checks were recorded again for the five entries re-read here only. Many how-to screens changed on develop since they were recorded (D304); re-reading those is a separate guide sync.
- `caboodle_askqa` settings after the run: Organizations can ask, Reuse verified answers and Search the web are all on (local copy only).
