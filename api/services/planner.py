"""AI 일정 작성과 AI 사용 불가 시의 규칙 추천."""

import json
import logging
from typing import Any

import httpx
from pydantic import ValidationError

from constants import GEMINI_ENDPOINT, THEME_LOCAL
from schemas import Brewery, PlanRequest, PlanResponse, Product, Spot
from services.local_planner import LocalExtrasPlanner
from services.local_topic import current_month
from services.plan_common import PlannedStop, Planner, PlanningInput, build_response

logger = logging.getLogger(__name__)

_TIMES = ("오전", "점심", "오후", "저녁")
_THEMES = (
    "바다",
    "오름",
    "숲",
    "폭포",
    "박물관",
    "체험",
    "카페",
    "시장",
    "역사",
    "아이와",
    "사진",
    "드라이브",
)


class RulePlanner:
    name = "rule"

    def plan(self, request: PlanningInput) -> PlanResponse:
        ranked = sorted(
            request.spots,
            key=lambda spot: (-_relevance(spot, request.request), spot.id),
        )
        stops_by_day = []
        for day_spots in _split_days(ranked, request.request.days):
            stops_by_day.append(
                [
                    PlannedStop(
                        spot_id=spot.id,
                        time=_TIMES[index],
                        reason=spot.one_liner or f"{spot.area}에서 둘러보기 좋은 장소예요.",
                    )
                    for index, spot in enumerate(day_spots)
                ]
            )

        answer = (
            f"요청하신 조건을 바탕으로 등록된 관광지에서 "
            f"{request.request.days}일 일정을 골랐어요."
        )
        return build_response(
            request,
            mode=self.name,
            answer=answer,
            stops_by_day=stops_by_day,
        )


class GeminiPlanner:
    name = "ai"
    _endpoint = GEMINI_ENDPOINT

    def __init__(self, api_key: str):
        self.api_key = api_key

    def plan(self, request: PlanningInput) -> PlanResponse | None:
        response_data: dict[str, Any]
        try:
            response = httpx.post(
                self._endpoint,
                # 키를 주소(?key=)에 넣으면 로그에 남을 수 있어 머리글로 보냅니다.
                headers={"x-goog-api-key": self.api_key},
                json={
                    "contents": [{"parts": [{"text": _prompt(request)}]}],
                    "generationConfig": {"responseMimeType": "application/json"},
                },
                # 관광지 목록 전체를 보내 답이 길어 25초로는 자주 모자랐습니다.
                timeout=60,
            )
            response.raise_for_status()
            response_data = response.json()
            text = response_data["candidates"][0]["content"]["parts"][0]["text"]
            generated = json.loads(_strip_code_fence(text))
        except (
            httpx.HTTPError,
            ValueError,
            KeyError,
            IndexError,
            TypeError,
        ) as error:
            # 상태 코드(404 모델 없음 · 429 할당량 · 403 키)를 남겨야 원인을 찾을 수 있습니다. 키는 남기지 않습니다.
            status = error.response.status_code if isinstance(error, httpx.HTTPStatusError) else "-"
            logger.warning(
                "Gemini 일정 작성 실패; 규칙 추천으로 전환합니다 (%s, 상태 %s)", type(error).__name__, status
            )
            return None

        return _validated_ai_response(request, generated)


def choose_planners(api_key: str, include: list[str] | None = None) -> list[Planner]:
    """키가 있으면 AI를 먼저 시도하고, 언제든 규칙 추천으로 이어집니다.

    술 · 특산품을 넣어 달라고 하면 각 작성기를 LocalExtrasPlanner 로 감쌉니다.
    """
    planners: list[Planner] = []
    if api_key:
        planners.append(GeminiPlanner(api_key))
    planners.append(RulePlanner())
    if include:
        planners = [LocalExtrasPlanner(planner) for planner in planners]
    return planners


class NoSpotsToPlan(Exception):
    """고른 관광지(spot_ids)가 모두 없거나 숨겨졌을 때."""


def plan_trip(request: PlanRequest, repo, api_key: str) -> PlanResponse:
    """DB 관광지를 불러와 작성기를 차례로 시도합니다. spot_ids 가 있으면 그 관광지만 씁니다."""
    spots = repo.list_all_spots()  # 숨긴 관광지는 빠져 있습니다
    if request.spot_ids:
        chosen = set(request.spot_ids)
        spots = [spot for spot in spots if (spot["id"] if isinstance(spot, dict) else spot.id) in chosen]
        if not spots:
            raise NoSpotsToPlan

    include = request.include
    context = PlanningInput(
        request=request,
        spots=[spot if isinstance(spot, Spot) else Spot.model_validate(spot) for spot in spots],
        # 술 · 특산품 자료는 넣어 달라고 할 때만 불러옵니다.
        breweries=[Brewery.model_validate(b) for b in repo.list_local_breweries()] if "brewery" in include else [],
        products=[Product.model_validate(p) for p in repo.list_local_products()] if "season" in include else [],
        month=request.start_date.month if request.start_date else current_month(),
    )
    for planner in choose_planners(api_key, include):
        result = planner.plan(context)
        if result is not None:
            return result
    raise RuntimeError("사용할 수 있는 일정 작성기가 없습니다.")


