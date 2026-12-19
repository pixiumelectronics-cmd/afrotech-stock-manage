-- AfroTech Stock Manager: single-user cloud storage
-- Run this in Supabase Dashboard > SQL Editor.
-- Row Level Security ensures each signed-in user can only access their own row.

create table if not exists public.stock_manager_data (
  user_id uuid primary key references auth.users(id) on delete cascade,
  data jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

alter table public.stock_manager_data enable row level security;

-- Remove/recreate only this app's policies so the script can be safely rerun.
drop policy if exists "Users can read their own stock data" on public.stock_manager_data;
drop policy if exists "Users can insert their own stock data" on public.stock_manager_data;
drop policy if exists "Users can update their own stock data" on public.stock_manager_data;

create policy "Users can read their own stock data"
  on public.stock_manager_data for select
  to authenticated
  using (auth.uid() = user_id);

create policy "Users can insert their own stock data"
  on public.stock_manager_data for insert
  to authenticated
  with check (auth.uid() = user_id);

create policy "Users can update their own stock data"
  on public.stock_manager_data for update
  to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- Keep updated_at current on every update.
create or replace function public.set_stock_manager_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists stock_manager_updated_at on public.stock_manager_data;
create trigger stock_manager_updated_at
before update on public.stock_manager_data
for each row execute function public.set_stock_manager_updated_at();
