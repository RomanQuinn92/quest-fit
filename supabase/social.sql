-- Quest Fit: friends (stats only) and security-question password recovery.
-- Run once after schema.sql: SQL Editor > New query > paste > Run. Safe to re-run.

create extension if not exists pgcrypto with schema extensions;

-- Stats friends can see: the five character-sheet scores only, never meals or workouts.
create table if not exists public.stats (
  user_id    uuid primary key references auth.users (id) on delete cascade,
  username   text not null,
  stats      jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

create table if not exists public.friends (
  user_id    uuid not null references auth.users (id) on delete cascade,
  friend_id  uuid not null references auth.users (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, friend_id),
  check (user_id <> friend_id)
);

create table if not exists public.friend_codes (
  user_id    uuid primary key references auth.users (id) on delete cascade,
  code       text not null unique,
  created_at timestamptz not null default now()
);

-- Recovery answers are hashed and only reachable through the functions below.
create table if not exists public.recovery (
  user_id      uuid primary key references auth.users (id) on delete cascade,
  question     text not null,
  answer_hash  text not null,
  fails        int not null default 0,
  locked_until timestamptz
);

alter table public.stats        enable row level security;
alter table public.friends      enable row level security;
alter table public.friend_codes enable row level security;
alter table public.recovery     enable row level security;

grant select, insert, update on public.stats to authenticated;
grant select on public.friends to authenticated;
grant select on public.friend_codes to authenticated;
revoke all on public.recovery from anon, authenticated;

drop policy if exists "stats: read own or friends" on public.stats;
drop policy if exists "stats: insert own"          on public.stats;
drop policy if exists "stats: update own"          on public.stats;
drop policy if exists "friends: read own"          on public.friends;
drop policy if exists "friend_codes: read own"     on public.friend_codes;

create policy "stats: read own or friends" on public.stats for select to authenticated
  using (user_id = auth.uid() or exists (select 1 from public.friends f where f.user_id = auth.uid() and f.friend_id = stats.user_id));
create policy "stats: insert own" on public.stats for insert to authenticated with check (user_id = auth.uid());
create policy "stats: update own" on public.stats for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "friends: read own" on public.friends for select to authenticated using (user_id = auth.uid());
create policy "friend_codes: read own" on public.friend_codes for select to authenticated using (user_id = auth.uid());

-- Username is the part of the hidden address before the @.
create or replace function public.qf_username(p_id uuid) returns text
language sql stable security definer set search_path = '' as $$
  select split_part(email, '@', 1) from auth.users where id = p_id
$$;

-- Your friend code (creates one if needed; p_new = true makes a fresh one).
create or replace function public.my_friend_code(p_new boolean default false) returns text
language plpgsql security definer set search_path = '' as $$
declare c text; alphabet text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; i int;
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  if not p_new then
    select code into c from public.friend_codes where user_id = auth.uid();
    if c is not null then return c; end if;
  end if;
  loop
    c := 'QF-';
    for i in 1..6 loop c := c || substr(alphabet, 1 + floor(random() * length(alphabet))::int, 1); end loop;
    exit when not exists (select 1 from public.friend_codes where code = c);
  end loop;
  insert into public.friend_codes (user_id, code) values (auth.uid(), c)
    on conflict (user_id) do update set code = excluded.code, created_at = now();
  return c;
end $$;

-- Who a code belongs to, so the app can ask "Add <username>?" first.
create or replace function public.preview_friend(p_code text) returns text
language plpgsql stable security definer set search_path = '' as $$
declare uid uuid;
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  select user_id into uid from public.friend_codes where code = upper(trim(p_code));
  if uid is null then return null; end if;
  return public.qf_username(uid);
end $$;

-- Add the code's owner as a friend (both ways). Returns their username.
create or replace function public.add_friend(p_code text) returns text
language plpgsql security definer set search_path = '' as $$
declare uid uuid;
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  select user_id into uid from public.friend_codes where code = upper(trim(p_code));
  if uid is null then raise exception 'code_not_found'; end if;
  if uid = auth.uid() then raise exception 'own_code'; end if;
  insert into public.friends (user_id, friend_id) values (auth.uid(), uid), (uid, auth.uid()) on conflict do nothing;
  return public.qf_username(uid);
end $$;

create or replace function public.remove_friend(p_friend uuid) returns void
language sql security definer set search_path = '' as $$
  delete from public.friends where (user_id = auth.uid() and friend_id = p_friend) or (user_id = p_friend and friend_id = auth.uid())
$$;

create or replace function public.my_friends()
returns table (friend_id uuid, username text, stats jsonb, updated_at timestamptz)
language sql stable security definer set search_path = '' as $$
  select f.friend_id, public.qf_username(f.friend_id), coalesce(s.stats, '{}'::jsonb), s.updated_at
  from public.friends f left join public.stats s on s.user_id = f.friend_id
  where f.user_id = auth.uid()
  order by f.created_at
$$;

-- Recovery question. Answers are compared case- and space-insensitively.
create or replace function public.qf_norm(p text) returns text
language sql immutable set search_path = '' as $$
  select lower(regexp_replace(trim(coalesce(p, '')), '\s+', ' ', 'g'))
$$;

create or replace function public.set_recovery(p_question text, p_answer text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  if length(public.qf_norm(p_answer)) < 2 or length(trim(p_question)) < 5 then raise exception 'too_short'; end if;
  insert into public.recovery (user_id, question, answer_hash)
    values (auth.uid(), trim(p_question), extensions.crypt(public.qf_norm(p_answer), extensions.gen_salt('bf')))
    on conflict (user_id) do update set question = excluded.question, answer_hash = excluded.answer_hash, fails = 0, locked_until = null;
end $$;

create or replace function public.has_recovery() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.recovery where user_id = auth.uid())
$$;

-- Signed-out: look up a username's question (null if none).
create or replace function public.recovery_question(p_username text) returns text
language sql stable security definer set search_path = '' as $$
  select r.question from public.recovery r join auth.users u on u.id = r.user_id
  where u.email = lower(trim(p_username)) || '@users.questfit.invalid'
$$;

-- Signed-out: reset a password by answering the question.
-- Returns ok | wrong | locked | none | weak. Five wrong answers lock it for an hour.
create or replace function public.reset_password(p_username text, p_answer text, p_new text) returns text
language plpgsql security definer set search_path = '' as $$
declare uid uuid; r public.recovery%rowtype;
begin
  if length(coalesce(p_new, '')) < 8 then return 'weak'; end if;
  select id into uid from auth.users where email = lower(trim(p_username)) || '@users.questfit.invalid';
  if uid is null then return 'none'; end if;
  select * into r from public.recovery where user_id = uid for update;
  if not found then return 'none'; end if;
  if r.locked_until is not null and r.locked_until > now() then return 'locked'; end if;
  if extensions.crypt(public.qf_norm(p_answer), r.answer_hash) <> r.answer_hash then
    if r.fails + 1 >= 5 then
      update public.recovery set fails = 0, locked_until = now() + interval '1 hour' where user_id = uid;
      return 'locked';
    end if;
    update public.recovery set fails = r.fails + 1 where user_id = uid;
    return 'wrong';
  end if;
  update auth.users set encrypted_password = extensions.crypt(p_new, extensions.gen_salt('bf')), updated_at = now() where id = uid;
  delete from auth.sessions where user_id = uid;
  update public.recovery set fails = 0, locked_until = null where user_id = uid;
  return 'ok';
end $$;

revoke all on function public.qf_username(uuid) from public, anon, authenticated;
revoke all on function public.my_friend_code(boolean), public.preview_friend(text), public.add_friend(text),
  public.remove_friend(uuid), public.my_friends(), public.set_recovery(text, text), public.has_recovery() from public, anon;
grant execute on function public.my_friend_code(boolean), public.preview_friend(text), public.add_friend(text),
  public.remove_friend(uuid), public.my_friends(), public.set_recovery(text, text), public.has_recovery() to authenticated;
revoke all on function public.recovery_question(text), public.reset_password(text, text, text) from public;
grant execute on function public.recovery_question(text), public.reset_password(text, text, text) to anon, authenticated;
