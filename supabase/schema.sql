-- JSM Ledger shared workspace schema for Supabase/PostgreSQL.
-- Run this file once in the Supabase SQL Editor.

create extension if not exists pgcrypto;

create table if not exists public.workspaces (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(trim(name)) between 1 and 120),
  created_by uuid not null references auth.users(id) on delete restrict,
  created_at timestamptz not null default now()
);

create table if not exists public.workspace_members (
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'salesman' check (role in ('admin','salesman')),
  created_at timestamptz not null default now(),
  primary key (workspace_id, user_id)
);

create table if not exists public.workspace_invites (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  email text not null,
  role text not null default 'salesman' check (role in ('admin','salesman')),
  invited_by uuid not null references auth.users(id) on delete restrict,
  created_at timestamptz not null default now(),
  unique (workspace_id, email)
);

create table if not exists public.customers (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  name text not null check (length(trim(name)) > 0),
  phone text not null default '',
  location text not null default '',
  opening_balance numeric(14,2) not null default 0,
  notes text not null default '',
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now()
);

create table if not exists public.ledger_visits (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  customer_id uuid not null references public.customers(id) on delete cascade,
  user_id uuid not null default auth.uid() references auth.users(id),
  occurred_at timestamptz not null default now(),
  description text not null default '',
  sale_amount numeric(14,2) not null default 0 check (sale_amount >= 0),
  paid_amount numeric(14,2) not null default 0 check (paid_amount >= 0),
  payment_mode text not null default 'Cash' check (payment_mode in ('Cash','UPI','Bank Transfer','Cheque','Credit')),
  created_at timestamptz not null default now(),
  constraint visit_has_amount check (sale_amount > 0 or paid_amount > 0)
);

create index if not exists customers_workspace_name_idx on public.customers(workspace_id, name);
create index if not exists visits_workspace_time_idx on public.ledger_visits(workspace_id, occurred_at desc);
create index if not exists visits_customer_time_idx on public.ledger_visits(customer_id, occurred_at desc);
create index if not exists invites_email_idx on public.workspace_invites(lower(email));

create or replace function public.is_workspace_member(wid uuid)
returns boolean language sql stable security definer set search_path = public, pg_temp as $$
  select exists (select 1 from public.workspace_members m where m.workspace_id = wid and m.user_id = auth.uid());
$$;
create or replace function public.is_workspace_admin(wid uuid)
returns boolean language sql stable security definer set search_path = public, pg_temp as $$
  select exists (select 1 from public.workspace_members m where m.workspace_id = wid and m.user_id = auth.uid() and m.role = 'admin');
$$;
revoke all on function public.is_workspace_member(uuid) from public;
revoke all on function public.is_workspace_admin(uuid) from public;
grant execute on function public.is_workspace_member(uuid) to authenticated;
grant execute on function public.is_workspace_admin(uuid) to authenticated;

-- A new user creates a workspace and is made its initial admin atomically.
create or replace function public.create_workspace(workspace_name text)
returns uuid language plpgsql security definer set search_path = public, auth, pg_temp as $$
declare new_id uuid;
begin
  if auth.uid() is null then raise exception 'Sign in required'; end if;
  if length(trim(workspace_name)) not between 1 and 120 then raise exception 'Enter a workspace name'; end if;
  insert into public.workspaces(name, created_by) values (trim(workspace_name), auth.uid()) returning id into new_id;
  insert into public.workspace_members(workspace_id, user_id, role) values (new_id, auth.uid(), 'admin');
  return new_id;
end;
$$;

-- Invited users join only by matching their authenticated email address.
create or replace function public.accept_workspace_invites()
returns integer language plpgsql security definer set search_path = public, auth, pg_temp as $$
declare invite record; accepted integer := 0; account_email text;
begin
  if auth.uid() is null then raise exception 'Sign in required'; end if;
  select lower(email) into account_email from auth.users where id = auth.uid();
  for invite in select * from public.workspace_invites where lower(email) = account_email loop
    insert into public.workspace_members(workspace_id, user_id, role)
    values (invite.workspace_id, auth.uid(), invite.role)
    on conflict (workspace_id, user_id) do nothing;
    delete from public.workspace_invites where id = invite.id;
    accepted := accepted + 1;
  end loop;
  return accepted;
