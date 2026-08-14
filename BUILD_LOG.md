# Build Log

How I got from the brief to this POC. Written for the reviewers.

## Reading the brief

The brief has two goals: make staff feel part of something bigger, and replace WhatsApp internally.

My first read: the real business need is the first one. Chat is table stakes — any app does chat. What WhatsApp can't do is make a housekeeper feel connected to the whole hotel. So the feed and recognition get the emphasis. Chat stays deliberately simple.

## Shaping the product (with AI)

I brainstormed the scope with Claude before writing any code. A few things changed along the way:

- **First draft was a balanced slice**: chat and feed as equals, chat getting the fancy engineering (presence, unified conversation model). I compared this against a second AI perspective that argued the opposite — structured communication is the product, chat is commodity. I landed in between: keep real chat, but the belonging features carry the product story.
- **Kudos started overcomplicated.** I had three overlapping rules: a weekly count, one-kudos-per-day from DMs, quick-kudos from posts. The AI pushed back — three constraints, one product idea. Simplified to a single rule: each user gets 3 kudos per week, givable from anywhere. Scarcity is what makes them meaningful.
- **Kudos are given privately** so people give them freely. What's public is a weekly board of kudos *received*, count only, sorted desc. Giver stays anonymous. (If the board feels harsh on people at zero, the cheap fix is showing only the top 5 — noted, not built.)
- **Auth flip-flop.** First plan was pick-a-user login with no passwords — fastest to demo. Reconsidered: `mix phx.gen.auth` is more realistic and reviewers know it. Went with gen.auth, seeded users all share one known password so the demo stays fast. No roles for now — everyone is a regular user.

## What the POC is

- **Feed**: posts + emoji reactions. Anyone can post. This is the "part of something bigger" surface.
- **Kudos**: 3 per user per week, given privately from a post or a DM. Budget and board reset at midnight Sunday→Monday (Europe/London — started as UTC, fixed after review, see below).
- **Kudos board**: weekly received counts, sorted desc, full list.
- **Chat**: one public channel (things everyone should see) + 1:1 DMs (things you handle with one person). Unified conversation model underneath — a DM is just a 2-member conversation.
- **Real-time**: Phoenix PubSub for live messages, Presence for online dots. No extra dependencies.
- **Auth**: `phx.gen.auth`, seeded hospitality staff (front desk, kitchen, housekeeping...), shared password for demo speed.

## What I deliberately left out

Multi-tenancy, roles, comments on posts, typing indicators, read receipts, attachments, push notifications, group DMs. Each was considered and cut to keep this buildable in half a day and easy to modify live.

## Engineering choices worth defending

- **Weekly reset is a query, not a job.** Kudos budget and board are computed over the current calendar week from `inserted_at`. No cron, no stored counters, nothing to drift.
- **One conversation model for channel and DMs.** One message pipeline, one PubSub topic pattern, one UI component. Less code, and a DM can become a group later without a migration of ideas.
- **LiveView everywhere.** The whole app is server-rendered real-time. Two browser windows side by side is the demo.

## From decisions to features

With the scope settled, I turned the decisions above into a comprehensive feature list in Gherkin format using **gherkin2llm**, a custom LLM development app I built. The Gherkin scenarios are the living requirements: gherkin2llm takes them and drives the implementation.

The result started as 14 feature files in `features/`, organized into three milestones (foundation → comms → belonging) with an explicit dependency graph in `.gherkin2llm.json` — so features get implemented in the right order. It grew to 19 as reviews produced new features (see below). The product reasoning travels inside the feature files themselves (why kudos are anonymous, why one weekly budget rule, why one conversation model), so the implementing agent gets the "why", not just the "what".

This is also the live-iteration story: customer feedback becomes an updated scenario, and the scenario becomes updated code and tests.

## How the build actually went

Each feature was implemented by gherkin2llm in its own git worktree with its own Claude session, following the dependency graph — independent features ran in parallel. After each milestone I had a separate AI session review the merged result against the feature files and run the full test suite.

The loop ran in both directions:

- The milestone 1 review noticed the nav showed emails while seeded staff had names. That became a new feature file (depending on the done ones, not editing them) and was implemented in milestone 2.
- One implementation session died silently: the "weekly kudos budget" tmux window closed without doing anything. The status stayed not-done in gherkin2llm, the review confirmed no code had landed, and a re-trigger fixed it. The status file told the truth when the process didn't.
- The milestone 3 review found four things worth fixing: a race in the budget check (check-then-insert), the week boundary being UTC instead of the business timezone, a kudos board that didn't update live, and a piece of dead code. All four became feature files — a whole milestone 4 born from review findings. The race fix came back with a real concurrency test: two sessions outside the SQL sandbox racing for the last kudos, exactly one winning.

Final state: 19 features, 4 milestones, 247 tests, 0 failures.

## How I worked with AI

- Brainstorm-first workflow: no code until scope was agreed. Claude asked one question at a time (tenancy, auth, feed shape, chat scope, polish level) and I picked; disagreements above are documented where they happened.
- Cross-checked the product thesis against a second LLM's take and stole its best idea (emphasis on structured communication) while rejecting its weakest (hand-waving the chat away).
- This log, the specs, and the prompts are part of the submission — the workflow is the artefact.
