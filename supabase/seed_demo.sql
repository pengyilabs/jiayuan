-- Property B — demo seed data
-- Run this in the Supabase SQL editor AFTER the three migration files
-- (0001_init.sql, 0002_rls.sql, 0003_storage.sql) have been applied.
--
-- Prerequisites: two auth users must already exist (create them in the
-- Dashboard > Authentication > Users panel):
--   owner@propertybee.com  — company owner
--   agent@propertybee.com  — an agent (linked to legacy agent a-1)
--
-- The script is idempotent: every insert uses ON CONFLICT DO NOTHING, so it can
-- be re-run safely. Each row keeps the full original app object in "payload".

-- 0. Preflight: both auth users must exist -------------------------------
do $$
declare
  v_owner uuid;
  v_agent uuid;
begin
  select id into v_owner from auth.users where lower(email) = 'owner@propertybee.com' limit 1;
  select id into v_agent from auth.users where lower(email) = 'agent@propertybee.com' limit 1;

  if v_owner is null then
    raise exception 'Seed aborted: auth user owner@propertybee.com not found. Create it in Dashboard > Authentication > Users first.';
  end if;
  if v_agent is null then
    raise exception 'Seed aborted: auth user agent@propertybee.com not found. Create it in Dashboard > Authentication > Users first.';
  end if;

  raise notice 'Seed preflight OK. owner=%, agent=%', v_owner, v_agent;
end $$;

-- 1. Company -------------------------------------------------------------
insert into public.companies (id, name, owner_user_id, agent_can_view_team_posts, payload)
values (
  '00000000-0000-4000-8000-000000000001',
  'Property B Demo',
  (select id from auth.users where lower(email) = 'owner@propertybee.com' limit 1),
  false,
  '{}'::jsonb
)
on conflict (id) do nothing;

-- 2. Team roster (owner + legacy agent seeds) ----------------------------
-- 'a-1' is linked to agent@propertybee.com; the other agents stay as
-- unclaimed roster placeholders (user_id null) and are claimed on sign-up.
insert into public.team_members (id, company_id, user_id, role, name, email, phone, avatar_url, payload)
values
(
  'm-owner',
  '00000000-0000-4000-8000-000000000001',
  (select id from auth.users where lower(email) = 'owner@propertybee.com' limit 1),
  'owner',
  'Property B Owner',
  'owner@propertybee.com',
  null,
  null,
  '{}'::jsonb
),
(
  'a-1',
  '00000000-0000-4000-8000-000000000001',
  (select id from auth.users where lower(email) = 'agent@propertybee.com' limit 1),
  'agent',
  'Chen Wei',
  'chen.wei@homedirect.cn',
  '+86 138 0000 1111',
  null,
  $j${
    "id": "a-1",
    "name": "Chen Wei",
    "phone": "+86 138 0000 1111",
    "email": "chen.wei@homedirect.cn",
    "role": "agent"
  }$j$::jsonb
),
(
  'a-2',
  '00000000-0000-4000-8000-000000000001',
  null,
  'agent',
  'Lin Yue',
  'lin.yue@homedirect.cn',
  '+86 138 0000 2222',
  null,
  $j${
    "id": "a-2",
    "name": "Lin Yue",
    "phone": "+86 138 0000 2222",
    "email": "lin.yue@homedirect.cn",
    "role": "agent"
  }$j$::jsonb
),
(
  'a-3',
  '00000000-0000-4000-8000-000000000001',
  null,
  'agent',
  'Zhao Min',
  'zhao.min@homedirect.cn',
  '+86 138 0000 3333',
  null,
  $j${
    "id": "a-3",
    "name": "Zhao Min",
    "phone": "+86 138 0000 3333",
    "email": "zhao.min@homedirect.cn",
    "role": "agent"
  }$j$::jsonb
)
on conflict (id) do nothing;

