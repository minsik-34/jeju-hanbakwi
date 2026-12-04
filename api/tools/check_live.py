"""실행 중인 API와 DB, 날씨·사진 연결을 확인합니다.

api 폴더에서 `python -m tools.check_live` 로 실행합니다.
"""

import sys
import argparse

import httpx


def main() -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(description="켜져 있는 API 연결 확인")
    parser.add_argument("--api", default="http://localhost:8000", help="API 서버 주소")
    args = parser.parse_args()
    failures = []

    def check(name: str, ok: bool, detail: str = "") -> None:
        print(f"  {'✅' if ok else '❌'} {name}{' — ' + detail if detail else ''}")
        if not ok:
            failures.append(name)

    try:
        with httpx.Client(base_url=args.api.rstrip("/"), timeout=15, follow_redirects=True) as client:
            health = client.get("/health")
            check("서버 /health", health.status_code == 200 and health.json().get("status") == "ok")

            status = client.get("/status")
            state = status.json() if status.status_code == 200 else {}
            check(
                "DB /status",
                status.status_code == 200 and state.get("database") == "ok" and (state.get("spots") or 0) > 0,
                f"DB {state.get('database')}, 관광지 {state.get('spots')}곳, 사진 {state.get('photos')}장",
            )

            all_spots = []
            total = 0
            page = 1
            while page <= 20:
                response = client.get("/spots", params={"page": page, "size": 50})
                if response.status_code != 200:
                    break
                body = response.json()
                all_spots.extend(body["items"])
                total = body["total"]
                if len(all_spots) >= total:
                    break
                page += 1
            check("관광지 목록", len(all_spots) == total and total >= 68, f"{len(all_spots)}/{total}곳")

            photo_spots = [spot for spot in all_spots if spot.get("image_url")]
            photos_ok = bool(photo_spots)
            for spot in photo_spots:
                photo = client.get(spot["image_url"])
                if photo.status_code != 200 or not photo.headers.get("content-type", "").startswith("image/"):
                    photos_ok = False
                    break
            check("실제 관광지 사진", photos_ok, f"{len(photo_spots)}장 주소 확인")

            weather = client.get("/weather")
            weather_body = weather.json() if weather.status_code == 200 else {}
            areas = weather_body.get("areas", [])
            check(
                "제주 날씨",
                weather.status_code == 200 and len(areas) == 2 and all(len(area.get("days", [])) == 4 for area in areas),
                f"응답 {weather.status_code}",
            )
    except httpx.HTTPError as error:
        check("API 연결", False, str(error))

    print(f"\n결과: {len(failures)}개 실패")
    return 1 if failures else 0


if __name__ == "__main__":
    raise SystemExit(main())
