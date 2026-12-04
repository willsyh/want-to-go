-- ============================================================================
-- Want To Go — Supabase schema
-- Run this once in: Supabase Dashboard → SQL Editor → New query → Run
-- ============================================================================

-- ── profiles ────────────────────────────────────────────────────────────────
create table if not exists public.profiles (
  user_id               uuid primary key references auth.users (id) on delete cascade,
  full_name             text        not null,
  gender                text        not null check (gender in ('male', 'female')),
  email                 text        not null,
  username              text        unique,
  username_changed_at   timestamptz,
  username_change_count int         not null default 0,
  created_at            timestamptz not null default now()
);

alter table public.profiles enable row level security;

drop policy if exists "Users manage own profile" on public.profiles;
create policy "Users manage own profile"
  on public.profiles for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- ── destinations ────────────────────────────────────────────────────────────
create table if not exists public.destinations (
  id                  uuid primary key default gen_random_uuid(),
  user_id             uuid        not null references auth.users (id) on delete cascade,
  place_name          text        not null,
  address             text        not null default '',
  place_id            text,
  latitude            double precision,
  longitude           double precision,
  visit_date          date,
  visit_datetime      timestamptz,
  memo                text,
  budget              numeric,
  status              text        not null default 'planned'
                                  check (status in ('planned', 'completed')),
  rating              int         check (rating between 1 and 5),
  completed_at        timestamptz,
  completed_note      text,
  completed_photo_url text,
  created_at          timestamptz not null default now()
);

create index if not exists destinations_user_id_idx on public.destinations (user_id);

alter table public.destinations enable row level security;

drop policy if exists "Users manage own destinations" on public.destinations;
create policy "Users manage own destinations"
  on public.destinations for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- ── activities (Things to do) ───────────────────────────────────────────────
create table if not exists public.activities (
  id             uuid primary key default gen_random_uuid(),
  destination_id uuid not null references public.destinations (id) on delete cascade,
  title          text not null,
  sort_order     int  not null default 0,
  is_completed   boolean not null default false,
  created_at     timestamptz not null default now()
);

create index if not exists activities_destination_id_idx on public.activities (destination_id);

alter table public.activities enable row level security;

drop policy if exists "Users manage activities of own destinations" on public.activities;
create policy "Users manage activities of own destinations"
  on public.activities for all
  using (exists (
    select 1 from public.destinations d
    where d.id = activities.destination_id and d.user_id = auth.uid()
  ))
  with check (exists (
    select 1 from public.destinations d
    where d.id = activities.destination_id and d.user_id = auth.uid()
  ));

-- ── storage: memory photos ──────────────────────────────────────────────────
-- Public bucket (the app shows photos via getPublicUrl). Files are stored as
-- <user_id>/<destination_id>.jpg and users may only write inside their folder.
insert into storage.buckets (id, name, public)
values ('destination-memories', 'destination-memories', true)
on conflict (id) do update set public = true;

drop policy if exists "Users upload own memory photos" on storage.objects;
create policy "Users upload own memory photos"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'destination-memories'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- upsert (re-uploading a photo) also needs read access to the existing object
drop policy if exists "Users read own memory photos" on storage.objects;
create policy "Users read own memory photos"
  on storage.objects for select to authenticated
  using (
    bucket_id = 'destination-memories'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "Users update own memory photos" on storage.objects;
create policy "Users update own memory photos"
  on storage.objects for update to authenticated
  using (
    bucket_id = 'destination-memories'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "Users delete own memory photos" on storage.objects;
create policy "Users delete own memory photos"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'destination-memories'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- ── privileges ──────────────────────────────────────────────────────────────
-- Newer Supabase projects don't auto-expose tables to the API roles.
-- Signed-in users get table access; RLS above still limits them to their rows.
grant usage on schema public to authenticated;
grant select, insert, update, delete
  on public.profiles, public.destinations, public.activities
  to authenticated;