-- 3. Buildings -----------------------------------------------------------
insert into public.buildings (id, company_id, name, payload)
values
(
  'b-001',
  '00000000-0000-4000-8000-000000000001',
  'Skygarden',
  $j${
    "id": "b-001",
    "companyId": "c-home-direct",
    "name": "Skygarden",
    "city": "Curridabat",
    "country": "CR",
    "address": "Curridabat, San José, Costa Rica",
    "amenities": [
      "pool",
      "gym",
      "guest_parking",
      "lobby",
      "football",
      "tennis",
      "event_room",
      "bbq"
    ],
    "photos": [
      {
        "src": "/images/listings/garden1.jpg",
        "label": "Pool"
      },
      {
        "src": "/images/listings/garden2.jpg",
        "label": "Gardens & BBQ area"
      },
      {
        "src": "/images/listings/condo2.jpg",
        "label": "Lobby"
      },
      {
        "src": "/images/listings/condo4.jpg",
        "label": "Gym"
      },
      {
        "src": "/images/listings/garden3.jpg",
        "label": "Football court"
      },
      {
        "src": "/images/listings/garden4.jpg",
        "label": "Tennis court"
      },
      {
        "src": "/images/listings/villa1.jpg",
        "label": "Event room"
      },
      {
        "src": "/images/listings/view1.jpg",
        "label": "Guest parking & views"
      }
    ],
    "notes": "Family-oriented towers with full amenities.",
    "updatedAt": "2026-11-01"
  }$j$::jsonb
),
(
  'b-002',
  '00000000-0000-4000-8000-000000000001',
  'Harbour Residences',
  $j${
    "id": "b-002",
    "companyId": "c-home-direct",
    "name": "Harbour Residences",
    "city": "Toronto",
    "country": "CA",
    "address": "Harbourfront, Toronto, ON, Canada",
    "amenities": [
      "gym",
      "guest_parking",
      "lobby"
    ],
    "photos": [
      {
        "src": "/images/listings/view2.jpg",
        "label": "Harbour view"
      },
      {
        "src": "/images/listings/loft1.jpg",
        "label": "Residence interior"
      }
    ],
    "notes": "Downtown tower managed for Chinese partners.",
    "updatedAt": "2026-11-03"
  }$j$::jsonb
)
on conflict (id) do nothing;