end;
$$;

create or replace function public.invite_workspace_member(wid uuid, member_email text, member_role text default 'salesman')
returns void language plpgsql security definer set search_path = public, auth, pg_temp as $$
declare clean_email text := lower(trim(member_email));
begin
  if auth.uid() is null or not public.is_workspace_admin(wid) then raise exception 'Workspace admin access required'; end if;
  if clean_email !~ '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$' then raise exception 'Enter a valid email address'; end if;
  if member_role not in ('admin','salesman') then raise exception 'Invalid workspace role'; end if;
  insert into public.workspace_invites(workspace_id, email, role, invited_by)
  values (wid, clean_email, member_role, auth.uid())
  on conflict (workspace_id, email) do update set role = excluded.role, invited_by = excluded.invited_by;
end;
$$;

create or replace function public.set_workspace_member_role(wid uuid, member_user_id uuid, new_role text)
returns void language plpgsql security definer set search_path = public, auth, pg_temp as $$
begin
  if auth.uid() is null or not public.is_workspace_admin(wid) then raise exception 'Workspace admin access required'; end if;
  if new_role not in ('admin','salesman') then raise exception 'Invalid role'; end if;
  if member_user_id = auth.uid() and new_role <> 'admin' then raise exception 'You cannot remove your own admin role'; end if;
  update public.workspace_members set role = new_role where workspace_id = wid and user_id = member_user_id;
  if not found then raise exception 'Workspace member not found'; end if;
end;
$$;

grant execute on function public.create_workspace(text) to authenticated;
grant execute on function public.accept_workspace_invites() to authenticated;
grant execute on function public.invite_workspace_member(uuid,text,text) to authenticated;
grant execute on function public.set_workspace_member_role(uuid,uuid,text) to authenticated;

alter table public.workspaces enable row level security;
alter table public.workspace_members enable row level security;
alter table public.workspace_invites enable row level security;
alter table public.customers enable row level security;
alter table public.ledger_visits enable row level security;

create policy "Members can view workspaces" on public.workspaces for select to authenticated using (public.is_workspace_member(id));
create policy "Members can view workspace membership" on public.workspace_members for select to authenticated using (public.is_workspace_member(workspace_id));
create policy "Admins can view invites" on public.workspace_invites for select to authenticated using (public.is_workspace_admin(workspace_id));
create policy "Members can read customers" on public.customers for select to authenticated using (public.is_workspace_member(workspace_id));
create policy "Members can add customers" on public.customers for insert to authenticated with check (public.is_workspace_member(workspace_id) and created_by = auth.uid());
create policy "Admins can update customers" on public.customers for update to authenticated using (public.is_workspace_admin(workspace_id)) with check (public.is_workspace_admin(workspace_id));
create policy "Admins can delete customers" on public.customers for delete to authenticated using (public.is_workspace_admin(workspace_id));
create policy "Members can read ledger visits" on public.ledger_visits for select to authenticated using (public.is_workspace_member(workspace_id));
create policy "Members can add their own visits" on public.ledger_visits for insert to authenticated with check (public.is_workspace_member(workspace_id) and user_id = auth.uid() and exists (select 1 from public.customers c where c.id = customer_id and c.workspace_id = workspace_id));
create policy "Admins can update ledger visits" on public.ledger_visits for update to authenticated using (public.is_workspace_admin(workspace_id)) with check (public.is_workspace_admin(workspace_id));
create policy "Admins can delete ledger visits" on public.ledger_visits for delete to authenticated using (public.is_workspace_admin(workspace_id));

-- No direct membership/invite writes are exposed; membership changes go through the checked RPCs above.
revoke insert, update, delete on public.workspace_members from anon, authenticated;
revoke insert, update, delete on public.workspace_invites from anon, authenticated;
grant select on public.workspaces, public.workspace_members, public.workspace_invites to authenticated;
grant select, insert, update, delete on public.customers, public.ledger_visits to authenticated;
