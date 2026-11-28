-- Property B — core schema
-- Run this first in the Supabase SQL editor.

create extension if not exists pgcrypto;

do $$ begin
  create type public.member_role as enum ('owner', 'agent');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.listing_status as enum ('active', 'pending', 'sold', 'rented', 'other_agent');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.post_status as enum ('draft', 'planned', 'published');
exception when duplicate_object then null; end $$;

-- Tenant root ---------------------------------------------------------------
create table if not exists public.companies (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  owner_user_id uuid not null references auth.users(id) on delete restrict,
  agent_can_view_team_posts boolean not null default false,
  payload jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

-- Company roster: one row per team member; user_id is null until they sign in.
create table if not exists public.team_members (
  id text primary key,
  company_id uuid not null references public.companies(id) on delete cascade,
  user_id uuid unique references auth.users(id) on delete set null,
  role public.member_role not null default 'agent',
  name text not null,
  email text,
  phone text,
  avatar_url text,
  payload jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index if not exists team_members_company_idx on public.team_members(company_id);
create index if not exists team_members_email_idx on public.team_members(lower(email));

create table if not exists public.buildings (
  id text primary key,
  company_id uuid not null references public.companies(id) on delete cascade,
  name text not null,
  payload jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index if not exists buildings_company_idx on public.buildings(company_id);

create table if not exists public.listings (
  id text primary key,
  company_id uuid not null references public.companies(id) on delete cascade,
  building_id text references public.buildings(id) on delete set null,
  status public.listing_status not null default 'active',
  payload jsonb not null default '{}'::jsonb,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists listings_company_idx on public.listings(company_id);
create index if not exists listings_building_idx on public.listings(building_id);

-- Assignments: which listings an agent may work with.
create table if not exists public.listing_agents (
  listing_id text not null references public.listings(id) on delete cascade,
  member_id text not null references public.team_members(id) on delete cascade,
  assigned_by uuid references auth.users(id) on delete set null,
  assigned_at timestamptz not null default now(),
  primary key (listing_id, member_id)
);
create index if not exists listing_agents_member_idx on public.listing_agents(member_id);

create table if not exists public.posts (
  id text primary key,
  company_id uuid not null references public.companies(id) on delete cascade,
  listing_id text references public.listings(id) on delete set null,
  author_member_id text not null references public.team_members(id) on delete cascade,
  status public.post_status not null default 'draft',
  payload jsonb not null default '{}'::jsonb,
  scheduled_at timestamptz,
  published_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists posts_company_idx on public.posts(company_id);
create index if not exists posts_author_idx on public.posts(author_member_id);

create table if not exists public.agent_invites (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  email text not null,
  invited_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now()
);
create unique index if not exists agent_invites_company_email_idx
  on public.agent_invites(company_id, lower(email));

-- Helpers (security definer so policies never recurse into RLS) ------------
create or replace function public.current_company_id()
returns uuid language sql stable security definer set search_path = public as $$
  select company_id from public.team_members where user_id = auth.uid() limit 1
$$;

create or replace function public.current_member_id()
returns text language sql stable security definer set search_path = public as $$
  select id from public.team_members where user_id = auth.uid() limit 1
$$;

create or replace function public.is_company_owner()
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce((select role = 'owner' from public.team_members
                   where user_id = auth.uid() limit 1), false)
$$;

create or replace function public.team_posts_visible()
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce((select c.agent_can_view_team_posts
                   from public.companies c
                   join public.team_members m on m.company_id = c.id
                   where m.user_id = auth.uid() limit 1), false)
$$;

-- First sign-in: create the company and its owner roster entry.
create or replace function public.create_company(p_name text, p_full_name text default null)
returns uuid language plpgsql security definer set search_path = public as $$
declare
  v_uid uuid := auth.uid();
  v_company uuid;
  v_member text := 'm-' || replace(gen_random_uuid()::text, '-', '');
begin
  if v_uid is null then raise exception 'not authenticated'; end if;
  if exists (select 1 from public.team_members where user_id = v_uid) then
    raise exception 'user already belongs to a company';
  end if;
  insert into public.companies (name, owner_user_id)
    values (p_name, v_uid) returning id into v_company;
  insert into public.team_members (id, company_id, user_id, role, name, email)
    values (v_member, v_company, v_uid, 'owner',
            coalesce(p_full_name, p_name),
            (select email from auth.users where id = v_uid));
  return v_company;
end $$;

-- Owner adds an agent to the roster and records an invite by email.
create or replace function public.invite_agent(p_email text, p_name text default null)
returns text language plpgsql security definer set search_path = public as $$
declare
  v_company uuid := public.current_company_id();
  v_member text := 'm-' || replace(gen_random_uuid()::text, '-', '');
begin
  if v_company is null or not public.is_company_owner() then
    raise exception 'only the owner can invite agents';
  end if;
  if exists (select 1 from public.team_members
             where company_id = v_company and lower(email) = lower(p_email)) then
    raise exception 'member already exists';
  end if;
  insert into public.team_members (id, company_id, role, name, email)
    values (v_member, v_company, 'agent', coalesce(p_name, p_email), lower(p_email));
  insert into public.agent_invites (company_id, email, invited_by)
    values (v_company, lower(p_email), auth.uid())
    on conflict do nothing;
  return v_member;
end $$;

-- Claim an invited roster row when that person signs up.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_member text;
begin
  select id into v_member
    from public.team_members
   where user_id is null and lower(coalesce(email, '')) = lower(new.email)
   order by created_at
   limit 1;
  if v_member is not null then
    update public.team_members set user_id = new.id where id = v_member;
  end if;
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Keep updated_at honest.
create or replace function public.touch_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end $$;

drop trigger if exists listings_touch on public.listings;
create trigger listings_touch before update on public.listings
  for each row execute function public.touch_updated_at();

drop trigger if exists posts_touch on public.posts;
create trigger posts_touch before update on public.posts
  for each row execute function public.touch_updated_at();

-- Roster guard: members cannot change their own role or company.
create or replace function public.guard_member_update()
returns trigger language plpgsql as $$
begin
  if not public.is_company_owner() then
    if new.role <> old.role
       or new.company_id <> old.company_id
       or new.user_id is distinct from old.user_id
       or new.id <> old.id then
      raise exception 'only the owner can change role, company or identity';
    end if;
  end if;
  return new;
end $$;

drop trigger if exists team_members_guard on public.team_members;
create trigger team_members_guard before update on public.team_members
  for each row execute function public.guard_member_update();
