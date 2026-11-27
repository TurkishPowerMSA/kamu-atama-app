-- Faz 3: Tek Kimlik (Auth) + Yönetici (Admin) Rolü ve İlan Yönetim Yetkisi

alter table public.profiles
  add column if not exists email text,
  add column if not exists role text not null default 'user' check (role in ('user', 'admin'));

-- Yeni kullanıcı kaydolduğunda otomatik profil satırı oluşturur (varsayılan rol: user)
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
    coalesce(new.raw_user_meta_data ->> 'name', split_part(coalesce(new.email, 'Aday'), '@', 1))
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Kullanıcı kendi rolünü admin'e yükseltemesin diye güvenli update politikası
drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own" on public.profiles
  for update using ((select auth.uid()) = id)
  with check (
    (select auth.uid()) = id
    and role = (select p.role from public.profiles p where p.id = (select auth.uid()))
  );

-- Yardımcı admin kontrol fonksiyonu
create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = (select auth.uid()) and role = 'admin'
  );
$$;

-- Sadece admin rolündeki kullanıcılar job_listings üzerinde ekleme/güncelleme/silme yapabilir
drop policy if exists "job_listings_admin_insert" on public.job_listings;
create policy "job_listings_admin_insert" on public.job_listings
  for insert with check (public.is_admin());

drop policy if exists "job_listings_admin_update" on public.job_listings;
create policy "job_listings_admin_update" on public.job_listings
  for update using (public.is_admin())
  with check (public.is_admin());

drop policy if exists "job_listings_admin_delete" on public.job_listings;
create policy "job_listings_admin_delete" on public.job_listings
  for delete using (public.is_admin());
