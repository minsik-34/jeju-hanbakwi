-- 005_chat_quota.sql — 사용자별 무료 챗봇 사용량과 분당 제한

create table if not exists public.chat_usage (
  user_id          uuid primary key references auth.users (id) on delete cascade,
  free_used        integer not null default 0 check (free_used between 0 and 3),
  minute_started_at timestamptz not null default now(),
  minute_requests  integer not null default 0 check (minute_requests between 0 and 10),
  updated_at       timestamptz not null default now()
);

alter table public.chat_usage enable row level security;
revoke all on public.chat_usage from anon, authenticated;
grant all on public.chat_usage to service_role;

-- 돌려주는 칸을 바꿀 때 create or replace 로는 안 되므로 먼저 지웁니다.
drop function if exists public.reserve_chat_request(uuid);

-- used_free: 이번 요청이 무료 횟수를 썼는지. 남은 횟수(free_remaining)만으로는
-- "방금 마지막 무료를 썼다"와 "무료가 이미 없었다"를 구분할 수 없어서 따로 돌려줍니다.
create function public.reserve_chat_request(p_user_id uuid)
returns table (allowed boolean, free_remaining integer, used_free boolean)
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_free_used integer;
  previous_free_used integer;
begin
  insert into public.chat_usage (user_id)
  values (p_user_id)
  on conflict (user_id) do nothing;

  -- 같은 사용자의 요청이 동시에 와도 한 번씩 세도록 줄을 잠급니다.
  select chat_usage.free_used
    into previous_free_used
    from public.chat_usage
    where chat_usage.user_id = p_user_id
    for update;

  update public.chat_usage
  set
    free_used = least(free_used + 1, 3),
    minute_requests = case
      when minute_started_at <= now() - interval '1 minute' then 1
      else minute_requests + 1
    end,
    minute_started_at = case
      when minute_started_at <= now() - interval '1 minute' then now()
      else minute_started_at
    end,
    updated_at = now()
  where user_id = p_user_id
    and (minute_started_at <= now() - interval '1 minute' or minute_requests < 10)
  returning free_used into current_free_used;

  if not found then
    select chat_usage.free_used
      into current_free_used
      from public.chat_usage
      where chat_usage.user_id = p_user_id;
    return query select false, greatest(0, 3 - current_free_used), false;
  else
    return query select true, greatest(0, 3 - current_free_used), previous_free_used < 3;
  end if;
end;
$$;

revoke all on function public.reserve_chat_request(uuid) from public, anon, authenticated;
grant execute on function public.reserve_chat_request(uuid) to service_role;
