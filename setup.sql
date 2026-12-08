-- Gym leaderboard database setup.
-- Paste all of this into Supabase: SQL Editor > New query > Run.

create table if not exists public.lifters (
  id uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  nickname text not null check (char_length(nickname) between 2 and 20),
  character text not null default 'bear'
    check (character in ('bear','bull','gorilla','wolf','rhino','eagle')),
  photo text check (photo is null or (char_length(photo) < 60000 and photo like 'data:image/jpeg;base64,%')),
  bodyweight numeric check (bodyweight is null or bodyweight between 20 and 400),
  bench numeric check (bench is null or bench between 1 and 600),
  squat numeric check (squat is null or squat between 1 and 600),
  deadlift numeric check (deadlift is null or deadlift between 1 and 600),
  bench_at timestamptz,
  squat_at timestamptz,
  deadlift_at timestamptz,
  created_at timestamptz not null default now()
);

-- No two people can share a nickname (ignoring capitals).
create unique index if not exists lifters_nickname_unique on public.lifters (lower(nickname));

alter table public.lifters enable row level security;

-- Anyone can see the board.
drop policy if exists "board is public" on public.lifters;
create policy "board is public" on public.lifters
  for select to anon, authenticated using (true);

-- Each visitor can only create, change or delete their own entry.
drop policy if exists "add own entry" on public.lifters;
create policy "add own entry" on public.lifters
  for insert to authenticated with check ((select auth.uid()) = id);

drop policy if exists "edit own entry" on public.lifters;
create policy "edit own entry" on public.lifters
  for update to authenticated using ((select auth.uid()) = id) with check ((select auth.uid()) = id);

drop policy if exists "delete own entry" on public.lifters;
create policy "delete own entry" on public.lifters
  for delete to authenticated using ((select auth.uid()) = id);

-- Live updates when someone logs a lift.
do $$ begin
  alter publication supabase_realtime add table public.lifters;
exception when duplicate_object then null; end $$;
