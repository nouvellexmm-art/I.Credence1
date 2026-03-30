-- Run this in Supabase SQL Editor
-- Shared hub core tables + RLS + join by code RPC

create table if not exists public.hubs (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  owner_id uuid not null references auth.users(id) on delete cascade,
  join_code text not null unique,
  created_at timestamptz not null default now()
);

create table if not exists public.hub_memberships (
  hub_id uuid not null references public.hubs(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null check (role in ('teacher','student')),
  can_suggest_goal boolean not null default false,
  created_at timestamptz not null default now(),
  primary key (hub_id, user_id)
);

alter table public.hubs enable row level security;
alter table public.hub_memberships enable row level security;

-- Hubs are visible only to members
create policy "hubs_select_members" on public.hubs
for select to authenticated
using (exists (
  select 1 from public.hub_memberships m
  where m.hub_id = hubs.id and m.user_id = auth.uid()
));

-- Teachers can insert hubs for themselves
create policy "hubs_insert_owner" on public.hubs
for insert to authenticated
with check (owner_id = auth.uid());

-- Teacher can update their own hubs
create policy "hubs_update_owner" on public.hubs
for update to authenticated
using (owner_id = auth.uid())
with check (owner_id = auth.uid());

-- Memberships
create policy "memberships_select_self" on public.hub_memberships
for select to authenticated
using (user_id = auth.uid());

create policy "memberships_insert_self" on public.hub_memberships
for insert to authenticated
with check (user_id = auth.uid());

create policy "memberships_update_teacher" on public.hub_memberships
for update to authenticated
using (
  exists(
    select 1 from public.hub_memberships t
    where t.hub_id = hub_memberships.hub_id
      and t.user_id = auth.uid()
      and t.role = 'teacher'
  )
);

-- RPC to join by code (security definer)
create or replace function public.join_hub_by_code(p_code text)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_hub public.hubs;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;

  select * into v_hub
  from public.hubs
  where join_code = upper(trim(p_code))
  limit 1;

  if v_hub.id is null then
    raise exception 'Invalid code';
  end if;

  insert into public.hub_memberships(hub_id, user_id, role, can_suggest_goal)
  values (v_hub.id, auth.uid(), 'student', false)
  on conflict do nothing;

  return json_build_object('hub_id', v_hub.id, 'message', 'Joined');
end;
$$;

revoke all on function public.join_hub_by_code(text) from public;
grant execute on function public.join_hub_by_code(text) to authenticated;
