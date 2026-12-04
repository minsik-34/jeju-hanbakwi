-- 008_chat_logs.sql — 저장한 상담 기록
-- 007 다음에 실행합니다. 여러 번 실행해도 안전합니다(if not exists).
--
-- 사용자가 상담 화면에서 "대화 저장"을 누를 때만 한 줄 생깁니다(자동 저장 안 함).
-- 대화 글(messages: [{role, content}])만 담고, 동의를 철회하면 서버가 모두 지웁니다.
-- 탈퇴(auth.users 삭제)하면 함께 지워집니다.

create table if not exists public.chat_logs (
  id          bigint generated always as identity primary key,
  user_id     uuid not null references auth.users (id) on delete cascade,
  title       text not null,
  messages    jsonb not null,
  created_at  timestamptz not null default now()
);

create index if not exists chat_logs_user_id_idx on public.chat_logs (user_id, created_at desc);

-- 001 과 같습니다. 웹 · 앱의 공개 키로는 못 읽고, 서버(비밀 키)만 읽고 씁니다.
alter table public.chat_logs enable row level security;
revoke all on public.chat_logs from anon, authenticated;
grant  all on public.chat_logs to service_role;
