# 제주 한 바퀴 — 앱 (Flutter)

웹(`web/`)의 화면을 앱으로 옮겼습니다. 탭 5개: **홈 · 탐색 · AI 플래너 · 주제 상담 · 술·특산품**, 그리고 관광지 상세.
데이터는 모두 서버(`api/`)에서 받습니다. 서버 주소와 응답 모양은 [docs/api.md](../docs/api.md) 와 같습니다.

Google 로그인은 Supabase 로 처리하고, 전통주·특산품 상담은 로그인한 사용자에게 서버 키 무료 3회와 개인 키 사용을 제공합니다.

## 실행 방법

서버를 먼저 켭니다(루트 README 의 "2. 서버").

```bash
flutter pub get
cp env.example.json env.json        # Windows PowerShell 은 copy 를 쓰세요
flutter run --dart-define-from-file=env.json                 # 안드로이드 에뮬레이터
flutter run -d chrome --dart-define-from-file=env.json       # 크롬
```

## 설정 값 (`env.json`)

- `API_URL`: 서버(FastAPI) 주소. 에뮬레이터는 `http://10.0.2.2:8000`. 같은 파일로 크롬을 켜면 저절로 `http://localhost:8000` 으로 바꿔 부릅니다(`lib/config.dart`). 비워 두어도 같은 규칙을 씁니다.
- `SUPABASE_URL`, `SUPABASE_ANON_KEY`: Supabase 로그인용 공개 설정입니다. `env.example.json` 에 값이름만 있으며, 실제 공개 키를 채운 `env.json` 은 커밋하지 않습니다.

## 검사 명령

```bash
flutter analyze   # 정적 분석
flutter test      # 단위·위젯 테스트
```

Flutter 3.50 이상에서는 `package:flutter/material.dart` 가 deprecated 라는 정보(info)가 파일마다 하나씩 나옵니다. SDK 가 바뀌어 생긴 표시이고, 오류 · 경고는 0건이어야 합니다.

## 웹과 앱의 짝

| 웹 (`web/src`) | 앱 (`app/lib`) |
|---|---|
| `app/page.tsx` (홈) | `screens/home_screen.dart` |
| `app/explore/page.tsx` | `screens/explore_screen.dart` + `controllers/explore_controller.dart` |
| `app/spots/[id]/page.tsx` | `screens/spot_detail_screen.dart` |
| `app/local/page.tsx` | `screens/local_screen.dart` + `controllers/local_controller.dart` |
| `components/Header.tsx` (메뉴) | `screens/home_shell.dart` (하단 탭, 넓은 화면은 왼쪽 메뉴) |
| `hooks/useApi.ts` | `controllers/loader.dart` (불러오는 중 · 오류 · 다시 시도) |
| `lib/api.ts` | `api/api_client.dart` — 서버를 부르는 **유일한 문** |
| `lib/types.ts` | `models/spot.dart` · `models/local.dart` |
| `lib/spots.ts` · `lib/local.ts` (순수 함수) | `spots.dart` · `local.dart` (같은 규칙, 같은 테스트 기대값) |
| `lib/brand.ts` · `globals.css` | `brand.dart` · `theme.dart` |
| `components/States.tsx` · `SpotCard.tsx` · `SpotImage.tsx` | `widgets/state_views.dart` · `spot_card.dart` · `spot_image.dart` |

웹은 고른 조건을 주소(`?q=&theme=`, `?month=&drink=`)에 두지만, 앱에는 주소가 없어서 컨트롤러가 들고 있습니다.
홈에서 탐색으로 조건을 넘길 때는 `app_scope.dart` 의 `ShellController.goExplore` 를 씁니다.

## 화면 하나의 흐름

`screens/*` 가 컨트롤러(또는 `Loader`)를 만들고 → 컨트롤러가 `api_client` 로 서버를 부르고 → `ListenableBuilder` 가 값이 바뀔 때마다 다시 그립니다.
술 · 특산품 화면은 세 부분(제철 · 전통주 · 양조장)을 따로 불러와서, 한 부분이 실패해도 나머지는 보이고 그 자리에서 다시 시도할 수 있습니다.

## 이걸 바꾸려면 어디를 고치나

| 바꾸고 싶은 것 | 고칠 곳 |
|---|---|
| 서비스 이름, 화면 문구 | `lib/brand.dart` |
| 브랜드 색, 모서리 둥글기 | `lib/theme.dart` (`AppColors`, `AppRadius`) — 값은 이 한 곳에서만 정의 |
| 테마 칩 목록 | `lib/spots.dart` 의 `themes` (서버 `constants.py` 의 THEMES 와 맞춤) |
| 하단 탭(이름 · 아이콘 · 순서) | `lib/screens/home_shell.dart` 의 `_tabs` 와 `app_scope.dart` 의 탭 번호 |
| 서버 주소 | `env.json` 의 `API_URL`. 읽는 곳은 `lib/config.dart` |
| 새 API 메서드 | ① `docs/api.md` ② `lib/models/` ③ `lib/api/api_client.dart` ④ 컨트롤러 ⑤ `test/api_client_test.dart` |
| 관광지 상세로 이동 | 어디서든 `SpotDetailScreen.open(context, spotId: ..., initial: ...)` |