-- 4. Listings (payload keeps every original field except id) ------------
insert into public.listings (id, company_id, building_id, status, payload, created_by)
values
(
  'l-2001',
  '00000000-0000-4000-8000-000000000001',
  'b-001',
  'active',
  $j${
    "title": "Skygarden 2-Bed Condo",
    "type": "rent",
    "status": "active",
    "price": 1000,
    "currency": "USD",
    "country": "CR",
    "location": "Curridabat · Skygarden",
    "unitNumber": "Tower A · 704",
    "propertyType": "apartment",
    "buildingId": "b-001",
    "beds": 2,
    "baths": 2,
    "area": 85,
    "parking": {
      "count": 1,
      "type": "covered"
    },
    "furnishedLevel": "full",
    "petsAllowed": true,
    "petPolicy": "restricted",
    "dealTerms": {
      "mode": "split_50",
      "amount": 0,
      "currency": "USD"
    },
    "isOwnerProperty": true,
    "photos": [
      "/images/listings/condo1.jpg",
      "/images/listings/condo2.jpg",
      "/images/listings/view1.jpg"
    ],
    "cover": "/images/listings/condo1.jpg",
    "agent": "Chen Wei, Lin Yue",
    "agentIds": [
      "a-1",
      "a-2"
    ],
    "ownerName": "Carlos Jiménez",
    "ownerPhone": "+506 8888-1234",
    "notes": "Unit faces the garden. Owner accepts 50% split.",
    "updatedAt": "2026-11-01"
  }$j$::jsonb,
  (select id from auth.users where lower(email) = 'owner@propertybee.com' limit 1)
),
(
  'l-2002',
  '00000000-0000-4000-8000-000000000001',
  'b-001',
  'active',
  $j${
    "title": "Skygarden Studio",
    "type": "rent",
    "status": "active",
    "price": 650,
    "currency": "USD",
    "country": "CR",
    "location": "Curridabat · Skygarden",
    "unitNumber": "Tower B · 210",
    "propertyType": "apartment",
    "buildingId": "b-001",
    "beds": 1,
    "baths": 1,
    "area": 45,
    "parking": {
      "count": 1,
      "type": "covered"
    },
    "furnishedLevel": "none",
    "petsAllowed": false,
    "petPolicy": "no",
    "dealTerms": {
      "mode": "fixed",
      "amount": 150,
      "currency": "USD"
    },
    "isOwnerProperty": false,
    "photos": [
      "/images/listings/condo3.jpg",
      "/images/listings/condo4.jpg"
    ],
    "cover": "/images/listings/condo3.jpg",
    "agent": "Zhao Min",
    "agentIds": [
      "a-3"
    ],
    "ownerName": "María Rojas",
    "ownerPhone": "+506 8777-5678",
    "notes": "Managed for third-party owner. Fixed $150 per rental.",
    "updatedAt": "2026-11-02"
  }$j$::jsonb,
  (select id from auth.users where lower(email) = 'owner@propertybee.com' limit 1)
),
(
  'l-2003',
  '00000000-0000-4000-8000-000000000001',
  null,
  'active',
  $j${
    "title": "Curridabat Family House",
    "type": "sale",
    "status": "active",
    "price": 185000,
    "currency": "USD",
    "country": "CR",
    "location": "Curridabat · 800m east of Plaza del Sol",
    "unitNumber": "",
    "propertyType": "house",
    "buildingId": "",
    "beds": 3,
    "baths": 2,
    "area": 220,
    "parking": {
      "count": 2,
      "type": "private"
    },
    "furnishedLevel": "none",
    "petsAllowed": true,
    "petPolicy": "yes",
    "dealTerms": {
      "mode": "owner_100",
      "amount": 0,
      "currency": "USD"
    },
    "isOwnerProperty": true,
    "photos": [
      "/images/listings/villa1.jpg",
      "/images/listings/villa2.jpg",
      "/images/listings/garden1.jpg"
    ],
    "cover": "/images/listings/villa1.jpg",
    "agent": "Chen Wei",
    "agentIds": [
      "a-1"
    ],
    "ownerName": "Carlos Jiménez",
    "ownerPhone": "+506 8888-1234",
    "notes": "Pet-friendly garden. Owner pays 100% of commission.",
    "updatedAt": "2026-11-03"
  }$j$::jsonb,
  (select id from auth.users where lower(email) = 'owner@propertybee.com' limit 1)
),
(
  'l-2004',
  '00000000-0000-4000-8000-000000000001',
  'b-002',
  'active',
  $j${
    "title": "Toronto Downtown Condo",
    "type": "rent",
    "status": "active",
    "price": 2600,
    "currency": "CAD",
    "country": "CA",
    "location": "Toronto · Harbourfront",
    "unitNumber": "3205",
    "propertyType": "apartment",
    "buildingId": "b-002",
    "beds": 2,
    "baths": 1,
    "area": 70,
    "parking": {
      "count": 1,
      "type": "covered"
    },
    "furnishedLevel": "full",
    "petsAllowed": true,
    "petPolicy": "restricted",
    "dealTerms": {
      "mode": "split_50",
      "amount": 0,
      "currency": "CAD"
    },
    "isOwnerProperty": true,
    "photos": [
      "/images/listings/view2.jpg",
      "/images/listings/view3.jpg"
    ],
    "cover": "/images/listings/view2.jpg",
    "agent": "Lin Yue, Zhao Min",
    "agentIds": [
      "a-2",
      "a-3"
    ],
    "ownerName": "Wei Zhang",
    "ownerPhone": "+1 416-555-0198",
    "notes": "Owned by Chinese partner, managed by HOME DIRECT.",
    "updatedAt": "2026-11-03"
  }$j$::jsonb,
  (select id from auth.users where lower(email) = 'owner@propertybee.com' limit 1)
),
(
  'l-2005',
  '00000000-0000-4000-8000-000000000001',
  null,
  'pending',
  $j${
    "title": "Vancouver Townhouse",
    "type": "rent",
    "status": "pending",
    "price": 3200,
    "currency": "CAD",
    "country": "CA",
    "location": "Vancouver · Oak Street",
    "unitNumber": "",
    "propertyType": "townhouse",
    "buildingId": "",
    "beds": 3,
    "baths": 2,
    "area": 140,
    "parking": {
      "count": 2,
      "type": "private"
    },
    "furnishedLevel": "none",
    "petsAllowed": true,
    "petPolicy": "yes",
    "dealTerms": {
      "mode": "fixed",
      "amount": 300,
      "currency": "CAD"
    },
    "isOwnerProperty": false,
    "photos": [
      "/images/listings/town1.jpg",
      "/images/listings/town2.jpg",
      "/images/listings/town3.jpg"
    ],
    "cover": "/images/listings/town1.jpg",
    "agent": "Chen Wei",
    "agentIds": [
      "a-1"
    ],
    "ownerName": "Li Hua",
    "ownerPhone": "+1 604-555-0142",
    "notes": "",
    "updatedAt": "2026-11-04"
  }$j$::jsonb,
  (select id from auth.users where lower(email) = 'owner@propertybee.com' limit 1)
),
(
  'l-2006',
  '00000000-0000-4000-8000-000000000001',
  'b-001',
  'other_agent',
  $j${
    "title": "Skygarden 3-Bed Corner",
    "type": "sale",
    "status": "other_agent",
    "price": 210000,
    "currency": "USD",
    "country": "CR",
    "location": "Curridabat · Skygarden",
    "unitNumber": "Tower A · 1102",
    "propertyType": "apartment",
    "buildingId": "b-001",
    "beds": 3,
    "baths": 2,
    "area": 120,
    "parking": {
      "count": 2,
      "type": "covered"
    },
    "furnishedLevel": "semi",
    "petsAllowed": true,
    "petPolicy": "restricted",
    "dealTerms": {
      "mode": "split_50",
      "amount": 0,
      "currency": "USD"
    },
    "isOwnerProperty": true,
    "photos": [
      "/images/listings/villa3.jpg",
      "/images/listings/villa4.jpg"
    ],
    "cover": "/images/listings/villa3.jpg",
    "agent": "Lin Yue",
    "agentIds": [
      "a-2"
    ],
    "ownerName": "Carlos Jiménez",
    "ownerPhone": "+506 8888-1234",
    "notes": "Sold by another agency; kept for market tracking.",
    "updatedAt": "2026-11-05"
  }$j$::jsonb,
  (select id from auth.users where lower(email) = 'owner@propertybee.com' limit 1)
)
on conflict (id) do nothing;

