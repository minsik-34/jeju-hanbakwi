-- 009_admin.sql — 관리자 기능: 숨기기 칸 + 사용자 이용 정지
-- 008 다음에 Supabase 대시보드 > SQL Editor 에서 실행합니다. 여러 번 실행해도 안전합니다(if not exists).
--
-- 지우지 않고 "숨기기"로 공개 목록에서 뺍니다. 되돌릴 수 있고, 실수로 자료를 잃지 않습니다.
-- 이 SQL 을 실행하기 전에는 관리자 화면의 숨기기 · 정지가 동작하지 않습니다(공개 화면은 그대로).

alter table public.spots           add column if not exists hidden boolean not null default false;
alter table public.local_drinks    add column if not exists hidden boolean not null default false;
alter table public.local_products  add column if not exists hidden boolean not null default false;
alter table public.local_breweries add column if not exists hidden boolean not null default false;

-- 정지된 사용자. 탈퇴(auth.users 삭제)하면 함께 지워집니다.
create table if not exists public.user_suspensions (
  user_id    uuid primary key references auth.users (id) on delete cascade,
  reason     text not null default '',
  created_at timestamptz not null default now()
);

-- 001 과 같습니다. 웹 · 앱의 공개 키로는 못 읽고, 서버(비밀 키)만 읽고 씁니다.
alter table public.user_suspensions enable row level security;
revoke all on public.user_suspensions from anon, authenticated;
grant  all on public.user_suspensions to service_role;
