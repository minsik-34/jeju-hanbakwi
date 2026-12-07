"""저장한 일정. 사용자 ID 는 늘 로그인 토큰에서 꺼낸 값만 받습니다(routers/me.py).

화면이 보낸 일정을 그대로 믿지 않고, DB 에 있는 관광지 · 양조장만 남기며 이름도 DB 의 이름으로 바꿉니다.
(AGENTS.md: 일정에는 DB 에 있는 관광지만 넣습니다)
"""

from schemas import SaveTripRequest

MAX_TRIPS_PER_USER = 50


class TooManyTrips(Exception):
    """한 사람이 저장할 수 있는 개수를 넘었을 때."""


class EmptyTrip(Exception):
    """DB 에 있는 곳이 하나도 남지 않았을 때."""


class TripNotFound(Exception):
    """없거나 남의 일정일 때. 남의 것이 있는지도 알려 주지 않으려고 같은 오류를 씁니다."""


def clean_itinerary(repo, body: SaveTripRequest) -> list[dict]:
    breweries = {b["id"]: b for b in repo.list_local_breweries()}
    days = []
    for day in body.itinerary:
        items = []
        for item in day.items:
            if item.kind == "brewery":
                place = breweries.get(item.brewery_id or "")
                name = place.get("name") if place else None
            else:
                place = repo.get_spot(item.spot_id) if item.spot_id is not None else None
                name = place.get("title") if place else None
            if not name:
                continue
            items.append(item.model_dump(mode="json") | {"title": name})
        if items:
            days.append(day.model_dump(mode="json") | {"items": items})
    return days


def save_trip(repo, user_id: str, body: SaveTripRequest) -> dict:
    if repo.count_trips(user_id) >= MAX_TRIPS_PER_USER:
        raise TooManyTrips
    days = clean_itinerary(repo, body)
    if not days:
        raise EmptyTrip
    return repo.add_trip(user_id, body.title, days)


def list_trips(repo, user_id: str) -> list[dict]:
    return repo.list_trips(user_id)


def delete_trip(repo, user_id: str, trip_id: int) -> None:
    if not repo.delete_trip(user_id, trip_id):
        raise TripNotFound