-- 5. Listing assignments (legacy agentIds -> listing_agents) -------------
insert into public.listing_agents (listing_id, member_id)
values
  ('l-2001', 'a-1'),
  ('l-2001', 'a-2'),
  ('l-2002', 'a-3'),
  ('l-2003', 'a-1'),
  ('l-2004', 'a-2'),
  ('l-2004', 'a-3'),
  ('l-2005', 'a-1'),
  ('l-2006', 'a-2')
on conflict do nothing;

-- 6. Posts (author_member_id mapped from createdByAgentId) ---------------
insert into public.posts (id, company_id, listing_id, author_member_id, status, payload, scheduled_at, published_at)
values
(
  'p-2001',
  '00000000-0000-4000-8000-000000000001',
  'l-2001',
  'a-1',
  'planned',
  $j${
    "listingId": "l-2001",
    "listingTitle": "Skygarden 2-Bed Condo",
    "title": "Skygarden 2-Bed Condo · Featured home",
    "text": "Wake up to garden views in Curridabat. 2 bedrooms, 2 baths and full amenities at Skygarden — book a private viewing this week.",
    "images": [
      "/images/listings/condo1.jpg",
      "/images/listings/condo2.jpg",
      "/images/listings/view1.jpg"
    ],
    "media": "carousel",
    "platforms": [
      "Facebook",
      "Instagram"
    ],
    "templateId": 2,
    "hashtags": "#Curridabat #Skygarden #DreamHome #CostaRica",
    "createdByAgentId": "a-1",
    "date": "2026-11-29",
    "createdAt": "2026-11-29T09:20:00.000Z"
  }$j$::jsonb,
  null,
  null
),
(
  'p-2002',
  '00000000-0000-4000-8000-000000000001',
  'l-2002',
  'a-3',
  'draft',
  $j${
    "listingId": "l-2002",
    "listingTitle": "Skygarden Studio",
    "title": "Skygarden Studio · Rent spotlight",
    "text": "Compact, stylish and ready to move in. 45 m² studio in Skygarden from $650/month — ideal for young professionals.",
    "images": [
      "/images/listings/condo3.jpg"
    ],
    "media": "single",
    "platforms": [
      "Facebook"
    ],
    "templateId": null,
    "hashtags": "#Curridabat #Renta #StudioGoals",
    "createdByAgentId": "a-3",
    "date": "2026-12-01",
    "createdAt": "2026-11-29T06:05:00.000Z"
  }$j$::jsonb,
  null,
  null
),
(
  'p-2003',
  '00000000-0000-4000-8000-000000000001',
  'l-2004',
  'a-2',
  'planned',
  $j${
    "listingId": "l-2004",
    "listingTitle": "Toronto Downtown Condo",
    "title": "Toronto Downtown Condo · Just listed",
    "text": "A light-filled 2-bedroom condo on Harbourfront with skyline views. Swipe for the living room and terrace.",
    "images": [
      "/images/listings/view2.jpg",
      "/images/listings/view3.jpg"
    ],
    "media": "carousel",
    "platforms": [
      "wxch",
      "wx"
    ],
    "templateId": 1,
    "hashtags": "#Toronto #Harbourfront #JustListed #加拿大房产",
    "createdByAgentId": "a-2",
    "date": "2026-11-27",
    "createdAt": "2026-11-28T10:40:00.000Z"
  }$j$::jsonb,
  null,
  null
),
(
  'p-2004',
  '00000000-0000-4000-8000-000000000001',
  'l-2003',
  'a-1',
  'planned',
  $j${
    "listingId": "l-2003",
    "listingTitle": "Curridabat Family House",
    "title": "Curridabat Family House · Open house",
    "text": "Join our open house this weekend in Curridabat. 3 bedrooms, pet-friendly garden and a quiet street near Plaza del Sol.",
    "images": [
      "/images/listings/villa1.jpg",
      "/images/listings/garden1.jpg"
    ],
    "media": "carousel",
    "platforms": [
      "Facebook",
      "Instagram",
      "wx"
    ],
    "templateId": 5,
    "hashtags": "#Curridabat #OpenHouse #FamilyHome #PetFriendly",
    "createdByAgentId": "a-1",
    "date": "2026-12-04",
    "createdAt": "2026-11-27T11:00:00.000Z"
  }$j$::jsonb,
  null,
  null
),
(
  'p-2005',
  '00000000-0000-4000-8000-000000000001',
  'l-2005',
  'a-1',
  'draft',
  $j${
    "listingId": "l-2005",
    "listingTitle": "Vancouver Townhouse",
    "title": "Vancouver Townhouse · Market insight",
    "text": "Why Oak Street townhomes keep climbing — a short walkthrough of our newest Vancouver rental.",
    "images": [
      "/images/listings/town1.jpg"
    ],
    "media": "single",
    "platforms": [
      "Facebook"
    ],
    "templateId": null,
    "hashtags": "#Vancouver #Townhouse #MarketUpdate",
    "createdByAgentId": "a-1",
    "date": "2026-11-25",
    "createdAt": "2026-11-26T07:30:00.000Z"
  }$j$::jsonb,
  null,
  null
),
(
  'p-2006',
  '00000000-0000-4000-8000-000000000001',
  'l-2001',
  'a-2',
  'planned',
  $j${
    "listingId": "l-2001",
    "listingTitle": "Skygarden 2-Bed Condo",
    "title": "Skygarden 2-Bed Condo · Amenities tour",
    "text": "Pool, gym, tennis and an event room — the Skygarden amenities your next home comes with.",
    "images": [
      "/images/listings/garden1.jpg",
      "/images/listings/garden2.jpg",
      "/images/listings/garden3.jpg"
    ],
    "media": "carousel",
    "platforms": [
      "Instagram"
    ],
    "templateId": 3,
    "hashtags": "#Skygarden #Amenities #Lifestyle",
    "createdByAgentId": "a-2",
    "date": "2026-12-07",
    "createdAt": "2026-11-25T08:00:00.000Z"
  }$j$::jsonb,
  null,
  null
)
on conflict (id) do nothing;

