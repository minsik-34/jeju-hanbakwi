"""요청 횟수 제한. 로그인 없이 부를 수 있는 AI 일정(/agent/plan)이 Gemini 비용을 끝없이 쓰지 않게 막습니다.

서버 메모리에 세므로 서버(인스턴스)마다 따로 셉니다. 완벽한 차단이 아니라 한 사람이
짧은 시간에 몰아서 부르는 것을 줄이는 "첫 번째 문"입니다. 더 엄격하게 하려면 DB 에 세야 합니다.
"""

import time
from collections import deque
from threading import Lock


class SlidingWindowLimiter:
    """키(IP 등)마다 최근 window_seconds 초 안의 요청이 limit 개를 넘지 않게 합니다."""

    def __init__(self, limit: int, window_seconds: float, clock=time.monotonic):
        self.limit = limit
        self.window = window_seconds
        self.clock = clock
        self._hits: dict[str, deque[float]] = {}
        self._lock = Lock()

    def allow(self, key: str) -> bool:
        now = self.clock()
        with self._lock:
            hits = self._hits.setdefault(key, deque())
            while hits and now - hits[0] >= self.window:
                hits.popleft()
            if len(hits) >= self.limit:
                return False
            hits.append(now)
            # 오래 안 온 키는 지워 메모리가 계속 늘지 않게 합니다.
            if len(self._hits) > 10_000:
                self._hits = {k: v for k, v in self._hits.items() if v and now - v[-1] < self.window}
            return True

    def reset(self) -> None:
        with self._lock:
            self._hits.clear()


# AI 일정: 한 IP 에서 1분에 5번, 1시간에 30번까지.
PLAN_PER_MINUTE = SlidingWindowLimiter(5, 60)
PLAN_PER_HOUR = SlidingWindowLimiter(30, 60 * 60)


def client_ip(headers, fallback: str | None) -> str:
    """요청한 사람의 IP. Vercel 은 x-forwarded-for 맨 앞에 실제 IP 를 넣어 줍니다(사용자가 꾸민 값은 덮어씀)."""
    forwarded = headers.get("x-forwarded-for", "")
    first = forwarded.split(",")[0].strip()
    return first or (fallback or "unknown")


def allow_plan_request(ip: str) -> bool:
    # 1분 제한에 걸린 요청은 1시간 횟수에 세지 않습니다.
    return PLAN_PER_MINUTE.allow(ip) and PLAN_PER_HOUR.allow(ip)


def reset_plan_limits() -> None:
    PLAN_PER_MINUTE.reset()
    PLAN_PER_HOUR.reset()
