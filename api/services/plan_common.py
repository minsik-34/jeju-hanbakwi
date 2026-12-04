"""일정 작성기가 공유하는 입력·출력 모양과 DB 관광지 검증 도구."""

import datetime as dt
from dataclasses import dataclass, field
from typing import Protocol

from schemas import Brewery, ItineraryDay, ItineraryItem, PlanRequest, PlanResponse, Product, Spot


@dataclass(frozen=True)
class PlanningInput:
    request: PlanRequest
    spots: list[Spot]
    # 술 · 특산품을 일정에 넣을 때만 채웁니다(include 가 비면 빈 목록).
    breweries: list[Brewery] = field(default_factory=list)
    products: list[Product] = field(default_factory=list)
    month: int | None = None  # 제철을 볼 달


@dataclass(frozen=True)
class PlannedStop:
    spot_id: int
    time: str
    reason: str


class Planner(Protocol):
    name: str

    def plan(self, request: PlanningInput) -> PlanResponse | None: ...


def build_response(
    request: PlanningInput,
    *,
    mode: str,
    answer: str,
    stops_by_day: list[list[PlannedStop]],
) -> PlanResponse:
    """작성기가 고른 ID만 DB 관광지와 연결해 최종 응답을 만듭니다."""
    spots_by_id = {spot.id: spot for spot in request.spots}
    sources: dict[int, Spot] = {}
    itinerary: list[ItineraryDay] = []
    seen: set[int] = set()

    for day_index in range(request.request.days):
        stops = stops_by_day[day_index] if day_index < len(stops_by_day) else []
        items = []
        for stop in stops:
            spot = spots_by_id.get(stop.spot_id)
            if spot is None or stop.spot_id in seen:
                continue
            seen.add(stop.spot_id)
            sources[spot.id] = spot
            items.append(
                ItineraryItem(
                    time=stop.time,
                    spot_id=spot.id,
                    title=spot.title,
                    reason=stop.reason,
                )
            )

        day_date = (
            request.request.start_date + dt.timedelta(days=day_index)
            if request.request.start_date
            else None
        )
        itinerary.append(
            ItineraryDay(day=day_index + 1, date=day_date, weather=None, items=items)
        )

    return PlanResponse(
        mode=mode,
        answer=answer,
        itinerary=itinerary,
        sources=list(sources.values()),
    )