-- 7. Verification --------------------------------------------------------
do $$
declare
  v_companies int;
  v_members int;
  v_buildings int;
  v_listings int;
  v_listing_agents int;
  v_posts int;
begin
  select count(*) into v_companies from public.companies where id = '00000000-0000-4000-8000-000000000001';
  select count(*) into v_members from public.team_members where company_id = '00000000-0000-4000-8000-000000000001';
  select count(*) into v_buildings from public.buildings where company_id = '00000000-0000-4000-8000-000000000001';
  select count(*) into v_listings from public.listings where company_id = '00000000-0000-4000-8000-000000000001';
  select count(*) into v_listing_agents from public.listing_agents;
  select count(*) into v_posts from public.posts where company_id = '00000000-0000-4000-8000-000000000001';

  if v_companies = 0 then raise exception 'Seed check failed: company row missing'; end if;
  if v_members = 0 then raise exception 'Seed check failed: no team_members rows'; end if;
  if v_buildings = 0 then raise exception 'Seed check failed: no buildings rows'; end if;
  if v_listings = 0 then raise exception 'Seed check failed: no listings rows'; end if;
  if v_listing_agents = 0 then raise exception 'Seed check failed: no listing_agents rows'; end if;
  if v_posts = 0 then raise exception 'Seed check failed: no posts rows'; end if;

  raise notice 'Seed complete: companies=%, team_members=%, buildings=%, listings=%, listing_agents=%, posts=%',
    v_companies, v_members, v_buildings, v_listings, v_listing_agents, v_posts;
end $$;

-- Snapshot of seeded rows
select 'companies' as table_name, count(*) as rows from public.companies where id = '00000000-0000-4000-8000-000000000001'
union all
select 'team_members', count(*) from public.team_members where company_id = '00000000-0000-4000-8000-000000000001'
union all
select 'buildings', count(*) from public.buildings where company_id = '00000000-0000-4000-8000-000000000001'
union all
select 'listings', count(*) from public.listings where company_id = '00000000-0000-4000-8000-000000000001'
union all
select 'listing_agents', count(*) from public.listing_agents
union all
select 'posts', count(*) from public.posts where company_id = '00000000-0000-4000-8000-000000000001';
