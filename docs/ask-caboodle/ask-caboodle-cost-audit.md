# Ask Caboodle: token, cost and latency audit

Date: 2026-12-11. Model: `claude-sonnet-5-5`, effort `medium`, adaptive thinking.

**What this is.** An engineering audit of where Ask Caboodle spends tokens, money and time. Every finding comes from the code, the stored answers, or the eval. Nothing was changed: no code, no model, no settings, and no paid runs.

**Sources**

| Source | What it gave |
|---|---|
| BE worktree `feature/ask-caboodle` at `dc94438b9` (read only) | The request lifecycle, the cache layout and the tool limits |
| Local `caboodle_dev`: `Intelligence.AskMessages`, `AskToolCalls` | 61 answers since 2026-10-20, from testers (not production), including your two example requests |
| Baseline eval `docs/AskCaboodle-Eval/2026-11-30-claude-sonnet-5-5-medium-baseline-2026-11-30.json` | 104 cases with steps, tokens, cost, tool calls and stream timings |
| The prompt and tool definitions, rendered from the Debug build of 2026-12-11 | Sizes in characters |
| The Anthropic pricing page (read 2026-12-11) | Prices. They match `Llm/ModelPrices.cs` |

**Labels used below**
- **Confirmed**: seen in the code and in the stored data.
- **Needs measurement**: plausible, but its size, or its effect on accuracy, is not known yet.
- **Estimate**: the stored data gives only per-answer totals. Token splits *inside* an answer, and inside the prompt, are estimated from character shares of a measured total.

The free `count_tokens` endpoint would give exact splits. Calling it needs the API key, and the audit session's permission check blocked that. A script that runs it is ready.

**Paths.** Code paths are relative to `caboodle/src/Modules/Intelligence/Modules.Intelligence.Application/` in the BE repo.

**Prices used (Claude Sonnet 5.5)**

| Item | Price |
|---|---|
| Input | $2 per million tokens (MTok) |
| Cache write, 5-minute TTL | $2.50/MTok |
| Cache write, 1-hour TTL | $4/MTok |
| Cache read | $0.10/MTok |
| Output | $10/MTok |
| Web search | $10 per 1,000 searches |

---

## 1. Summary

### The two example requests, found in the database

| | Request 1 | Request 2 |
|---|---|---|
| Stored answer | 09:17:44, a follow-up (question 3 of its conversation): "Which retailers drove the change?" | 09:58:00, the first question of a new conversation: "Which promotions do we have in the next three months?" |
| Steps (model calls) | 4 | 6 |
| Tool calls | `run_sql`, `present_answer` (rejected), `present_answer` | `get_table_info`, `run_sql` ×3, `present_answer` |
| Cost | $0.0636 | $0.1004 |
| Cache write | 14,651 tokens, **$0.0366 (58%)** | 20,051 tokens, **$0.0501 (50%)** |
| Output | 1,691 tokens, $0.0169 (27%) | 3,576 tokens, $0.0358 (36%) |
| Cache read | 100,117 tokens, $0.0100 (16%) | 145,178 tokens, $0.0145 (14%) |
| Uncached input | 10 tokens | 14 tokens |
| Main cause | The conversation's cache had expired: the previous answer ended 5.5 minutes earlier, and the cache lives 5 minutes. Step 1 wrote the earlier conversation again, about 12k tokens (estimate), so **≈ $0.03 of the $0.0636**. The first `present_answer` was rejected because it had no `result_id`, which cost one extra step (≈ $0.006, ≈ 2.5 s). | Three `run_sql` results and one `get_table_info` result put about 28k characters into the conversation. Each was written to the cache once and read again on every later step. |

### Key findings

1. **The "input tokens" figure is mostly cache reads, at 5% of the input price.**
   - Uncached input is about 0 in both requests, so caching works.
   - The UI's "Input tokens" (`AskAgent` `DoneEvent`: input + cache read + cache write) makes the input look large. It is not where the money goes.
2. **The bill is cache writes (40–58%) and output (27–36%), then cache reads (14–24%).** In the 104-case baseline, the split is writes 40%, output 36%, reads 24%.
3. **The number of steps drives cost and time.** Every step does three things:
   - it reads the whole 15k-token prompt prefix again;
   - it reads the conversation so far;
   - it adds output.

   Measured on the baseline: 4 steps ≈ $0.034 and 10.0 s; 6 steps ≈ $0.051 and 16.8 s. Running the tools is only 3–5% of the time. The model calls are the rest.
