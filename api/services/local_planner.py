"""일정에 내 주제(제주 술 · 특산품)를 더하는 작성기.

다른 작성기(AI · 규칙)가 짠 일정을 받아 양조장 · 시장을 한 곳씩 더합니다.
그래서 AI 가 실패해 규칙 추천으로 넘어가도 술 · 특산품은 똑같이 들어갑니다.
더하는 곳도 DB 에 있는 양조장 · 관광지만 씁니다.
"""

from schemas import Brewery, ItineraryItem, PlanResponse, Spot
from services.plan_common import Planner, PlanningInput

_TIME_ORDER = ("오전", "점심", "오후", "저녁")


class LocalExtrasPlanner:
    def __init__(self, inner: Planner):
        self.inner = inner
        self.name = inner.name

    def plan(self, request: PlanningInput) -> PlanResponse | None:
        result = self.inner.plan(request)
        if result is None:
            return None
        include = request.request.include
        added = []
        if "season" in include and add_market(result, request):
            added.append("제철 특산품을 맛볼 시장")
        if "brewery" in include and add_brewery(result, request):
            added.append("양조장")
        if added:
            result.answer = f"{result.answer} {' · '.join(added)}도 넣었어요."[:500]
        return result


def nearest_brewery(breweries: list[Brewery], spots: list[Spot]) -> Brewery | None:
    """그날 장소들의 가운데와 가장 가까운 양조장. 위치 없는 양조장은 뺍니다. 장소가 없으면 첫 양조장."""
    located = [b for b in breweries if b.lat is not None and b.lng is not None]
    if not located:
        return None
    points = [(s.lat, s.lng) for s in spots if s.lat is not None and s.lng is not None]
    if not points:
        return located[0]
    lat = sum(p[0] for p in points) / len(points)
    lng = sum(p[1] for p in points) / len(points)
    # 제주 안의 짧은 거리라 위도 · 경도 차이의 제곱합으로 충분히 가릴 수 있습니다.
    return min(located, key=lambda b: (b.lat - lat) ** 2 + (b.lng - lng) ** 2)


def add_brewery(result: PlanResponse, request: PlanningInput) -> bool:
    """마지막 날 오후에 가까운 양조장 1곳을 넣습니다."""
    if not result.itinerary:
        return False
    day = result.itinerary[-1]
    sources = {s.id: s for s in result.sources}
    day_spots = [sources[i.spot_id] for i in day.items if i.spot_id in sources]
    brewery = nearest_brewery(request.breweries, day_spots)
    if brewery is None:
        return False
    drinks = ", ".join(brewery.drinks) or "제주 술"
    _insert(
        day.items,
        ItineraryItem(
            time="오후",
            kind="brewery",
            brewery_id=brewery.id,
            title=brewery.name,
            reason=f"{drinks}을(를) 빚는 곳이에요. 방문 · 시음 여부는 가기 전에 확인하고, 마신 날에는 운전하지 마세요.",
        ),
    )
    return True


def add_market(result: PlanResponse, request: PlanningInput) -> bool:
    """테마가 '시장'인 관광지를 첫날 저녁에 넣습니다. 이미 일정에 있으면 추천 이유만 바꿉니다."""
    if not result.itinerary:
        return False
    names = [p.name for p in request.products if request.month in p.months][:3]
    reason = (
        f"{request.month}월 제철 특산품({', '.join(names)})을 맛보고 살 수 있는 시장이에요."
        if names
        else "제주 특산품을 둘러보고 맛보기 좋은 시장이에요."
    )
    sources = {s.id: s for s in result.sources}
    for day in result.itinerary:
        for item in day.items:
            spot = sources.get(item.spot_id)
            if spot and "시장" in spot.theme_tags:
                item.reason = reason
                return True

    market = next((s for s in request.spots if "시장" in s.theme_tags), None)
    if market is None:
        return False
    _insert(
        result.itinerary[0].items,
        ItineraryItem(time="저녁", kind="spot", spot_id=market.id, title=market.title, reason=reason),
    )
    result.sources.append(market)
    return True


def _insert(items: list[ItineraryItem], new: ItineraryItem) -> None:
    """시간 순서(오전 → 저녁)를 지키며 같은 시간대의 맨 뒤에 넣습니다."""
    order = _TIME_ORDER.index(new.time)
    at = next((i for i, item in enumerate(items) if _TIME_ORDER.index(item.time) > order), len(items))
    items.insert(at, new)
