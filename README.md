# 제주 한 모금 — 제주 술 · 특산품 길잡이

제주 전통주와 제철 특산품, 양조장을 찾아보고 **AI 에게 술과 특산품을 물어볼 수 있는** 제주 여행 서비스입니다.
강사 샘플([lsy3709/jeju-hanbakwi](https://github.com/lsy3709/jeju-hanbakwi))의 2일차(`step-2`) 위에 **내 주제(제주 술 · 특산품)** 를 더해 만들었습니다.

```
[web  Next.js] ─┐                     ┌─ Supabase (PostgreSQL · 구글 로그인)
                ├─→ [api  FastAPI] ───┼─ Gemini (AI 일정 · 술·특산품 상담)
[app  Flutter] ─┘                     └─ Open-Meteo (날씨)
```

| 폴더 | 내용 |
|---|---|
| `web/` | 웹 화면 (Next.js, Tailwind) |
| `app/` | 앱 화면 (Flutter — 안드로이드 · 크롬) |
| `api/` | 서버 (FastAPI) · 테스트 |
| `supabase/` | DB 표 정의(`migrations/`)와 샘플 자료(`seed_*.sql`) |
| `portfolio/` | 포트폴리오 PPT · 소개 영상 · QR 코드 |
| `docs/` | 문서 (아래 "문서" 표) |
| `dev/` | Docker 로 띄우는 로컬 연습용 DB |

## 목차

1. [제출물 — 포트폴리오 · 영상 · 배포 주소](#제출물--포트폴리오--영상--배포-주소)
2. [화면](#화면)
3. [주요 기능](#주요-기능)
4. [쓴 기술](#쓴-기술)
5. [내가 한 일](#내가-한-일)
6. [막혔던 것과 해결한 방법](#막혔던-것과-해결한-방법)
7. [다시 실행하기 (튜토리얼)](#다시-실행하기-튜토리얼)
8. [문서](#문서)
9. [지키는 규칙](#지키는-규칙)

## 제출물 — 포트폴리오 · 영상 · 배포 주소

파일은 [portfolio/](portfolio/README.md) 폴더에 둡니다.

| 번호 | 무엇 | 어디 |
|---|---|---|
| 1 | 포트폴리오 PPT | [portfolio/jeju_portfolio.pptx](portfolio/jeju_portfolio.pptx) (17장, 받아서 PowerPoint 로 열기) |
| 2 | 기능 소개 영상 | [portfolio/jeju_intro.mp4](portfolio/jeju_intro.mp4) (4분 3초, 한국어 내레이션 · 자막) · 발표용 짧은 판 [portfolio/jeju_intro_short.mp4](portfolio/jeju_intro_short.mp4) (2분 40초) |
| 3 | Vercel 배포 주소 | 웹 <https://my-jeju-web.vercel.app> · 서버 <https://my-jeju-api.vercel.app/health> (운영은 주소 문서 /docs 를 숨김) |
| 4 | 웹 주소 QR 코드 | [portfolio/qr_web.png](portfolio/qr_web.png) |

<img src="portfolio/qr_web.png" alt="웹으로 가는 QR 코드" width="180">

> 웹 · 서버 모두 운영 중입니다. 구글 로그인 → 찜 · 일정 저장까지 운영 주소에서 확인했습니다. 무엇을 확인했고 무엇이 남았는지는 [체크리스트](docs/CHECKLIST.md)에 있습니다.

## 화면

| 홈 | 술 · 특산품 | 저장한 일정 |
|---|---|---|
| ![홈 — 날씨 · 테마 · 지금 가기 좋은 곳](docs/images/screen_home.jpg) | ![술 · 특산품 — 제철 달력](docs/images/screen_local.jpg) | ![저장한 일정 — AI 플래너 결과를 담아 둔 화면](docs/images/screen_trips.jpg) |

기능을 실제로 조작하는 모습은 [소개 영상](portfolio/jeju_intro.mp4)에 있습니다.

## 주요 기능

| 화면 | 하는 일 |
|---|---|
| 홈 | 날씨, 테마, 지금 가기 좋은 곳, 이번 달 꽃과 제철 특산품 |
| 탐색 · 상세 | 관광지 검색 · 필터 · 지도, 사진과 출처 |
| AI 플래너 | 원하는 여행을 적으면 DB 에 있는 장소로만 1~3일 일정을 만듦 |
| **술 · 특산품** | 제주 전통주 6가지, 제철 특산품 20가지(달별), 양조장 6곳 |
| **주제 상담** | 등록 자료만 근거로 술 비교 · 음식 페어링 · 제철 특산품을 AI 가 안내. Google 로그인 후 무료 3회, 그 뒤에는 개인 Gemini 키 |
| **찜 · 후기 · 일정 저장** | 관광지를 ♡ 로 모아 그 안에서만 일정 짜기, 별점 · 한 줄 후기, 플래너 결과를 "내 일정"에 저장 |
| **4개 언어 · 회원 탈퇴** | 한국어 · English · 日本語 · 中文(웹 · 앱), 처리방침 화면에서 내 자료와 계정을 바로 지우기 |

## 쓴 기술

| 부분 | 기술 | 고른 까닭 |
|---|---|---|
| 웹 | Next.js 16 · React 19 · Tailwind CSS 4 · TypeScript | 화면과 배포(Vercel)가 한곳에서 이어짐 |
| 앱 | Flutter (Dart) | 안드로이드 · 크롬을 코드 하나로 |
| 서버 | FastAPI (Python) · pytest | 주소마다 입력 검사가 쉽고 테스트가 빠름 |
| DB · 로그인 | Supabase (PostgreSQL, 구글 로그인) | 무료 등급, 행 단위 보안(RLS) |
| AI | Google Gemini | 일정 추천과 술 · 특산품 상담. 답은 DB 자료 안에서만 쓰도록 묶음 |
| 날씨 | Open-Meteo | 키 없이 쓰는 무료 날씨 |
| 배포 | Vercel (웹 · 서버) | 깃 푸시와 같은 흐름으로 올림 |
| 테스트 | pytest 170 · vitest 161 · flutter test 175 | 기능마다 테스트를 더한 뒤 커밋 |

## 내가 한 일

강사 샘플의 2일차(관광지 · 홈 · 탐색 · 플래너) 위에서 아래를 **정하고, 만들고, 확인했습니다.** 코드는 AI 코딩 도구(Claude Code)와 함께 썼고, 무엇을 만들지 · 화면이 맞는지 · 테스트가 통과하는지는 직접 보고 정했습니다.

- **주제 정하기:** 제주 전통주 · 제철 특산품 · 양조장을 여행과 묶는 "술 · 특산품" 화면 (제철 달력, 어울리는 술, 양조장 지도, 예산별 선물 고르기)
- **AI 상담:** 등록 자료만 근거로 답하는 주제 상담, 개인정보 동의 → 무료 3회 → 개인 키 순서
- **로그인 기능:** 관광지 찜과 찜한 곳으로 일정 짜기, 상세 후기, 일정 저장, 회원 탈퇴
- **4개 언어:** 문구를 사전 한곳에 모아 웹 · 앱 모두 한국어 · 영어 · 일본어 · 중국어
- **보안 점검:** OWASP Top 10 기준 — 내 자료는 내 `user_id` 로만, AI 일정 요청 횟수 제한, 운영 API 문서 숨기기, 의존성 버전 고정
- **배포와 기록:** Vercel 운영 배포, 확인한 것은 ✅ · 못 한 것은 ⏳ 와 이유를 [체크리스트](docs/CHECKLIST.md)에 남김

## 막혔던 것과 해결한 방법

| 막힌 것 | 해결 |
|---|---|
| AI 가 DB 에 없는 장소를 지어내 일정에 넣음 | 서버에서 DB 에 있는 관광지 · 양조장만 남기고 나머지는 버림. 일정을 저장할 때도 한 번 더 거름 |
| 로컬에서는 구글 로그인 뒤 localhost 로 돌아오지 않아 로그인 화면을 시험할 수 없음 | Docker 로 로컬 DB 와 "로그인 흉내" 토큰을 띄워 서버 주소를 확인하고, 화면은 배포 뒤 운영 주소에서 확인. 그 전까지는 체크리스트에 ⏳ 로 남김 |
| 운영 사이트에서 로그인하면 localhost 로 가 버림 | Supabase 의 Site URL 이 localhost 로 되어 있었음. 운영 주소로 바꾸고, 돌아올 주소 허용 목록에 `https://my-jeju-web.vercel.app/**` 를 더함 |
| 로그인 없이 부를 수 있는 AI 일정 주소가 남용될 수 있음 | IP 마다 1분 5번 · 1시간 30번까지만 받고 넘으면 429 로 거절 |
| 휴대폰에서 머리글 버튼이 늘어나 로고 · 로그아웃 글자가 꺾임 | 폭 320 ~ 1280 에서 넘침을 재 가며, 좁은 폭에서는 버튼을 아이콘만(이름은 aria-label) 보이게 바꿈 |

## 다시 실행하기 (튜토리얼)

오랜만에 이 프로젝트를 다시 열었을 때 이 순서대로 하면 됩니다.

**빠른 명령** — 저장소 폴더의 PowerShell 에서:

| 하는 일 | 명령 |
|---|---|
| 처음 한 번 설치 (api · web · 설정 파일 틀) | `powershell -ExecutionPolicy Bypass -File scripts\setup.ps1` |
| 서버(8000) + 웹(3000) 켜기 | `powershell -ExecutionPolicy Bypass -File scripts\start.ps1` |
| 끄기 | `powershell -ExecutionPolicy Bypass -File scripts\stop.ps1` |
| 로컬 Docker DB 까지 함께 켜기 · 끄기 | 위 명령 뒤에 `-LocalDb` |

`start.ps1` 은 서버와 웹을 각각 새 창으로 엽니다. 이미 켜져 있으면 다시 켜지 않습니다. 아래 0~6은 같은 일을 손으로 하는 방법입니다.

### 0. 준비물 (처음 한 번)

| 도구 | 확인 명령 |
|---|---|
| Git | `git --version` |
| Node.js 22 이상 | `node -v` |
| Python 3.12 이상 | `python --version` |
| Flutter (앱을 켤 때만) | `flutter --version` |
| Docker Desktop (로컬 DB 로 연습할 때만) | `docker --version` |

폴더는 `C:\work\jeju\jeju-hanbakwi` 처럼 **영문 경로**에 둡니다.

```powershell
git clone https://github.com/minsik-34/jeju-hanbakwi.git
cd jeju-hanbakwi
git checkout my-jeju
```

### 1. 설정 파일 만들기 (처음 한 번)

비밀 값이 들어가는 파일은 git 에 올라가지 않으므로 새로 받은 컴퓨터에서는 다시 만들어야 합니다.

| 파일 | 만드는 법 | 채울 값 |
|---|---|---|
| `api/.env` | `api/.env.example` 을 복사 | `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`, `GEMINI_API_KEY` |
| `web/.env.local` | `web/.env.local.example` 을 복사 | `NEXT_PUBLIC_API_URL=http://localhost:8000`, Supabase 공개 URL · 공개 키 |
| `app/env.json` | `app/env.example.json` 을 복사 | `API_URL`(에뮬레이터는 `http://10.0.2.2:8000`), Supabase 공개 URL · 공개 키 |

Supabase 값은 대시보드 > Project Settings > API Keys 에 있습니다. **서버 비밀 키는 `api/.env` 에만** 넣습니다.

### 2. DB 준비

두 가지 중 하나를 고릅니다.

- **진짜 Supabase:** 대시보드 > SQL Editor 에서 [`supabase/migrations/`](supabase/migrations) 의 SQL 을 번호 순서대로(001 → 006) 실행하고, 이어서 [`seed_step2.sql`](supabase/seed_step2.sql) · [`seed_local_topic.sql`](supabase/seed_local_topic.sql) 을 실행합니다. 이미 넣었다면 건너뜁니다.
- **로컬 연습용 DB(Docker):** `docker compose -f dev/docker-compose.yml up -d` — 처음 만들 때 표와 샘플 자료가 자동으로 들어갑니다. 이때 `api/.env` 는 `SUPABASE_URL=http://localhost:54321` 과 로컬 키 `SUPABASE_SERVICE_ROLE_KEY=local.dev.key` 를 씁니다(`dev/docker-compose.yml` 맨 위 주석 참고).

### 3. 서버 (api) — 처음 한 번 설치

```powershell
cd api
python -m venv .venv
.venv\Scripts\python.exe -m pip install -r requirements-dev.txt
.venv\Scripts\python.exe -m pytest -q
.venv\Scripts\python.exe -m uvicorn main:app --reload
```

`http://localhost:8000/docs` 에서 주소를 직접 눌러 볼 수 있습니다.

### 4. 웹 (web) — 처음 한 번 설치

```powershell
cd web
npm install
npm run dev
```

`http://localhost:3000`

### 5. 앱 (app, Flutter)

서버(3번)를 먼저 켜 둡니다.

```powershell
cd app
flutter pub get
flutter emulators --launch Medium_Phone_API_37.0          # 에뮬레이터 이름은 flutter emulators 로 확인
flutter run --dart-define-from-file=env.json              # 안드로이드 에뮬레이터
flutter run -d chrome --dart-define-from-file=env.json    # 크롬
```

자세한 것은 [app/README.md](app/README.md).

### 6. 고친 뒤 검사

| 대상 | 명령 |
|---|---|
| 서버 | `cd api` → `.venv\Scripts\python.exe -m pytest -q` |
| 웹 | `cd web` → `npm run lint` · `npx tsc --noEmit` · `npm test` · `npm run build` |
| 앱 | `cd app` → `flutter analyze` · `flutter test` |

VS Code 에서는 `Ctrl+Shift+P` → `Tasks: Run Task` 의 "서버 + 웹 함께 실행", "검사: …" 작업으로도 할 수 있습니다.

### 막힐 때

| 증상 | 볼 곳 |
|---|---|
| 웹에 자료가 안 나옴 | 서버(8000)가 켜져 있는지, `web/.env.local` 의 `NEXT_PUBLIC_API_URL` |
| 서버가 500 · DB 오류 | `api/.env` 의 `SUPABASE_URL` · `SUPABASE_SERVICE_ROLE_KEY`, DB 에 SQL 을 넣었는지 |
| 상담이 "로그인 설정이 없어요" | 웹 · 앱 설정 파일의 Supabase 공개 URL · 공개 키 |
| "Google로 로그인" 이 400 | Supabase > Authentication > Providers 에서 Google 을 켰는지 |
| 앱이 서버에 못 붙음 | 에뮬레이터는 `localhost` 대신 `10.0.2.2` |

## 문서

| 문서 | 내용 |
|---|---|
| [구조와 설계](docs/architecture.md) | 층 나누기, 자료가 흐르는 길, 테스트 전략 |
| [API 명세](docs/api.md) | 서버 주소와 응답 모양 (웹·앱이 함께 쓰는 약속) |
| [화면·디자인 기준](docs/design.md) | 디자인 토큰, 화면 구성 |
| [배포 안내](docs/deploy.md) | Supabase + Vercel 무료 등급에 올리는 순서 |
| [앱 스토어 배포](docs/store-deploy.md) | Google Play · App Store 조건, 비용, 업로드 키 · `.aab` 만들기 |
| [운영과 수정](docs/operations.md) | 올린 뒤 살펴보기, 데이터 바꾸기 |
| [일차별 브랜치](docs/steps.md) | 강사 저장소의 `step-1` ~ `step-7` |
| [개인정보 처리방침](docs/privacy-policy.md) · [수집·이용 동의서](docs/privacy-consent.md) | 가입(첫 Google 로그인) 때 받는 동의와 절차 |
| [체크리스트](docs/CHECKLIST.md) | 무엇을 확인했고 무엇이 남았는지 |
| [사진 출처](docs/photo-credits.md) | 샘플 사진의 저작자와 라이선스 |

## 지키는 규칙

1. 화면(web · app)은 DB 를 직접 부르지 않고 **반드시 서버(api)를 거칩니다.** Supabase 는 화면에서 구글 로그인에만 씁니다.
2. **비밀 키는 `api/.env` 에만** 둡니다. `.env`, `.env.local`, `env.json` 은 git 에 올라가지 않습니다.
3. 더 자세한 규칙은 [AGENTS.md](AGENTS.md).

## 쓰는 외부 서비스 (모두 무료 등급)

Supabase · Vercel · Google Gemini · Open-Meteo
