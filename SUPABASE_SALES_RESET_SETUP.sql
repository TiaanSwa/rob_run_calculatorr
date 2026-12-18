-- Rob Run: public reset for the planned sales board
-- Run once in Supabase Dashboard -> SQL Editor -> New query.
-- This function intentionally allows anon visitors to reset the entire sales board,
-- as requested. It affects rob_run_sales only; it does not touch other tables.

create or replace function public.reset_rob_run_sales()
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  delete from public.rob_run_sales where true;
end;
$$;

revoke all on function public.reset_rob_run_sales() from public;
grant execute on function public.reset_rob_run_sales() to anon, authenticated;
