-- Rob Run player queue setup
-- Run once in Supabase Dashboard -> SQL Editor -> New query.
-- This creates a separate player queue; it does not change rob_run_sales.

create table if not exists public.rob_run_queue (
  id bigint generated always as identity primary key,
  position integer not null unique check (position between 1 and 15),
  player_name text not null check (char_length(btrim(player_name)) between 1 and 32),
  created_at timestamptz not null default now()
);

alter table public.rob_run_queue enable row level security;
grant select on public.rob_run_queue to anon, authenticated;

drop policy if exists "Anyone can view the player queue" on public.rob_run_queue;
create policy "Anyone can view the player queue"
  on public.rob_run_queue for select
  to anon, authenticated
  using (true);

create or replace function public.register_rob_run_player(p_player_name text)
returns table(player_position integer, player_name text)
language plpgsql
security definer
set search_path = public
as $$
declare
  next_position integer;
  clean_name text;
begin
  perform pg_advisory_xact_lock(824721, 15015);
  clean_name := btrim(p_player_name);
  if clean_name is null or char_length(clean_name) < 1 or char_length(clean_name) > 32 then
    raise exception 'Enter a player name between 1 and 32 characters.';
  end if;
  select coalesce(max(q.position), 0) + 1 into next_position from public.rob_run_queue as q;
  if next_position > 15 then
    raise exception 'The player queue is full (15/15).';
  end if;
  insert into public.rob_run_queue(position, player_name) values (next_position, clean_name);
  return query select next_position, clean_name;
end;
$$;

create or replace function public.reset_rob_run_queue()
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  perform pg_advisory_xact_lock(824721, 15015);
  delete from public.rob_run_queue;
end;
$$;

revoke all on function public.register_rob_run_player(text) from public;
revoke all on function public.reset_rob_run_queue() from public;
grant execute on function public.register_rob_run_player(text) to anon, authenticated;
grant execute on function public.reset_rob_run_queue() to anon, authenticated;

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'rob_run_queue'
  ) then
    alter publication supabase_realtime add table public.rob_run_queue;
  end if;
end $$;
