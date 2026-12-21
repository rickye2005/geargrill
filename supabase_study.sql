-- GearGrill: study progress per account (mastery web, mistake review, daily streak).
-- Run once in Supabase: SQL Editor > New query > paste all of this > Run.
-- Each row belongs to one account, and only that account can read or write it.

create table if not exists public.study (
  id uuid primary key references auth.users (id) on delete cascade,
  data jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

alter table public.study enable row level security;

drop policy if exists "study: owner reads" on public.study;
drop policy if exists "study: owner inserts" on public.study;
drop policy if exists "study: owner updates" on public.study;

create policy "study: owner reads" on public.study
  for select to authenticated using (auth.uid() = id);
create policy "study: owner inserts" on public.study
  for insert to authenticated with check (auth.uid() = id);
create policy "study: owner updates" on public.study
  for update to authenticated using (auth.uid() = id) with check (auth.uid() = id);

grant select, insert, update on public.study to authenticated;
