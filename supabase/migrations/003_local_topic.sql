-- 003_local_topic.sql — 내 주제: 제주 술 · 특산품 (탐라아라길 양조장 과제)
-- Supabase 대시보드 > SQL Editor 에서 001 · 002 다음에 실행합니다. (여러 번 실행해도 안전)
-- 데이터는 supabase/seed_local_topic.sql 로 넣습니다.
--
-- 관광지(spots)와 따로 표를 둔 까닭: 술 · 특산품은 "제철 달"처럼 관광지에 없는 칸이 필요하고,
-- 수업용 샘플 자료라 나중에 업체에 확인한 자료로 통째로 바꾸기 쉽게 하려는 것입니다.

-- 1) 꽃 — 꽃술의 꽃과 피는 달 ------------------------------------------------
create table if not exists public.local_flowers (
  id          text primary key,                       -- 영문 이름 (예: camellia)
  name        text not null,
  months      int[] not null default '{}',            -- 피는 달 (1~12)
  story       text not null default '',
  sort_order  int not null default 0                  -- 화면에 보일 순서
);

-- 2) 전통주 -------------------------------------------------------------------
create table if not exists public.local_drinks (
  id          text primary key,
  name        text not null,
  kind        text not null,                          -- 약주 · 증류식 소주 · 과실주 …
  strength    text not null default '',               -- 도수 (대략, 글로 적음)
  story       text not null default '',
  taste       text not null default '',
  pairing     text[] not null default '{}',           -- 어울리는 음식
  sort_order  int not null default 0
);

-- 3) 특산품과 제철 달 ---------------------------------------------------------
create table if not exists public.local_products (
  id          text primary key,
  name        text not null,
  kind        text not null,                          -- 과일 · 채소 · 수산물 …
  area        text not null default '',               -- 많이 나는 곳
  months      int[] not null default '{}',            -- 제철 달 (1~12)
  note        text not null default '',
  sort_order  int not null default 0
);

-- 4) 양조장 -------------------------------------------------------------------
create table if not exists public.local_breweries (
  id          text primary key,
  name        text not null,
  area        text not null,                          -- 제주시 · 서귀포시
  town        text not null default '',               -- 읍 · 면 · 동
  lat         double precision,                       -- 마을 수준의 대략 값
  lng         double precision,
  drinks      text[] not null default '{}',           -- 빚는 술 (local_drinks.name)
  note        text not null default '',
  sort_order  int not null default 0
);

-- 5) 보안 — 001 과 같습니다. 서버(비밀 키)만 읽고 씁니다. -------------------------
alter table public.local_flowers   enable row level security;
alter table public.local_drinks    enable row level security;
alter table public.local_products  enable row level security;
alter table public.local_breweries enable row level security;

revoke all on public.local_flowers, public.local_drinks, public.local_products, public.local_breweries from anon, authenticated;
grant  all on public.local_flowers, public.local_drinks, public.local_products, public.local_breweries to service_role;
