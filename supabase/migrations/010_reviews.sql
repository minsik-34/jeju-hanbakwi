-- 010_reviews.sql — 관광지 후기(별점 + 한 줄 후기)
-- 009 다음에 Supabase 대시보드 > SQL Editor 에서 실행합니다. 여러 번 실행해도 안전합니다(if not exists).
--
-- 한 사람이 한 관광지에 후기 한 개(user_id + spot_id 가 유일). 다시 쓰면 고쳐집니다.
-- 지우지 않고 관리자가 "숨기기"(hidden)로 공개 목록에서 뺍니다.
-- 이 SQL 을 실행하기 전에는 후기 목록이 비어 있고 쓰기가 안 됩니다(다른 화면은 그대로).

create table if not exists public.spot_reviews (
  id         bigint generated always as identity primary key,
  spot_id    bigint      not null references public.spots (id) on delete cascade,
  user_id    uuid        not null references auth.users (id) on delete cascade,
  rating     smallint    not null check (rating between 1 and 5),
  body       text        not null check (char_length(body) between 1 and 200),
  hidden     boolean     not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, spot_id)
);

-- 관광지별 최신순 목록을 빠르게
create index if not exists spot_reviews_spot_idx on public.spot_reviews (spot_id, id desc);

-- 001 과 같습니다. 웹 · 앱의 공개 키로는 못 읽고, 서버(비밀 키)만 읽고 씁니다.
alter table public.spot_reviews enable row level security;
revoke all on public.spot_reviews from anon, authenticated;
grant  all on public.spot_reviews to service_role;
