-- ============================================================
-- LET IT SNOW shared check-offs
-- Run ONCE in the Supabase dashboard SQL editor for the
-- Elsewhere project (srjwwoplkuzftiqtprwn).
-- Creates the one table the Weezy-Baby page and the San Tings
-- journal LET IT SNOW tab share. Check marks only -- no amounts,
-- no plan content, nothing about Elsewhere's own tables.
-- ============================================================

create table if not exists public.let_it_snow_checks (
  row_key    text primary key,
  checked    boolean not null default false,
  updated_at timestamptz not null default now()
);

alter table public.let_it_snow_checks enable row level security;

-- The public anon key may read and write check state on THIS
-- table only. No delete policy on purpose: unchecking and the
-- reset button upsert checked=false instead of deleting rows.
grant select, insert, update on public.let_it_snow_checks to anon;
grant select, insert, update on public.let_it_snow_checks to authenticated;

drop policy if exists "lis_checks_anon_select" on public.let_it_snow_checks;
create policy "lis_checks_anon_select" on public.let_it_snow_checks
  for select to anon using (true);

drop policy if exists "lis_checks_anon_insert" on public.let_it_snow_checks;
create policy "lis_checks_anon_insert" on public.let_it_snow_checks
  for insert to anon with check (true);

drop policy if exists "lis_checks_anon_update" on public.let_it_snow_checks;
create policy "lis_checks_anon_update" on public.let_it_snow_checks
  for update to anon using (true) with check (true);