4. **Confirmed waste** (section 4):
   - follow-ups asked more than 5 minutes after the last answer write the conversation again;
   - a rejected `present_answer` costs a whole step;
   - every answer spends one last model call just to write its sentence.

---

## 2. Architecture and request lifecycle (verified from the code)

### Lifecycle of one question

1. **Handler** (`Ask/AskQuestionRequest.cs`).
   - Checks the usage allowance and the limit on questions running at once.
   - Opens or resumes the conversation (`Agent/AskSessionService.cs`). A conversation holds at most 20 questions.
   - Builds the member's access (`AskMemberAccess.For`), the brand data block (`Agent/AskBrandData.cs`, with hourly SQL checks), the saved names and the example scope.
2. **`AskAgent.RunAsync`.**
   - The C5b repeat check runs first. Reusing an earlier answer is off (D297), and examples in the question are off (`ExamplesPerQuestion` = 0, D177).
   - Then `RunLoopAsync` runs (`Agent/AskAgent.cs:186`).
3. **One user message per question** (`AskAgent.BuildUserMessage`, `AskAgent.cs:138`). It is about 3,400 characters, roughly 1.2–1.7k tokens (estimate), and contains:
   - a `<context>` block: today's date, the brand line, `<brand_data>`, and the member's access text (with the F7 organization-tables index);
   - `<earlier_conversation>`, only when the transcript can't be replayed;
   - examples (off);
   - the question.
4. **The loop** (`AskAgent.cs:210`).
   - It runs `while (exchange.Steps < MaxSteps)`; `MaxSteps` is 12. Each step is one streamed call: `AnthropicConversation.SendAsync`, `Llm/AnthropicConversation.cs:143`.
   - The tool calls of one turn run in parallel (`Task.WhenAll`, `AskAgent.cs:254`). Their results go back as one user turn.
5. **End of the turn.**
   - The fact check runs: `_factCheck.Check`, `AskAgent.cs:269`. It is code, not an LLM.
   - If figures are unverified, one correction message is added (`AskAgent.cs:276`) and the loop goes on.
6. **Save** (`SaveAndRecordSpendAsync`).
   - An `AskMessages` row: tokens, cost, steps, elapsed time, transcript JSON, prompt fingerprint, status.
   - One `AskToolCalls` row per tool call.
7. **Title.** A Haiku call writes the title, only for a new conversation. It runs after the conversation is released, while the stream closes (`AskQuestionRequest.cs:162`), so it doesn't delay the answer.

### What each step sends (`AnthropicConversation.SendAsync`)

| Part | Content | Caching |
|---|---|---|
| `tools` | 6 client tools, sorted by name so the bytes are stable (`Tools/AskToolbox.cs`). `web_search_20260318` is added when the conversation has web search (at most 3 uses). | Covered by the system breakpoint |
| `system` | One block for Standard users, two for platform admins (`Agent/SystemPromptBuilder.cs:81-83`). Built once, so it doesn't change between requests. | Explicit `cache_control` with a 1h TTL on each block (`AnthropicConversation.cs:54`, `PrefixCacheTtl` = "1h") |
| `messages` | The whole conversation, append-only. Thinking blocks are sent back unchanged. | The top-level `CacheControl = new BetaCacheControlEphemeral()` (`AnthropicConversation.cs:152`) puts an automatic breakpoint on the last block, with a **5-minute TTL** |
| Settings | Adaptive thinking (display left at the default, "omitted"), `effort` medium, `max_tokens` 16,000, server-side refusal fallback (default) | — |
| Context editing | `clear_tool_uses_20250919`: starts at 100k input tokens, keeps the last 6 tool uses, clears at least 20k tokens (`AnthropicConversation.cs:169, 494`) | A clear invalidates the cache from the first cleared item onward |

```
[tools ~5.0k] [system block ~10.0k]  <- 1h breakpoint   (Standard prefix: 15,007 tokens, measured)
[admin block ~3.9k]                  <- 1h breakpoint   (platform admins only)
[earlier questions, answers and tool results][this question][this answer's steps]
                                     <- automatic 5m breakpoint on the last block
```

### Other model calls

There are only Haiku one-shot calls (`Llm/AnthropicLlmClient.ReplyAsync`, thinking off):
- the conversation title, once per conversation;
- Improve with AI, when the user asks;
- the repeat answer, which is off.

The claim check, the date check and the fact check are code. The answer path makes no other LLM calls.

### How the conversation is kept between questions (`AskSessionService`, `AskSessionState`)

