# LET IT SNOW — shared check-off sync contract

The standalone LET IT SNOW page (Weezy-Baby) and the San Tings journal
LET IT SNOW tab share ONE check-off state, stored in Supabase. Check a row
in either place and the other place shows it on its next load.

## Backend

- **Supabase project:** the same project Elsewhere uses (so the existing
  keep-alive pings keep it awake)
  - Project URL: `https://srjwwoplkuzftiqtprwn.supabase.co`
  - Project ref: `srjwwoplkuzftiqtprwn`
  - Key: the project's **anon / publishable (public) key** — safe to embed
    in client code. Never put a service-role key in either client.
- **Table:** `public.let_it_snow_checks`
  - `row_key` text, primary key
  - `checked` boolean, not null, default false
  - `updated_at` timestamptz, not null, default now()
- **Setup (one time):** run `let_it_snow_checks.sql` (in this repo under
  `supabase/let_it_snow_checks.sql`) in the Supabase dashboard SQL editor.
  It creates the table, enables RLS, and gives the anon role select /
  insert / update on this table only. There is deliberately **no delete
  policy**: unchecks and resets upsert `checked = false`.
- **REST access (both clients):** standard PostgREST with headers
  `apikey: <anon key>` and `Authorization: Bearer <anon key>`.
  - Read all: `GET /rest/v1/let_it_snow_checks?select=row_key,checked,updated_at`
  - Write: `POST /rest/v1/let_it_snow_checks` with
    `Prefer: resolution=merge-duplicates` and a JSON array of
    `{row_key, checked, updated_at}`.

## Row-key scheme

Both sides compute the key from the plan row itself — no positional ids
(the old `b<block>:<row>` ids misalign whenever a plan row is added):

```
lis1|<block date>|<row due date>|<amount, exactly 2 decimals>|<original label>
```

- Block date and due date are ISO `YYYY-MM-DD` from the plan data.
- Amount is the row amount formatted with exactly two decimals
  (`1370.00`, `118.59`) — JS: `(Math.round(amt*100)/100).toFixed(2)`.
- Label is the row's **original plan label, exactly as in the plan data**
  (emoji and all, e.g. `🟦 Platinum`, `Klarna · TableCheck`) — never a
  renamed/display label. Both apps rename only as a display overlay.
- Verified against the current plan (45 blocks, 446 rows): all 446 keys
  are unique, and the tuple (label, amount, due) alone is already unique.

Example: `lis1|2026-12-15|2026-12-18|1370.00|Car note`

## Sync rules

- The table only ever stores rows that have been touched at least once.
  **A missing row means "unchecked"** — it is not an error.
- **Uncheck = upsert `checked: false` with a fresh `updated_at`.**
  Never delete the row; the false row is what tells the other side the
  uncheck happened. Reset-all = upsert `checked: false` for every key.
- **Conflict rule: latest `updated_at` wins.** Clients send their own
  ISO-8601 UTC timestamp on every upsert. On load, each side merges:
  for each key, whichever of (remote row, local record) has the later
  `updated_at` is the truth; local-only checks are pushed up.
- Legacy migration (already in the page): pre-sync localStorage used
  positional ids `b<block>:<row>` under `bling-checks-v1`. On first load
  of the sync build they are translated to row keys via the plan data,
  and any check not yet in Supabase is pushed up with an epoch
  `updated_at` (`1970-01-01T00:00:00.000Z`) so a real write anywhere
  newer always beats the migrated value — no existing check is lost.
- localStorage remains each client's offline cache; failed pushes are
  queued and retried on the next load.

## Activation checklist

1. Run the SQL in the Supabase dashboard (project above).
2. Weezy-Baby page: paste the anon key into `SB_KEY` in `index.html`
   (top of the main script, next to `SB_URL`) and push — sync turns on;
   while `SB_KEY` is empty the page behaves exactly as before.
3. Journal tab: implement the same read/merge/upsert against the same
   table and key scheme (the journal already keys its plan rows by
   original label; it must build the full `lis1|...` key from its row's
   block date, due date, amount and original label).
