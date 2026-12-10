-- Схема БД Silva (PostgreSQL / Supabase)
-- Выполните этот скрипт в Supabase Dashboard -> SQL Editor.

create extension if not exists pgcrypto;

-- 1. Теплицы (одна или несколько на пользователя)
create table if not exists public.greenhouses (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null default 'Моя теплица',
  created_at timestamptz not null default now()
);

-- 2. Текущие показания датчиков (1 запись на теплицу)
create table if not exists public.sensor_readings (
  id uuid primary key default gen_random_uuid(),
  greenhouse_id uuid not null references public.greenhouses(id) on delete cascade,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  air_temp double precision not null,
  air_humidity double precision not null,
  soil_moisture double precision not null,
  light integer not null,
  updated_at timestamptz not null default now(),
  unique (greenhouse_id)
);

-- 3. Устройства теплицы (irrigation, ventilation, light)
create table if not exists public.devices (
  id uuid primary key default gen_random_uuid(),
  greenhouse_id uuid not null references public.greenhouses(id) on delete cascade,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  device_key text not null check (device_key in ('irrigation', 'ventilation', 'light')),
  is_on boolean not null default false,
  mode text not null default 'manual' check (mode in ('manual', 'auto')),
  updated_at timestamptz not null default now(),
  unique (greenhouse_id, device_key)
);

-- 4. История показаний (минимум за 7 дней)
create table if not exists public.readings_history (
  id uuid primary key default gen_random_uuid(),
  greenhouse_id uuid not null references public.greenhouses(id) on delete cascade,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  air_temp double precision not null,
  air_humidity double precision not null,
  soil_moisture double precision not null,
  light integer not null,
  recorded_at timestamptz not null default now()
);

create index if not exists idx_readings_history_greenhouse_time
  on public.readings_history (greenhouse_id, recorded_at desc);

-- 5. Настройки теплицы (режим, культура, стадия, пороги, расписание, единицы)
create table if not exists public.settings (
  id uuid primary key default gen_random_uuid(),
  greenhouse_id uuid not null references public.greenhouses(id) on delete cascade,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  is_auto_mode boolean not null default false,
  crop_id text not null default 'tomato',
  stage text not null default 'flowering',
  thresholds jsonb not null default '{}'::jsonb,
  schedule jsonb not null default '{}'::jsonb,
  units jsonb not null default '{"temp":"C","volume":"L","lang":"ru","timeFormat":"24h"}'::jsonb,
  updated_at timestamptz not null default now(),
  unique (greenhouse_id)
);

-- Включаем Row Level Security (RLS) для всех таблиц
alter table public.greenhouses enable row level security;
alter table public.sensor_readings enable row level security;
alter table public.devices enable row level security;
alter table public.readings_history enable row level security;
alter table public.settings enable row level security;

-- Политики RLS: каждый пользователь видит и изменяет только свою теплицу
drop policy if exists "Users manage own greenhouses" on public.greenhouses;
create policy "Users manage own greenhouses"
  on public.greenhouses
  for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Users manage own sensor_readings" on public.sensor_readings;
create policy "Users manage own sensor_readings"
  on public.sensor_readings
  for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Users manage own devices" on public.devices;
create policy "Users manage own devices"
  on public.devices
  for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Users manage own readings_history" on public.readings_history;
create policy "Users manage own readings_history"
  on public.readings_history
  for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Users manage own settings" on public.settings;
create policy "Users manage own settings"
  on public.settings
  for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- Включаем Realtime для живого обновления дашборда и состояния устройств
alter publication supabase_realtime add table sensor_readings, devices;