There are three paths:
- **In memory.** The conversation kept in memory is reused when its message count matches the database.
- **Replay.** Otherwise the stored transcripts are replayed. A replay is byte-identical when the fingerprint matches, so it can still hit the cache.
- **Fresh start.** If neither works, a new conversation starts. The last 10 exchanges then go in as text in `<earlier_conversation>`, with each answer cut at 2,000 characters.

The fingerprint is a SHA-256 of the model, the system blocks, the tool JSON and the web-search settings (`Agent/AskConversationFactory.cs`). **Each distinct fingerprint is a separate prefix cache entry, with its own hourly write.** Today that means one per audience (Standard, platform admin) and web-search setting.

---

## 3. Where the tokens go

### 3.1 The prompt prefix, sent on every step

The Standard prefix is **15,007 tokens, measured**: it is the 1h cache write of the conversation's first question at 09:11:35. The split below is by characters at about 2.8 characters per token, so it is an estimate.

| Part | Characters | Tokens (estimate) | Share |
|---|---|---|---|
| Tool definitions (6 tools, JSON) | 13,995 | ~5.0k | 33% |
| … of which: `search_guide` description (lists every guide entry) | 2,312 | ~0.8k | |
| … of which: `get_promotion_performance` description | 798 | ~0.3k | |
| … of which: `present_answer` description, plus a large input schema | 374 + schema | | |
| System: instructions | 8,164 | ~2.9k | 19% |
| System: glossary | 14,307 | ~5.1k | 34% |
| System: table index (39 tables) | 5,333 | ~1.9k | 13% |
| System prompt the API adds for tool use | — | 286 (documented) | 2% |
| Admin block (platform admins only) | 10,803 | ~3.9k | added on top |

What the prefix costs:
- **Read on every step:** 15,007 × $0.10/MTok = **$0.0015 per step**. That is ≈ $0.0066 per answer at the baseline's 4.41 steps, **19% of the average answer**, and the largest read item.
- **Written again whenever no one has asked for an hour:**
  - Standard: 15,007 × $4/MTok = **$0.060** per write.
  - Platform admin: about 19k tokens, roughly $0.076 per write.

  The platform pays this (`SharedCacheCostUsd`, D290). The dev data has 6 such writes, averaging 16.4k tokens. When traffic is low, one hourly write costs more than a whole answer.

### 3.2 The per-question context block

The block is about 3,400 characters, roughly 1.2–1.7k tokens (estimate).
- It is written once per question, for about $0.003–0.004 at the 5-minute rate.
- After that it is read on every later step, and in every later question of the conversation.
- It is sent again in full with every follow-up. Follow-ups are 43% of questions in the dev data. Whether the block changes between questions has not been checked byte for byte (R7).

### 3.3 Tool results

A tool result is written to the cache once. It is then read on every later step, and in every later question of the conversation.

| Tool | Calls (dev) | Errors | Average time | What it returns to the model |
|---|---|---|---|---|
| `run_sql` | 75 | 0 | 299 ms | At most 50 rows and 12,000 characters (`MaxRowsForModel`, `MaxResultCharactersForModel`), plus a facts line when every row is shown. Request 2: 7,911, 4,818 and 3,904 characters. |
| `present_answer` | 70 | **5** | 17 ms | Short |
| `get_table_info` | 31 | 0 | 1 ms | The catalog text for the table: columns, rules, examples. Median table 2,579 characters. **`DistributorSalesRecords` 13,284**, `TradeSpendPromoEvents` 8,206, `BrandApprovedMonthlyReport` 6,320, `TradeSpendPromos` 4,787. All 39 tables: 125,316. |
| `search_entity` | 17 | 0 | 216 ms | Short |
| `search_guide` | 8 | 0 | 3 ms | Guide entries |
| `get_promotion_performance` | 2 | 0 | 452 ms | Rows |

`get_table_info` runs in **78 of 104 baseline answers**. The tables asked for most:

| Table | Times requested |
|---|---|
| `DistributorSalesRecords` | 31 |
| `TradeSpendPromoEvents` | 11 |
| `TradeSpendPromos` | 8 |
| `BrandApprovedMonthlyReport` | 5 |

The instructions require these calls: "Read a table with get_table_info before querying it for the first time in this conversation" (`SystemPromptBuilder.cs:35`).

