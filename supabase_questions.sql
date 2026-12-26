-- GearGrill: the question approval queue and player-submitted questions.
-- Run once in Supabase: SQL Editor > New query > paste all of this > Run. Safe to run again.
--
-- qreview  holds the dev's accept/decline decisions on new questions written into the site (numbered N001, N002, ...).
-- qsubmit  holds questions players send in from the About page (shown as U001, U002, ...).
-- Anyone can read what's been accepted, so accepted questions go live for every player.
-- Only the dev account (username ricksleaf, the same check as isDev() in index.html) can see pending ones or decide.

create or replace function public.gg_is_dev() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles p where p.id = auth.uid() and lower(p.username) = 'ricksleaf');
$$;
grant execute on function public.gg_is_dev() to anon, authenticated;

-- decisions on questions written into the site's code
create table if not exists public.qreview (
  qid text primary key check (char_length(qid) between 2 and 16),
  status text not null check (status in ('approved', 'declined')),
  note text check (note is null or char_length(note) <= 500),
  updated_at timestamptz not null default now()
);
alter table public.qreview enable row level security;

drop policy if exists "qreview: anyone reads accepted" on public.qreview;
drop policy if exists "qreview: dev reads all" on public.qreview;
drop policy if exists "qreview: dev inserts" on public.qreview;
drop policy if exists "qreview: dev updates" on public.qreview;
drop policy if exists "qreview: dev deletes" on public.qreview;

create policy "qreview: anyone reads accepted" on public.qreview
  for select to anon, authenticated using (status = 'approved');
create policy "qreview: dev reads all" on public.qreview
  for select to authenticated using (public.gg_is_dev());
create policy "qreview: dev inserts" on public.qreview
  for insert to authenticated with check (public.gg_is_dev());
create policy "qreview: dev updates" on public.qreview
  for update to authenticated using (public.gg_is_dev()) with check (public.gg_is_dev());
create policy "qreview: dev deletes" on public.qreview
  for delete to authenticated using (public.gg_is_dev());

grant select on public.qreview to anon, authenticated;
grant insert, update, delete on public.qreview to authenticated;

-- questions players send in
create table if not exists public.qsubmit (
  id bigint generated always as identity primary key,
  created_at timestamptz not null default now(),
  user_id uuid default auth.uid() references auth.users (id) on delete set null,
  name text check (name is null or char_length(name) <= 40),
  topic text not null check (char_length(topic) <= 40),
  diff text not null check (diff in ('e', 'n', 'h')),
  prompt text not null check (char_length(prompt) between 10 and 500),
  answer text not null check (char_length(answer) between 1 and 160),
  wrong jsonb not null check (jsonb_typeof(wrong) = 'array' and jsonb_array_length(wrong) = 3 and char_length(wrong::text) <= 600),
  expl text check (expl is null or char_length(expl) <= 800),
  status text not null default 'pending' check (status in ('pending', 'approved', 'declined'))
);
alter table public.qsubmit enable row level security;

drop policy if exists "qsubmit: anyone sends one in" on public.qsubmit;
drop policy if exists "qsubmit: anyone reads accepted" on public.qsubmit;
drop policy if exists "qsubmit: dev reads all" on public.qsubmit;
drop policy if exists "qsubmit: dev updates" on public.qsubmit;
drop policy if exists "qsubmit: dev deletes" on public.qsubmit;

create policy "qsubmit: anyone sends one in" on public.qsubmit
  for insert to anon, authenticated with check (status = 'pending' and (user_id is null or user_id = auth.uid()));
create policy "qsubmit: anyone reads accepted" on public.qsubmit
  for select to anon, authenticated using (status = 'approved');
create policy "qsubmit: dev reads all" on public.qsubmit
  for select to authenticated using (public.gg_is_dev());
create policy "qsubmit: dev updates" on public.qsubmit
  for update to authenticated using (public.gg_is_dev()) with check (public.gg_is_dev());
create policy "qsubmit: dev deletes" on public.qsubmit
  for delete to authenticated using (public.gg_is_dev());

grant select, insert on public.qsubmit to anon, authenticated;
grant update, delete on public.qsubmit to authenticated;
