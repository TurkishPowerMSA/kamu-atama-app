-- Faz 2 Şema Güncellemesi: Alt kadrolar, çoklu KPSS, mülakat durumu, logo ve başvuru URL'leri.

alter table public.profiles
  add column if not exists onboarding_done boolean not null default false;

alter table public.job_listings
  drop constraint if exists job_listings_min_education_check;

alter table public.job_listings
  add constraint job_listings_min_education_check
  check (min_education in ('ilkokul', 'lise', 'onlisans', 'lisans', 'yuksek_lisans', 'doktora'));

alter table public.job_listings
  add column if not exists has_interview boolean,
  add column if not exists kpss_required boolean not null default true,
  add column if not exists kpss_requirements jsonb not null default '{}'::jsonb,
  add column if not exists education_levels text[] not null default '{lise}',
  add column if not exists positions jsonb not null default '[]'::jsonb,
  add column if not exists institution_logo_url text,
  add column if not exists application_url text,
  add column if not exists is_cancelled boolean not null default false,
  add column if not exists is_correction boolean not null default false;

create index if not exists idx_job_listings_edu_gin
  on public.job_listings using gin (education_levels);

create index if not exists idx_job_listings_kpss_req_gin
  on public.job_listings using gin (kpss_requirements);

create index if not exists idx_job_listings_interview
  on public.job_listings (has_interview, kpss_required)
  where is_active = true;