Rows, SQL and JSON pack fewer characters into a token than prose: about 2 characters per token, against about 2.8 for the prefix (calibrated on request 2 and on request 1's earlier exchanges). So the `DistributorSalesRecords` details come to about 5–6k tokens (estimate).

### 3.4 Output

- The baseline answer averages **1,275 output tokens**, which is 36% of its cost.
- Output covers three things:
  - the thinking, which is not returned (display "omitted") and **not recorded separately**;
  - the tool inputs: SQL and the `present_answer` JSON;
  - the final sentence.
- The output of a tool-calling step goes back as input on the next step. So it is written to the cache once and read on every later step.

### 3.5 One average answer (baseline: 104 fresh questions, prefix already cached)

| Component | Tokens | Rate | Cost | Share |
|---|---|---|---|---|
| Prefix reads (15.0k × 4.41 steps) | 66.2k | $0.10/MTok | $0.0066 | 19% |
| Conversation reads (context block, tool results and earlier output, read again) | 16.3k | $0.10/MTok | $0.0016 | 5% |
| Cache writes, 5 min (context block, tool results, output of the tool steps) | 5.6k | $2.50/MTok | $0.0140 | **40%** |
| Output (thinking, tool inputs, sentence) | 1,275 | $10/MTok | $0.0128 | **36%** |
| Uncached input | ~0 | $2/MTok | $0.0000 | 0% |
| **Total** | | | **$0.0349** | |

Baseline profile:
- **Cost:** median $0.0347, p90 $0.053, max $0.1006.
- **Cost per passed answer:** $0.0383 (95 of 104 passed).
- **Steps:** mean 4.41, median 4.

  | Steps | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 11 |
  |---|---|---|---|---|---|---|---|---|---|
  | Answers | 6 | 16 | 45 | 19 | 10 | 4 | 2 | 1 | 1 |

- **Tool calls:** 3.64 per answer.
- **Common tool sequences:**

  | Sequence | Answers |
  |---|---|
  | table > sql > present | 30 |
  | guide > present | 13 |
  | entity > table > sql > present | 11 |

- **Time:** 11.1 s on average, and **the first sentence reaches the user at 10.3 s**.

The dev data (61 answers since 2026-10-20) is a different mix: it includes follow-ups and testers' questions.

| Measure | Average | Median |
|---|---|---|
| Cost per answer | $0.047 | $0.034 |
| Steps | 4.09 | |
| Time | 10.8 s | |
| Output tokens | 1,261 | |
| Cache reads | 82.5k | |
| Cache writes (5 min) | 5.9k | |

In the same data:
- 26 of the answers are follow-ups (43%);
- 6 wrote the hourly prefix;
- 4 were corrected by the fact check.

---

## 4. Bottlenecks

### Confirmed

**B1. A follow-up asked more than 5 minutes after the last answer writes the whole conversation again.** *Confirmed (request 1). Affects input and caching.*

- **Where:** `AnthropicConversation.SendAsync`, `AnthropicConversation.cs:152`. The conversation's breakpoint is the automatic one, with the default 5-minute TTL. Only the system blocks have 1h (`AnthropicConversation.cs:54`).
- **Evidence:**
  - Request 1 came 5.5 minutes after the previous answer (09:12:12 → 09:17:44).
  - Step 1 found the hourly prefix (no 1h write) but not the conversation. It wrote 14,651 tokens. About 12k of them (estimate) were the two earlier exchanges, which cost ≈ $0.03.
  - Follow-ups inside 5 minutes cost $0.011–0.03 in the same data.
  - In the dev data, 2 of 26 follow-ups were cold: one after 5.5 minutes (14,651 written) and one after 20.1 minutes (9,016 written). The production share is unknown.
- **Why it matters:** a conversation stays open for 60 minutes without activity (`SessionIdleMinutes`). Any follow-up between minute 5 and minute 60 pays this cost today.

**B2. A rejected `present_answer` costs a whole step.** *Confirmed. Affects tool calling and time.*

- **Where:** `Tools/PresentAnswerTool.cs`:
  - `BuildData` (`:321-326`): "Pass a result_id … or use chart 'none'."
  - The headline checks (`:405`, `:416`, `:421`).
  - The `result_id` description (`:98`): "… Omit when chart is 'none'." It never says the field is required otherwise.
- **Evidence:**
  - In request 1, the first call had `chart: "bar"` and no `result_id`. It was rejected, and the second call added `"result_id": "r5"`.
  - In the baseline, **8 of 104 answers** had a rejection:

    | Rejection | Answers |
    |---|---|
    | Label with figures or dates (the schema already says "No digits") | 3 |
    | Headline with no result to point at | 3 |
    | Wrong `result_id` | 1 |
    | Non-numeric column | 1 |

  - In the dev data, 5 of 70 `present_answer` calls failed.
- **Cost:** one more step each time: a prefix read, a conversation read, the repeated call's output, and about 2.5–3 s. These checks protect accuracy, so the fix is to get the first call right, not to relax them.

**B3. Every answer spends a last model call just to write its sentence.** *Confirmed in structure; the size needs measurement. Affects time and output.*

- **Where:** `AskAgent.RunLoopAsync`. After a valid `present_answer`, the result goes back to the model, and the model makes another call to write the sentence and end the turn.
- **Evidence:** the most common pattern is "table > sql > present" plus the sentence step, which makes 4 steps. The first sentence reaches the user at 10.3 s of 11.1 s.
- **Cost:** the step reads the whole prefix ($0.0015) and the conversation, plus whatever it thinks, and takes about 2.5–3 s.

**B4. Table details are fetched per conversation, in 75% of answers.** *Confirmed. Affects input and tool calling.*

- **Where:** the rule at `SystemPromptBuilder.cs:35`, and `Tools/GetTableInfoTool.cs`.
- **Evidence:** 78 of 104 answers call it. `DistributorSalesRecords` (13,284 characters) is fetched in 31 answers.
- **Cost:** each fetch is written once (≈ $0.012–0.017 for `DistributorSalesRecords`) and is often a step of its own.
- **Whether moving it is a saving depends on traffic** (R5).

**B5. Exploratory SQL fills the conversation.** *Confirmed in request 2; how often it happens needs measurement.*

- **Evidence:** request 2 ran three queries:
  - the raw event list (50 rows shown, 7,911 characters);
  - a re-aggregation (140 rows, 50 shown, 4,818 characters);
  - a filtered query (86 rows, 3,904 characters).

  Each one is written once and read on every later step.
- **Not established:** whether one query would have given the right answer. That needs the eval.

**B6. Every step reads the prefix again.** *Confirmed.* This is 19% of an average answer, the biggest read item. The only levers are fewer steps or a smaller prefix.

**B7. The time is spent in the model.** *Confirmed.*
- Running the tools takes 3–5% of the time (`run_sql` averages 299 ms).
- The steps run one after another, at about 2.5–3.4 s each.
- So the number of steps is the lever on time.

### Checked and not a problem

- **Uncached input is about 0.** The prefix and the conversation are cached as designed: the tools are sorted, the system is built once, and the fingerprint guards replays.
- **No duplicate LLM calls.** The title runs once per conversation, after the answer. The fact checks are code. The repeat answer is off.
- **Context editing** starts at 100k input tokens. It was not reached here: the largest request was about 35k. Its effect in long conversations is unmeasured, because `ContextTokensCleared` is only logged (`AnthropicConversation.cs:269`).
- **Fact-check corrections** happen in 6 of 104 baseline answers and 4 of 61 dev answers, adding 1–3 steps each. They protect accuracy. Keep them.

---

## 5. Recommendations

Effort is the work to build the change. Cost figures are per answer unless stated. "Eval" means the 104-case baseline: about $4 per paid run, and it needs your approval.

### R1. Keep the conversation cached for the hour after an answer
*High impact on follow-ups, low effort. Confirmed (B1).*

- **Where:** `AnthropicConversation.SendAsync` (the top-level `CacheControl`, `:152`).
- **Now:** the conversation's breakpoint lives 5 minutes, so any follow-up after 5 minutes writes the history again.
- **Change:** on the request that follows a valid `present_answer` (the likely last step), put an explicit **1h** breakpoint on the last block in place of the automatic 5-minute one.
  - Only the part after the previous cache hit is written at the 1h rate, which here is the `present_answer` result: a few hundred tokens at $4 instead of $2.50 per MTok.
  - A follow-up within the hour then reads the history at $0.10/MTok.
  - **Don't** make every conversation breakpoint 1h. Request 2's 20k written tokens would cost 60% more.
- **Expected impact:** −$0.02 to −$0.03 per cold follow-up, about 45% of request 1.
  - Averaged over all questions: about −2% if 8% of follow-ups are cold (the dev share), about −7–9% if 30% are.
  - The first step of a cold follow-up is also faster, because less is written.
- **Risks:** the answers don't change; the bytes are the same. Two API rules apply:
  - a 1h entry must come before any 5-minute entry in the same request;
  - at most 4 breakpoints per request (today: 1–2 system plus 1).

  Confirm the billing with one small paid test (under $0.10): ask a follow-up after 6 minutes, and expect the history as a cache read.

### R2. Get `present_answer` right on the first call
*Medium impact on the affected answers, low effort. Confirmed (B2); the fix needs a check.*

- **Where:** the `PresentAnswerTool` definitions (`:69` headline label, `:73` headline `result_id`, `:98` `result_id`), `BuildData` (`:321-326`), and the headline checks (`:405-421`).
- **Change, in order of risk:**
  1. **Wording only:**
     - `result_id`: "Required whenever chart isn't 'none'."
     - headline `result_id`: "Required when there is no table."

     This covers 4 of the 8 baseline rejections, plus request 1. The label rule is already in the schema, so wording won't fix the 3 label cases; leave that guard as it is.
  2. **Server-side default:** when `chart` isn't 'none', `result_id` is missing, and this answer produced **exactly one** result, use that result. This saves the step, but it changes business logic (the server picks the data). It needs your yes and the eval.
- **Expected impact:** one fewer step in about 8% of answers.
  - On those answers: −$0.006–0.008 and −2.5–3 s, which is −20–25% of their time.
  - Averaged over all questions: about −1.5% of cost.
- **Risks:** none for option 1. For option 2, binding the wrong result is ruled out only when there is exactly one result.

### R3. Let `present_answer` end the answer
*High impact, high effort. Needs the eval. This is your parked idea, "present_answer carrying the text".*

- **Where:**
  - `AskAgent.RunLoopAsync`: the loop's end condition, and the fact check at `:269-276`;
  - `PresentAnswerTool`: a new field for the sentence;
  - the answer stream and the FE events.
- **Now:** after a valid `present_answer`, the loop calls the model once more, only to write the sentence.
- **Change:** `present_answer` carries the sentence. When the call is valid and the sentence passes the fact check, the loop ends with no further model call. If the fact check fails, today's correction round runs.
- **Expected impact (estimate):** one fewer step in most answers.
  - Cost: −$0.002 to −$0.004 per answer, 6–11%. That is the prefix and conversation reads, plus any thinking in that step.
  - Time: −2.5–3 s, **about 25% of the median answer time**.
  - The sentence could also appear together with the card.
- **Risks:**
  - The sentence is written before the server has checked the card.
  - The fact check and the streaming need rewiring.
  - It needs a full eval, compared against 95/104.

### R4. Record per-step usage before tuning anything else
*No behaviour change, $0.* See section 7. R5, R8 and R9 can't be decided without it.

### R5. Put the most-used table's details in the cached prefix, only if traffic supports it
*Medium impact, medium effort. Needs the production traffic and the eval (B4).*

- **Where:** `SystemPromptBuilder` (`SystemPrompt`, `:81`), the rule at `:35`, and `GetTableInfoTool`.
- **Change:** add the `DistributorSalesRecords` details (fetched in 30% of answers) to the system block, and change the rule so the model knows that table's details are already given.
- **Arithmetic** (estimate, baseline mix, about 5k tokens):

  | Effect | Amount |
  |---|---|
  | Added cost, every answer | +$0.0022 (5k × 4.41 steps × $0.10/MTok) |
  | Added cost, every hourly prefix write | +$0.020 |
  | Saved, in the 30% of answers that fetch it | The write (about $0.0125) and usually one step (about $0.003–0.004) |
  | **Net** | **≈ −$0.0025 per answer (about −7%)**, and one fewer step in about 30% of answers |

  **Break-even against the hourly write: about 8 answers per hour of activity.** Below that, this costs more than it saves.
- **Risks:**
  - The model sees these details on every question, which could change how it uses other tables.
  - The rules stay word for word, but run the eval.
  - It changes the prefix, so every cached prefix is written once again at deploy time.

### R6. Aggregate-first SQL, or tighter result limits for the model
*Needs measurement, then the eval (B5).*

- **Where:** the `run_sql` description and the instructions; `IntelligenceOptions.MaxRowsForModel` (50) and `MaxResultCharactersForModel` (12,000).
- **Measure first:** how often an answer runs two or more `run_sql` calls on the same tables when only the last one feeds `present_answer`. `AskToolCalls` has the SQL and the row counts, and the transcript has the `result_id` that was used.
- **Risk:** lower limits can hide rows the model needs. Don't change them without the eval.

### R7. Send the per-question context only when it has changed
*Low to medium impact, medium effort. Needs a byte check and the eval.*

- **Where:** `AskAgent.BuildUserMessage` (`:138`).
- **Change:** if the block is byte-identical to the previous question's block in this conversation, send a one-line "context unchanged" note. Send it in full when anything changes (the date, the brand data or the access), and always on a replay or a fresh start.
- **Expected impact:** about −1.2–1.7k tokens written per follow-up, which is −$0.003–0.004 plus later reads. Averaged over all questions: about −3–4%.
- **Risk:** the model must keep applying the access rules from the earlier block. Eval the follow-up cases.

### R8. Prefix TTL, 1 hour or 5 minutes: decide from production traffic
*Needs measurement.*

- **The trade-off:**
  - A 1h write costs $0.060 (Standard). A 5-minute write costs $0.0375.
  - 1h wins when questions arrive less often than every 5 minutes but more often than hourly.
- **What to measure:**
  - the 1h writes per day (`CacheWriteOneHourTokens > 0`);
  - the gaps between questions, per fingerprint.
- **Remember:** each distinct fingerprint (audience × web-search setting) has its own hourly write.

### R9. Effort low against medium
*A trade-off that needs the eval.*

- Output is 36% of the cost and most of each step's time, so this is the biggest unknown.
- Run the baseline at `low`, about $4 with your approval, and compare:
  - the pass rate (95/104 today);
  - the cost per passed answer;
  - the time.
- Adopt it only if the pass rate holds. Change effort per deployment, never mid-conversation, because changing it invalidates the conversation's cache.

### R10. Trim the prefix
*Low impact. Not recommended now.*

- Each 1k tokens removed saves about $0.0004 per answer (about 1%) and $0.004 per hourly write.
- The glossary is 34% of the prefix, but cutting it is a content decision that risks accuracy.

### R11. Context editing in long conversations
*Needs measurement.*

- Store `ContextTokensCleared`, and look at cost by question number within a conversation, before changing the trigger or the number of tool uses kept.
- Each clear writes the cache again from the first cleared item.

### Leave as they are

- The fact-check correction rounds (accuracy).
- The repeat answer (C5b), off until D297 (measured: 3 of 6 passed).
- No tool should be removed. Each one is used, and `run_sql` and `search_entity` have no errors.

---

## 6. Expected savings and their assumptions

**Assumptions**
- Prices as above.
- The prefix is 15,007 tokens (measured).
- 43% of questions are follow-ups (dev data).
- The baseline answer averages $0.0349. The dev average is $0.047.
- Token splits inside an answer are estimates.
- Production traffic is unknown. The R1 and R5 figures depend on it.

| | Change | Per affected answer | Share affected | Average per question | Time | Confidence |
|---|---|---|---|---|---|---|
| R1 | 1h conversation cache after an answer | −$0.02 to −$0.03 | Cold follow-ups: 3% of questions (dev) to about 13% (if 30% of follow-ups are cold) | −2% to −9% | The cold follow-up's first step is faster | Mechanism confirmed; size depends on the gaps |
| R2 | `present_answer` right first time | −$0.006 to −$0.008, −2.5–3 s | About 8% | About −1.5% | −2.5–3 s on those answers | Issue confirmed; fix needs a check |
| R3 | `present_answer` ends the answer | −$0.002 to −$0.004, −2.5–3 s | Most answers | −6% to −11% | **About −25%** | Needs the eval |
| R5 | `DistributorSalesRecords` details in the prefix | −$0.012 to −$0.016 (30%) / +$0.002 (70%) | All | About −7%, minus the hourly write | −1 step on 30% | Needs traffic and the eval |
| R7 | Context once per conversation | −$0.003 to −$0.004 | 43% | −3% to −4% | — | Needs a check and the eval |
| R9 | Effort low | Unknown | All | Unknown (output is 36%) | Unknown | Needs the eval |

**Totals** (the changes overlap, so the parts don't simply add up):
- **R1 + R2** (low effort, no change to the logic): **about 3–10%** of cost.
- **R3, R5 and R7** after the eval: **about 15–20%** more, and about 25–35% less time.

**Applied to your examples**
- **Request 1** with R1 and R2: the cold write becomes a read (−$0.029) and the rejected call disappears (−$0.006, −2.5 s). It would have cost **about $0.029 instead of $0.0636**.
- **Request 2** with R3: −1 step, about −$0.004 and −2.5–3 s. If one query had been enough (R6, unproven), two more steps and about 12.7k characters of results would go too.

---

## 7. Metrics and logging

### Stored today

| Table | Fields |
|---|---|
| `AskMessages` (per answer) | `InputTokens`, `OutputTokens`, `CacheReadTokens`, `CacheWriteTokens`, `CacheWriteOneHourTokens`, `CostUsd`, `SharedCacheCostUsd`, `Steps`, `ElapsedMilliseconds`, `FactCheckCorrected`, `Status`, `ErrorMessage`, `Effort`, `PromptFingerprint`, `UsageOrganizationID`, `TranscriptJson`, `CreatedOn` (when the question started) |
| `AskToolCalls` | `Tool`, `InputJson`, `Sql`, `DurationMilliseconds`, `RowCount`, `IsError`, `ErrorText` |
| `AskFeedback` | `Rating` (Up/Down), `Reason` |

### Metrics you can compute now with SQL only

| Metric | How |
|---|---|
| Average cost per question | `AVG(CostUsd)`. For the platform's cost, add `SharedCacheCostUsd`. |
| Average input and output tokens | `InputTokens + CacheReadTokens + CacheWriteTokens`; `OutputTokens` |
| Cache read and write tokens | `CacheReadTokens`, `CacheWriteTokens`, `CacheWriteOneHourTokens` |
| Cache hit rate | `CacheReadTokens / (InputTokens + CacheReadTokens + CacheWriteTokens)`. **Show the writes' share of cost next to it.** The hit rate is 87–94% while writes are 40–58% of cost. |
| Model calls per question | `Steps` |
| Tool calls per question | `COUNT(AskToolCalls)` per message |
| Response time | `ElapsedMilliseconds` (p50, p90) |
| Cost per organization | `GROUP BY UsageOrganizationID` |
| Cost per successful answer | `SUM(CostUsd)` over all answers, divided by the number with `Status = Answered` and no `Down` rating |
| Hourly prefix writes per day | Count of answers with `CacheWriteOneHourTokens > 0` |
| Cold follow-ups | Within a conversation: next `CreatedOn` − (previous `CreatedOn` + `ElapsedMilliseconds`) > 5 minutes, along with that answer's `CacheWriteTokens` |
| `present_answer` rejections | `AskToolCalls` where `Tool = 'present_answer' AND IsError` |

### Missing (add these first, since R4 depends on them)

1. **Usage per step.** For each `SendAsync` call: input, cache read, 5-minute write, 1h write, output, stop reason, time to first token, and model time. `AnthropicConversation` already reads the usage, so only storage is needed.
2. **Thinking against visible output.** The thinking isn't returned (display "omitted"). Count the visible text and `tool_use` tokens per step and subtract.
3. **Result size per tool call.** Characters, and estimated tokens, on `AskToolCalls`.
4. **Steps added by fact-check corrections.** `FactCheckCorrected` is only a yes/no flag.
5. **`ContextTokensCleared` per answer.** It is only logged today (`AnthropicConversation.cs:269`).
6. **How the conversation was loaded:** from memory, replayed, or started fresh with `<earlier_conversation>`. Together with the gap since the previous answer, this explains the cold writes.
7. **Time before the first model call:** access, brand data and opening the conversation.
8. **Web searches per answer.** They are priced in `CostBreakdown`, and `AskExchangeLog.WebSearches` counts them, but the count isn't stored on `AskMessages`.

---

## 8. Roadmap

| Phase | Work | Cost | Gate |
|---|---|---|---|
| 0. Measure | R4 logging (section 7); dashboard queries on today's columns; the free `count_tokens` for the prefix parts; a production pull of follow-up gaps, hourly writes per day, answers per hour, and cost by question number | $0 | Your OK for `count_tokens` (it uses the API key) |
| 1. Confirmed, low effort | R1; R2 option 1 (wording). Replay tests, then one small paid check: a follow-up after 6 minutes, the rejection cases Q08, FU3 and Q81, and request 1's question. | Under $0.50 | Your approval of the paid check |
| 2. Structural, eval-gated | R3, then R7; R5 only if traffic is above break-even. One package each, each with a full eval against 95/104. | About $4 per eval | Your approval of each run |
| 3. Trade-offs | R9 effort sweep; R6 SQL guidance; R8 prefix TTL, decided on the phase 0 data | About $4 per eval | Your approval |

---

## 9. Top five recommendations

1. **R1: keep the conversation cached for an hour after a valid `present_answer`.**
   - Request 1 shows this was ≈ $0.03 of its $0.0636.
   - Low effort, and the answers don't change.
2. **R4: record usage per step**, along with the thinking/visible split, the tool result sizes, the gap since the last answer and how the conversation was loaded.
   - $0, and no behaviour change.
   - It turns R5, R8 and R9 from estimates into decisions.
3. **R3: let `present_answer` end the answer.**
   - One fewer model call in most answers: about 6–11% of cost and **about 25% of the time**.
   - Gated on the eval.
4. **R2: get `present_answer` right on the first call.**
   - 8% of answers lose a step today.
   - Change the wording first. Default the `result_id` only with your yes.
5. **Measure production traffic, then decide R5** (`DistributorSalesRecords` details in the prefix, break-even about 8 answers per hour) **and R8** (the prefix TTL).
   - Both save or lose money depending on answers per hour.

The biggest unknown is effort (R9), since output is 36% of the cost. It is worth one paid eval run once 1–4 are in place, if you approve it.
