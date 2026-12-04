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

create or replace function public.reserve_chat_request(p_user_id uuid)
returns table (allowed boolean, free_remaining integer)
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_free_used integer;
begin
  insert into public.chat_usage (user_id)
  values (p_user_id)
  on conflict (user_id) do nothing;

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
    return query select false, greatest(0, 3 - current_free_used);
  else
    return query select true, greatest(0, 3 - current_free_used);
  end if;
end;
$$;

revoke all on function public.reserve_chat_request(uuid) from public, anon, authenticated;
grant execute on function public.reserve_chat_request(uuid) to service_role;