def _split_days(ranked: list[Spot], days: int) -> list[list[Spot]]:
    """하루 3곳씩 나눕니다. 내 주제(술 · 특산품) 장소가 있으면 하루 1곳을 점심 자리(두 번째)에 넣습니다.

    주제 장소는 시장 · 향토 음식 거리가 많아 점심에 어울리고, 하루 1곳이면 여행 요청(바다 · 숲 등)도 지킵니다.
    """
    local = [spot for spot in ranked if THEME_LOCAL in spot.theme_tags]
    others = [spot for spot in ranked if THEME_LOCAL not in spot.theme_tags]
    result = []
    for day in range(days):
        if day < len(local):
            picked, others = others[:2], others[2:]
            day_spots = picked[:1] + [local[day]] + picked[1:]
        else:
            day_spots, others = others[:3], others[3:]
        if day_spots:
            result.append(day_spots)
    return result


def _relevance(spot, request: PlanRequest) -> int:
    text = f"{request.message} {request.companions or ''}".lower()
    score = sum(2 for theme in spot.theme_tags if theme in text)
    if any(word in text for word in ("비", "실내")) and spot.indoor:
        score += 3
    if "아이" in text and "아이와" in spot.theme_tags:
        score += 2
    if spot.area in request.message:
        score += 1
    return score


def _prompt(request: PlanningInput) -> str:
    spots = [
        {
            "id": spot.id,
            "title": spot.title,
            "area": spot.area,
            "category": spot.category,
            "one_liner": spot.one_liner,
            "theme_tags": spot.theme_tags,
            "indoor": spot.indoor,
        }
        for spot in request.spots
    ]
    return (
        "제주 여행 일정을 한국어로 작성하세요. 제공된 관광지 목록에 있는 ID만 사용하고 "
        "관광지를 새로 만들지 마세요. 요청 일수마다 장소를 최대 3곳 넣고, 하루 내 시간은 "
        "오전, 점심, 오후 순으로 배치하세요. "
        f"이 서비스의 주제는 제주 술 · 특산품입니다. theme_tags 에 '{THEME_LOCAL}' 가 있는 장소를 "
        "하루에 1곳씩 우선 넣고(가능하면 점심), 나머지는 여행 요청에 맞게 고르세요. JSON 객체만 반환하세요. 형식: "
        '{"answer":"요약","itinerary":[{"day":1,"items":'
        '[{"spot_id":1,"time":"오전","reason":"추천 이유"}]}]}\n'
        f"일수: {request.request.days}\n"
        f"동행: {request.request.companions or '미정'}\n"
        f"시작 날짜: {request.request.start_date or '미정'}\n"
        f"여행 요청: {request.request.message}\n"
        f"관광지 목록: {json.dumps(spots, ensure_ascii=False)}"
    )


def _strip_code_fence(text: str) -> str:
    cleaned = text.strip()
    if cleaned.startswith("```"):
        cleaned = cleaned.removeprefix("```json").removeprefix("```").strip()
        if cleaned.endswith("```"):
            cleaned = cleaned[:-3].strip()
    return cleaned


def _validated_ai_response(request: PlanningInput, generated: Any) -> PlanResponse | None:
    if not isinstance(generated, dict):
        return None
    generated_days = generated.get("itinerary")
    if not isinstance(generated_days, list):
        return None

    stops_by_day: list[list[PlannedStop]] = [[] for _ in range(request.request.days)]
    allowed_ids = {spot.id for spot in request.spots}
    for generated_day in generated_days:
        if not isinstance(generated_day, dict):
            continue
        day_number = generated_day.get("day")
        if type(day_number) is not int or not 1 <= day_number <= request.request.days:
            continue
        generated_items = generated_day.get("items")
        if not isinstance(generated_items, list):
            continue
        for item in generated_items:
            if len(stops_by_day[day_number - 1]) >= 3:
                break
            if not isinstance(item, dict):
                continue
            spot_id = item.get("spot_id")
            if type(spot_id) is not int or spot_id not in allowed_ids:
                continue
            time = item.get("time")
            reason = item.get("reason")
            stops_by_day[day_number - 1].append(
                PlannedStop(
                    spot_id=spot_id,
                    time=time if time in _TIMES else _TIMES[len(stops_by_day[day_number - 1])],
                    reason=reason.strip()[:240] if isinstance(reason, str) and reason.strip() else "요청 조건에 맞는 장소예요.",
                )
            )

    if not any(stops_by_day):
        return None
    answer = generated.get("answer")
    if not isinstance(answer, str) or not answer.strip():
        return None

    try:
        return build_response(
            request,
            mode="ai",
            answer=answer.strip()[:500],
            stops_by_day=stops_by_day,
        )
    except ValidationError:
        logger.warning("Gemini 일정 응답 형식이 맞지 않아 규칙 추천으로 전환합니다")
        return None
