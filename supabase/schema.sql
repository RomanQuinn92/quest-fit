-- Quest Fit: one saved copy of app data per account.
-- Run once in Supabase: SQL Editor > New query > paste > Run.

create table if not exists public.saves (
  user_id    uuid primary key references auth.users (id) on delete cascade,
  username   text not null,
  data       jsonb not null,
  updated_at timestamptz not null default now()
);

alter table public.saves enable row level security;

-- Signed-in users may use the table at all; the policies below limit them to their own row.
grant select, insert, update, delete on public.saves to authenticated;

-- Each signed-in user can see and change only their own row.
drop policy if exists "saves: read own"   on public.saves;
drop policy if exists "saves: insert own" on public.saves;
drop policy if exists "saves: update own" on public.saves;
drop policy if exists "saves: delete own" on public.saves;

create policy "saves: read own"   on public.saves for select to authenticated using (auth.uid() = user_id);
create policy "saves: insert own" on public.saves for insert to authenticated with check (auth.uid() = user_id);
create policy "saves: update own" on public.saves for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "saves: delete own" on public.saves for delete to authenticated using (auth.uid() = user_id);
