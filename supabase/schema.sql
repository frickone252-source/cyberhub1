-- CYBERHUB schema for Supabase. Run in SQL Editor in a new/empty project.
create extension if not exists pgcrypto;
create table if not exists public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 full_name text not null default '',
 role text not null default 'player' check (role in ('player','owner')),
 created_at timestamptz not null default now()
);
create table if not exists public.clubs (
 id uuid primary key default gen_random_uuid(),
 owner_id uuid not null references auth.users(id) on delete cascade,
 name text not null, city text not null default '', address text not null default '',
 description text not null default '', created_at timestamptz not null default now()
);
create table if not exists public.computers (
 id uuid primary key default gen_random_uuid(),
 club_id uuid not null references public.clubs(id) on delete cascade,
 name text not null, category text not null default 'STANDARD', hourly_rate numeric(10,2) not null default 180,
 is_active boolean not null default true, created_at timestamptz not null default now()
);
create table if not exists public.bookings (
 id uuid primary key default gen_random_uuid(),
 player_id uuid not null references auth.users(id) on delete cascade,
 club_id uuid not null references public.clubs(id) on delete cascade,
 computer_id uuid not null references public.computers(id) on delete cascade,
 starts_at timestamptz not null, ends_at timestamptz not null,
 status text not null default 'pending' check (status in ('pending','confirmed','cancelled','completed')),
 total_price numeric(10,2) not null default 0, created_at timestamptz not null default now(),
 constraint valid_booking_time check (ends_at > starts_at)
);
alter table public.profiles enable row level security;
alter table public.clubs enable row level security;
alter table public.computers enable row level security;
alter table public.bookings enable row level security;
create policy "profiles read self" on public.profiles for select using (auth.uid() = id);
create policy "profiles insert self" on public.profiles for insert with check (auth.uid() = id);
create policy "profiles update self" on public.profiles for update using (auth.uid() = id);
create policy "clubs public read" on public.clubs for select using (true);
create policy "owners create clubs" on public.clubs for insert with check (auth.uid() = owner_id);
create policy "owners update own clubs" on public.clubs for update using (auth.uid() = owner_id);
create policy "owners delete own clubs" on public.clubs for delete using (auth.uid() = owner_id);
create policy "computers public read" on public.computers for select using (true);
create policy "owners manage computers" on public.computers for all using (exists(select 1 from public.clubs c where c.id=club_id and c.owner_id=auth.uid())) with check (exists(select 1 from public.clubs c where c.id=club_id and c.owner_id=auth.uid()));
create policy "players read own bookings" on public.bookings for select using (auth.uid()=player_id or exists(select 1 from public.clubs c where c.id=club_id and c.owner_id=auth.uid()));
create policy "players create own bookings" on public.bookings for insert with check (auth.uid()=player_id);
create policy "players or owners update bookings" on public.bookings for update using (auth.uid()=player_id or exists(select 1 from public.clubs c where c.id=club_id and c.owner_id=auth.uid()));
create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$
begin insert into public.profiles(id,full_name,role) values(new.id,coalesce(new.raw_user_meta_data->>'name',''),coalesce(new.raw_user_meta_data->>'role','player')) on conflict(id) do nothing; return new; end; $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();
