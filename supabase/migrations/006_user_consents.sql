-- 006_user_consents.sql — 개인정보 수집 · 이용 동의 기록
-- 005 다음에 실행합니다. 여러 번 실행해도 안전합니다(if not exists).
--
-- 사용자마다 "어느 버전의 동의서에, 언제 동의했는지" 한 줄만 둡니다.
-- 동의서가 바뀌면 서버의 CONSENT_VERSION 을 올리고, 버전이 다르면 다시 동의를 받습니다.
-- 탈퇴(auth.users 삭제)하면 함께 지워집니다.

create table if not exists public.user_consents (
  user_id    uuid primary key references auth.users (id) on delete cascade,
  version    text not null,
  agreed_at  timestamptz not null default now()
);

-- 001 과 같습니다. 웹 · 앱의 공개 키로는 못 읽고, 서버(비밀 키)만 읽고 씁니다.
alter table public.user_consents enable row level security;
revoke all on public.user_consents from anon, authenticated;
grant  all on public.user_consents to service_role;
