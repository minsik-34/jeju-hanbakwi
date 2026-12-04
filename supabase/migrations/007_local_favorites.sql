-- 007_local_favorites.sql — 술 · 특산품 찜
-- 006 다음에 실행합니다. 여러 번 실행해도 안전합니다(if not exists).
--
-- 술(local_drinks)과 특산품(local_products)은 표가 둘이라 외래 키 대신 (종류, id) 로 적습니다.
-- 없는 술 · 특산품을 찜하지 못하게 하는 일은 서버(services/local_favorites.py)가 확인합니다.
-- 탈퇴(auth.users 삭제)하면 함께 지워집니다.

create table if not exists public.local_favorites (
  user_id    uuid not null references auth.users (id) on delete cascade,
  item_type  text not null check (item_type in ('drink', 'product')),
  item_id    text not null,
  created_at timestamptz not null default now(),
  primary key (user_id, item_type, item_id)          -- 같은 것을 두 번 찜할 수 없음
);

-- 001 과 같습니다. 웹 · 앱의 공개 키로는 못 읽고, 서버(비밀 키)만 읽고 씁니다.
alter table public.local_favorites enable row level security;
revoke all on public.local_favorites from anon, authenticated;
grant  all on public.local_favorites to service_role;
