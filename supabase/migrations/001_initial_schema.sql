-- Kamu Atama & KPSS Bildirim Uygulaması — Supabase PostgreSQL Şeması
-- Güvenlik: Tüm tablolarda RLS aktif, auth.uid() initPlan için (select auth.uid()) olarak sarılmıştır.

create extension if not exists pgcrypto;

-- 1. Aday Profilleri
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  nickname text not null default 'Aday',
  birth_date date,
  height_cm smallint check (height_cm is null or height_cm between 120 and 230),
  weight_kg smallint check (weight_kg is null or weight_kg between 35 and 220),
  gender text check (gender is null or gender in ('erkek', 'kadin', 'belirtilmedi')),
  city_code smallint check (city_code is null or city_code between 1 and 81),
  education_levels jsonb not null default '[]'::jsonb,
  kpss_scores jsonb not null default '{}'::jsonb,
  driver_licenses text[] not null default '{}',
  is_disabled boolean not null default false,
  has_security_card boolean not null default false,
  is_active_student boolean not null default false,
  sgk_days integer not null default 0 check (sgk_days >= 0),
  certificates text[] not null default '{}',
  updated_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

create policy "profiles_select_own" on public.profiles
  for select using ((select auth.uid()) = id);

create policy "profiles_insert_own" on public.profiles
  for insert with check ((select auth.uid()) = id);

create policy "profiles_update_own" on public.profiles
  for update using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

-- 2. Kamu İlanları
create table if not exists public.job_listings (
  id uuid primary key default gen_random_uuid(),
  external_key text unique not null,
  title text not null,
  institution_name text not null,
  category text not null check (category in ('memur_4a', 'sozlesmeli_4b', 'isci_iskur', 'kpsssiz', 'polis_asker', 'akademik')),
  city_codes smallint[] not null default '{}',
  is_nationwide boolean not null default false,
  quota_count integer not null default 1 check (quota_count >= 1),
  publish_date date not null default current_date,
  application_start date,
  application_end date not null,
  min_education text not null default 'lise' check (min_education in ('ilkokul', 'lise', 'onlisans', 'lisans', 'yuksek_lisans')),
  kpss_type text,
  min_kpss_score numeric(6, 3),
  min_age smallint,
  max_age smallint,
  min_height_cm smallint,
  required_gender text check (required_gender is null or required_gender in ('erkek', 'kadin')),
  required_licenses text[] not null default '{}',
  required_certificates text[] not null default '{}',
  requires_student boolean,
  min_sgk_days integer not null default 0,
  requires_disabled boolean not null default false,
  requires_security_card boolean not null default false,
  official_source_url text not null,
  source_name text not null default 'Resmî Gazete',
  summary_notes text,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create index if not exists idx_job_listings_active_end
  on public.job_listings (is_active, application_end asc);

create index if not exists idx_job_listings_category
  on public.job_listings (category, publish_date desc);

create index if not exists idx_job_listings_cities_gin
  on public.job_listings using gin (city_codes);

alter table public.job_listings enable row level security;

create policy "job_listings_public_read" on public.job_listings
  for select using (is_active = true);

-- 3. Kayıtlı & Başvurulan İlanlar
create table if not exists public.saved_jobs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  job_id uuid not null references public.job_listings(id) on delete cascade,
  status text not null default 'saved' check (status in ('saved', 'applied', 'interview', 'completed')),
  remind_at timestamptz,
  created_at timestamptz not null default now(),
  unique (user_id, job_id)
);

create index if not exists idx_saved_jobs_user on public.saved_jobs (user_id, created_at desc);

alter table public.saved_jobs enable row level security;

create policy "saved_jobs_own_all" on public.saved_jobs
  for all using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- 4. Kayıtlı Filtre Bildirimleri (Ücretsiz)
create table if not exists public.saved_filter_alerts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  label text not null,
  filters jsonb not null default '{}'::jsonb,
  is_enabled boolean not null default true,
  created_at timestamptz not null default now()
);

create index if not exists idx_saved_filter_alerts_user on public.saved_filter_alerts (user_id);

alter table public.saved_filter_alerts enable row level security;

create policy "saved_filter_alerts_own_all" on public.saved_filter_alerts
  for all using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
