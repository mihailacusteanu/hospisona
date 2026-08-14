# Hospisona

A communications platform POC for hospitality businesses, built for the Sona case study. Two goals from the brief: make staff feel part of something bigger than their shift, and replace WhatsApp for internal comms.

What's inside:

- **Feed** — company-wide posts with emoji reactions. Anyone on staff can post. Updates live.
- **Kudos** — private recognition: 3 kudos per person per week, givable from a feed post or a DM. Givers stay anonymous.
- **Kudos board** — weekly received counts, sorted desc, re-ranks live. Resets Monday midnight (Europe/London).
- **Chat** — one public channel (`# Everyone`) plus 1:1 DMs, real-time via Phoenix PubSub, with online presence dots.

How it was built — the product decisions, the AI workflow, and the gherkin2llm feature files that drove implementation — is documented in [BUILD_LOG.md](BUILD_LOG.md) and `features/`.

## Running it

Requires Elixir 1.17+, Erlang/OTP, and PostgreSQL running locally.

* Run `mix setup` to install dependencies, create the database, and seed the demo data
* Start the server with `mix phx.server`
* Visit [`localhost:4000`](http://localhost:4000)

## Demo staff accounts

`mix ecto.setup` (part of `mix setup`) seeds the staff roster of The Grand Pines
Hotel. All seeded users share the same password so switching users during a
demo is fast:

**Shared password:** `hospitality123`

| Name          | Job                     | Email                 |
| ------------- | ----------------------- | --------------------- |
| Elena Marin   | General Manager         | elena@grandpines.com  |
| Ana Petrescu  | Front Desk Receptionist | ana@grandpines.com    |
| Marco Rossi   | Head Chef               | marco@grandpines.com  |
| Grace Okafor  | Housekeeping Lead       | grace@grandpines.com  |
| Jack Doyle    | Bartender               | jack@grandpines.com   |
| Sofia Alvarez | Sous Chef               | sofia@grandpines.com  |
| Liam Byrne    | Concierge               | liam@grandpines.com   |

## The two-browser demo

The whole app is real-time, so the best way to see it is two browser windows side by side (one of them private/incognito):

1. Log in as Elena in one window and Marco in the other.
2. Open **Chat → # Everyone** in both: messages appear instantly in the other window, presence dots show who's online.
3. Start a DM between them from the colleague list.
4. Post on the **Feed** as Marco; watch it appear live for Elena, react to it, give Marco a kudos from the post.
5. Open the **Kudos board** in one window and give kudos from the other — the board re-ranks live. The budget indicator drops to 0 after 3 kudos.
