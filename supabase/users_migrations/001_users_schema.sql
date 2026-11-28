-- DB2: Kullanıcılar, Profiller, Kayıtlı İlanlar ve Filtre Alarmları Veritabanı
-- Proje: kamu-atama-users (mqduwezopgxwekbdigmc)
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text,
  role text not null default 'user' check (role in ('user', 'admin')),
  nickname text not null default 'Aday',
  manual_age smallint check (manual_age is null or manual_age between 15 and 80),
  birth_date date,
  height_cm smallint check (height_cm is null or height_cm between 120 and 230),
  weight_kg smallint check (weight_kg is null or weight_kg between 35 and 220),
  gender text check (gender is null or gender in ('erkek', 'kadin', 'belirtilmedi')),
  city_code smallint check (city_code is null or city_code between 1 and 81),
  education_levels jsonb not null default '["lise"]'::jsonb,
  kpss_scores jsonb not null default '{}'::jsonb,
  driver_licenses text[] not null default '{}',
  is_disabled boolean not null default false,
  has_security_card boolean not null default false,
  is_active_student boolean not null default false,
  sgk_days integer not null default 0 check (sgk_days >= 0),
  certificates text[] not null default '{}',
  onboarding_done boolean not null default true,
  updated_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

create policy "profiles_select_own" on public.profiles
  for select using ((select auth.uid()) = id);

create policy "profiles_insert_own" on public.profiles
  for insert with check ((select auth.uid()) = id and role = 'user');

create policy "profiles_update_own" on public.profiles
  for update using ((select auth.uid()) = id)
  with check (
    (select auth.uid()) = id
    and role = (select p.role from public.profiles p where p.id = (select auth.uid()))
  );

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, email, nickname)
  values (
    new.id,
    new.email,
    coalesce(
      new.raw_user_meta_data ->> 'full_name',
      new.raw_user_meta_data ->> 'name',
      split_part(coalesce(new.email, 'Aday'), '@', 1)
    )
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

create table if not exists public.saved_jobs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  job_id text not null,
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
