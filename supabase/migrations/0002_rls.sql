-- Property B — Row Level Security + API grants
-- Run after 0001_init.sql.

alter table public.companies      enable row level security;
alter table public.team_members   enable row level security;
alter table public.buildings      enable row level security;
alter table public.listings       enable row level security;
alter table public.listing_agents enable row level security;
alter table public.posts          enable row level security;
alter table public.agent_invites  enable row level security;

-- Companies ---------------------------------------------------------------
drop policy if exists companies_select on public.companies;
create policy companies_select on public.companies for select to authenticated
  using (id = public.current_company_id());

drop policy if exists companies_update on public.companies;
create policy companies_update on public.companies for update to authenticated
  using (id = public.current_company_id() and public.is_company_owner())
  with check (id = public.current_company_id() and public.is_company_owner());

-- Team roster -------------------------------------------------------------
drop policy if exists team_members_select on public.team_members;
create policy team_members_select on public.team_members for select to authenticated
  using (company_id = public.current_company_id());

drop policy if exists team_members_insert on public.team_members;
create policy team_members_insert on public.team_members for insert to authenticated
  with check (company_id = public.current_company_id() and public.is_company_owner());

drop policy if exists team_members_update on public.team_members;
create policy team_members_update on public.team_members for update to authenticated
  using (company_id = public.current_company_id()
         and (user_id = auth.uid() or public.is_company_owner()))
  with check (company_id = public.current_company_id());

drop policy if exists team_members_delete on public.team_members;
create policy team_members_delete on public.team_members for delete to authenticated
  using (company_id = public.current_company_id()
         and public.is_company_owner()
         and user_id is distinct from auth.uid());

-- Buildings (owner writes, everyone in the company reads) ------------------
drop policy if exists buildings_select on public.buildings;
create policy buildings_select on public.buildings for select to authenticated
  using (company_id = public.current_company_id());

drop policy if exists buildings_write on public.buildings;
create policy buildings_write on public.buildings for all to authenticated
  using (company_id = public.current_company_id() and public.is_company_owner())
  with check (company_id = public.current_company_id() and public.is_company_owner());

-- Listings: owner manages; agents only see assigned listings ---------------
drop policy if exists listings_select on public.listings;
create policy listings_select on public.listings for select to authenticated
  using (
    company_id = public.current_company_id()
    and (
      public.is_company_owner()
      or exists (
        select 1 from public.listing_agents la
        where la.listing_id = listings.id
          and la.member_id = public.current_member_id()
      )
    )
  );

drop policy if exists listings_write on public.listings;
create policy listings_write on public.listings for all to authenticated
  using (company_id = public.current_company_id() and public.is_company_owner())
  with check (company_id = public.current_company_id() and public.is_company_owner());

-- Assignments: owner writes, agents read their own -------------------------
drop policy if exists listing_agents_select on public.listing_agents;
create policy listing_agents_select on public.listing_agents for select to authenticated
  using (
    exists (select 1 from public.listings l
            where l.id = listing_agents.listing_id
              and l.company_id = public.current_company_id())
    and (public.is_company_owner() or member_id = public.current_member_id())
  );

drop policy if exists listing_agents_write on public.listing_agents;
create policy listing_agents_write on public.listing_agents for all to authenticated
  using (
    exists (select 1 from public.listings l
            where l.id = listing_agents.listing_id
              and l.company_id = public.current_company_id())
    and public.is_company_owner()
  )
  with check (
    exists (select 1 from public.listings l
            where l.id = listing_agents.listing_id
              and l.company_id = public.current_company_id())
    and public.is_company_owner()
  );

-- Posts: agents post only for assigned listings; visibility is per company --
drop policy if exists posts_select on public.posts;
create policy posts_select on public.posts for select to authenticated
  using (
    company_id = public.current_company_id()
    and (
      author_member_id = public.current_member_id()
      or public.is_company_owner()
      or public.team_posts_visible()
    )
  );

drop policy if exists posts_insert on public.posts;
create policy posts_insert on public.posts for insert to authenticated
  with check (
    company_id = public.current_company_id()
    and author_member_id = public.current_member_id()
    and (
      public.is_company_owner()
      or (listing_id is not null and exists (
        select 1 from public.listing_agents la
        where la.listing_id = posts.listing_id
          and la.member_id = public.current_member_id()
      ))
    )
  );

drop policy if exists posts_update on public.posts;
create policy posts_update on public.posts for update to authenticated
  using (company_id = public.current_company_id()
         and (author_member_id = public.current_member_id() or public.is_company_owner()))
  with check (company_id = public.current_company_id()
              and (author_member_id = public.current_member_id() or public.is_company_owner()));

drop policy if exists posts_delete on public.posts;
create policy posts_delete on public.posts for delete to authenticated
  using (company_id = public.current_company_id()
         and (author_member_id = public.current_member_id() or public.is_company_owner()));

-- Invites: owner only -----------------------------------------------------
drop policy if exists agent_invites_owner on public.agent_invites;
create policy agent_invites_owner on public.agent_invites for all to authenticated
  using (company_id = public.current_company_id() and public.is_company_owner())
  with check (company_id = public.current_company_id() and public.is_company_owner());

-- API privileges: PostgREST needs explicit grants when auto-expose is off --
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on
  public.companies, public.team_members, public.buildings,
  public.listings, public.listing_agents, public.posts, public.agent_invites
  to authenticated;

revoke all on function public.current_company_id() from public;
revoke all on function public.current_member_id() from public;
revoke all on function public.is_company_owner() from public;
revoke all on function public.team_posts_visible() from public;
revoke all on function public.create_company(text, text) from public;
revoke all on function public.invite_agent(text, text) from public;

grant execute on function public.current_company_id() to authenticated;
grant execute on function public.current_member_id() to authenticated;
grant execute on function public.is_company_owner() to authenticated;
grant execute on function public.team_posts_visible() to authenticated;
grant execute on function public.create_company(text, text) to authenticated;
grant execute on function public.invite_agent(text, text) to authenticated;
