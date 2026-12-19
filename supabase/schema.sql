-- 低価格車両一覧：Supabase の表・権限・写真置き場
-- お客様（ログインなし）は cars と写真だけ読める。
-- 仕入れ金額・車体番号（car_costs）はスタッフ（staff 表に登録された人）だけが読める・書ける。

-- スタッフ名簿
create table if not exists public.staff (
  user_id uuid primary key references auth.users(id) on delete cascade,
  email text,
  created_at timestamptz not null default now()
);
alter table public.staff enable row level security;

create or replace function public.is_staff()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (select 1 from public.staff where user_id = auth.uid());
$$;
revoke all on function public.is_staff() from public;
grant execute on function public.is_staff() to anon, authenticated;

drop policy if exists "staff can read staff" on public.staff;
create policy "staff can read staff" on public.staff
  for select to authenticated using (public.is_staff());

-- 車両（お客様にも見せる項目だけ）
create table if not exists public.cars (
  id uuid primary key default gen_random_uuid(),
  model text not null,
  year int,
  color text,
  shaken text check (shaken is null or shaken ~ '^\d{4}-\d{2}$'),
  km int,
  memo text,
  photos text[] not null default '{}',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
alter table public.cars enable row level security;

drop policy if exists "anyone can read cars" on public.cars;
create policy "anyone can read cars" on public.cars
  for select to anon, authenticated using (true);
drop policy if exists "staff can insert cars" on public.cars;
create policy "staff can insert cars" on public.cars
  for insert to authenticated with check (public.is_staff());
drop policy if exists "staff can update cars" on public.cars;
create policy "staff can update cars" on public.cars
  for update to authenticated using (public.is_staff()) with check (public.is_staff());
drop policy if exists "staff can delete cars" on public.cars;
create policy "staff can delete cars" on public.cars
  for delete to authenticated using (public.is_staff());

-- 社内だけの情報（仕入れ金額・車体番号）
create table if not exists public.car_costs (
  car_id uuid primary key references public.cars(id) on delete cascade,
  cost numeric,          -- 万円
  vin text,
  updated_at timestamptz not null default now()
);
alter table public.car_costs enable row level security;
revoke all on public.car_costs from anon;

drop policy if exists "staff only" on public.car_costs;
create policy "staff only" on public.car_costs
  for all to authenticated using (public.is_staff()) with check (public.is_staff());

-- 写真置き場（誰でも見られる、スタッフだけアップロード・削除）
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('car-photos', 'car-photos', true, 10485760, array['image/jpeg','image/png','image/webp'])
on conflict (id) do update set public = true;

drop policy if exists "staff upload car photos" on storage.objects;
create policy "staff upload car photos" on storage.objects
  for insert to authenticated with check (bucket_id = 'car-photos' and public.is_staff());
drop policy if exists "staff delete car photos" on storage.objects;
create policy "staff delete car photos" on storage.objects
  for delete to authenticated using (bucket_id = 'car-photos' and public.is_staff());

-- 変更をすぐ画面に反映（Realtime）
do $$ begin
  alter publication supabase_realtime add table public.cars;
exception when duplicate_object then null; end $$;
do $$ begin
  alter publication supabase_realtime add table public.car_costs;
exception when duplicate_object then null; end $$;
