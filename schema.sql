-- ═══ 은퇴시계(배당트래커) Supabase 스키마 v1 ═══
-- Supabase 대시보드 → SQL Editor에 전체 붙여넣고 Run 하면 됩니다.

-- 1. 프로필 (닉네임 등 커뮤니티에 공개되는 최소 정보)
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  nickname text not null default '감자',
  created_at timestamptz not null default now()
);
alter table public.profiles enable row level security;

drop policy if exists "profiles_read_all" on public.profiles;
create policy "profiles_read_all" on public.profiles
  for select using (auth.role() = 'authenticated');  -- 닉네임은 로그인 유저끼리 공개(랭킹/피드용)

drop policy if exists "profiles_insert_own" on public.profiles;
create policy "profiles_insert_own" on public.profiles
  for insert with check (auth.uid() = id);

drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own" on public.profiles
  for update using (auth.uid() = id);

-- 가입 시 프로필 자동 생성 (닉네임은 가입 폼의 metadata에서)
create or replace function public.handle_new_user()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  insert into public.profiles (id, nickname)
  values (new.id, coalesce(new.raw_user_meta_data->>'nickname', '감자' || substr(new.id::text, 1, 4)))
  on conflict (id) do nothing;
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- 2. 앱 상태 (기기 간 동기화용 — 본인만 읽고 쓸 수 있음)
create table if not exists public.app_states (
  user_id uuid primary key references auth.users(id) on delete cascade,
  state jsonb not null,
  updated_at timestamptz not null default now()
);
alter table public.app_states enable row level security;

drop policy if exists "app_states_own" on public.app_states;
create policy "app_states_own" on public.app_states
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- 3. (2단계 예약) 공개 지표 — 금액이 아닌 비율/일수만 커뮤니티에 공개
--    커버율%, 단축일수, 스트릭 등. 지금은 테이블만 만들어 둡니다.
create table if not exists public.public_stats (
  user_id uuid primary key references auth.users(id) on delete cascade,
  shortened_days numeric not null default 0,   -- 은퇴 단축 누적일
  progress_pct numeric not null default 0,     -- 목표 달성률 %
  streak_days int not null default 0,          -- 연속 기록일
  updated_at timestamptz not null default now()
);
alter table public.public_stats enable row level security;

drop policy if exists "public_stats_read_all" on public.public_stats;
create policy "public_stats_read_all" on public.public_stats
  for select using (auth.role() = 'authenticated');

drop policy if exists "public_stats_write_own" on public.public_stats;
create policy "public_stats_write_own" on public.public_stats
  for insert with check (auth.uid() = user_id);

drop policy if exists "public_stats_update_own" on public.public_stats;
create policy "public_stats_update_own" on public.public_stats
  for update using (auth.uid() = user_id);
