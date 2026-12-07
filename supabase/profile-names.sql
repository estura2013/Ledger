-- Run this once in Supabase SQL Editor for an existing JSM Ledger project.
-- The app already reads profiles for workspace members; this table and trigger
-- make signup names available to the "Recorded by" labels.

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null default '',
  full_name text not null default '',
  updated_at timestamptz not null default now()
);

alter table public.profiles enable row level security;
revoke all on public.profiles from anon, authenticated;
grant select on public.profiles to authenticated;

drop policy if exists "Workspace members can read coworker profiles" on public.profiles;
create policy "Workspace members can read coworker profiles"
  on public.profiles
  for select
  to authenticated
  using (
    exists (
      select 1
      from public.workspace_members as viewer
      join public.workspace_members as coworker
        on coworker.workspace_id = viewer.workspace_id
      where viewer.user_id = auth.uid()
        and coworker.user_id = profiles.id
    )
  );

create or replace function public.sync_profile_from_auth_user()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  profile_name text;
begin
  profile_name := coalesce(
    nullif(trim(new.raw_user_meta_data ->> 'full_name'), ''),
    split_part(coalesce(new.email, ''), '@', 1)
  );

  insert into public.profiles (id, email, full_name, updated_at)
  values (new.id, coalesce(new.email, ''), coalesce(profile_name, ''), now())
  on conflict (id) do update
    set email = excluded.email,
        full_name = case
          when nullif(trim(new.raw_user_meta_data ->> 'full_name'), '') is not null
            then excluded.full_name
          when public.profiles.full_name = ''
            then excluded.full_name
          else public.profiles.full_name
        end,
        updated_at = now();

  return new;
end;
$$;

revoke all on function public.sync_profile_from_auth_user() from public, anon, authenticated;

drop trigger if exists sync_profile_after_auth_user_change on auth.users;
create trigger sync_profile_after_auth_user_change
  after insert or update of email, raw_user_meta_data on auth.users
  for each row execute function public.sync_profile_from_auth_user();

-- Backfill existing accounts so current staff names appear immediately.
insert into public.profiles (id, email, full_name, updated_at)
select
  u.id,
  coalesce(u.email, ''),
  coalesce(
    nullif(trim(u.raw_user_meta_data ->> 'full_name'), ''),
    split_part(coalesce(u.email, ''), '@', 1)
  ),
  now()
from auth.users as u
on conflict (id) do update
  set email = excluded.email,
      full_name = case
        when excluded.full_name <> split_part(excluded.email, '@', 1)
          then excluded.full_name
        when public.profiles.full_name = ''
          then excluded.full_name
        else public.profiles.full_name
      end,
      updated_at = now();
