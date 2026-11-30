# Ask Caboodle — demo runbook (local, 2026-11-30)

## 0. Before you start (2 minutes)

- **Import Wizard can stay half-running.** Its API is on port 5199, Ask Caboodle's on 5000, so both APIs can run together. Both FE apps use the same ports (app 3000, admin 3004), so **stop the Import Wizard FE dev servers** (Ctrl+C in their terminals) before starting Ask Caboodle's, and start them again after the demo.
- **Two browser windows:** NextAuth cookies on `localhost` are shared across ports. Use one normal window for the admin panel and one incognito window (or another Chrome profile) for the app.
- Both share the local database `caboodle_dev`, which has every Ask Caboodle migration applied, "Organizations can ask" on and the Ask Caboodle module on for every brand.

## 1. Start the backend (port 5000)

Visual Studio: open `D:\Fork\Caboodle BE Repository\caboodle.backend-ask-caboodle\caboodle.sln` (the Ask Caboodle worktree, not your main `caboodle.backend` folder), choose the launch profile **Caboodle.Api.Development**, and run.

Or in a terminal:

```powershell
cd "D:\Fork\Caboodle BE Repository\caboodle.backend-ask-caboodle"
$env:ASPNETCORE_ENVIRONMENT = "Development"
dotnet run --project caboodle/src/Hosts/API/API.csproj --launch-profile Caboodle.Api.Development
```

It reads the Claude key from your Windows `ANTHROPIC_API_KEY` (the committed key was removed from the settings file today). If you rotated the key, update that variable first and open a new terminal / restart Visual Studio. Ready when `http://localhost:5000/swagger` loads.

## 2. Start the app (port 3000) and the admin panel (port 3004)

```powershell
cd "D:\Fork\Caboodle FE Repository\caboodle.web-ask-caboodle"
npx next dev -p 3000
```

```powershell
cd "D:\Fork\Caboodle FE Admin Repository\caboodle.admin-ask-caboodle"
npx next dev -p 3004
```

Use `npx next dev`, **not** `yarn dev`: `yarn dev` loads `.env.development` (the staging API) first, and the local override `.env.development.local` (`http://localhost:5000`, already in place in both folders) then doesn't apply. If the admin panel complains about Turbopack, add `--webpack`.

## 3. Sign in

- **Admin panel** `http://localhost:3004` (normal window): your platform admin account (`admin@caboodle.com`). Menu → Ask Caboodle → **Ask**.
- **App** `http://localhost:3000` (incognito): a Bubbies member (brand company), a member of the brokerage "Caboodle Admin" (connected to Bubbies and Rise & Puff), and a Bubbies organization admin for the usage tab. The login page takes `?email=`.

## 4. Demo script (about 20 minutes)

The data ends in September 2026, so name the months ("in September 2026") rather than "last month". Each question costs about 3 cents; the first one after an idle hour about 6 cents more (the shared prompt cache).

**Admin panel, "Ask as: All of Caboodle"**
1. "Which organizations have Ask Caboodle switched on?" — whole-system answer, the trace with SQL, the cost line with dollars, credits and the cost breakdown.
2. "Which brokerages are connected to Mekhala?"

**Admin panel, "Ask as: Bubbies"** (the organization picker; a new conversation starts)
3. "How many cases did we ship in September 2026, and how does that compare to September 2025?" — headline, the change, Pin it.
4. "How are we doing at Fresh?" — the clarify options, the brand's biggest Fresh customers first; pick one, then **Remember** the name.
5. "How do I invite a colleague to our organization in Caboodle?" — steps in the app from the guide.
6. "What's the difference between a TPR and an EDLP promotion in Caboodle?" — a concept from the guide.

**Admin panel, "Ask as: Caboodle Admin" (a brokerage), no brand picked**
7. "Which of my brands shipped the most cases in September 2026?" — one row per brand.

**Admin panel, other screens:** Pinned reports (the pin from step 3, switch its period), Prompt gallery (run a starter), Flight Recorder (today's questions, cost per question, the eval card), Usage & Budgets (credits next to dollars), Settings ("Organizations can ask", "Reuse verified answers" off).

**App, as a Bubbies member:** the Ask Caboodle section on the dashboard; "How much did we ship to Albertsons in Q3 2026?" — credits under the answer (no dollars, no tokens), "Show as chart / Show as table", the waiting visuals while it works.

**App, as a Caboodle Admin brokerage member:** the "Ask about" picker (All your brands, or one brand).

**App, as a Bubbies organization admin:** "Who are the members of our organization and their roles?"; then Organization → **Ask Caboodle usage** (questions today, credits this month, per member).

## 5. If something goes wrong

- **The app shows staging data or "network error":** it was started with `yarn dev`; stop it and use `npx next dev -p 3000`.
- **Every question fails with an authentication error:** `ANTHROPIC_API_KEY` isn't set for the process that runs the API (open a new terminal or restart Visual Studio after changing it).
- **"Ask Caboodle isn't open to organizations yet":** Settings → "Organizations can ask" is off.
- **A member sees no Ask Caboodle:** the brand lacks the Ask Caboodle module, or the user's role has no access to it (that's the guard working).
- **Signed in to the wrong app:** sign out, or use separate browser windows (cookies are shared across localhost ports).
- **After the demo:** stop these servers and restart the Import Wizard FE dev servers.
