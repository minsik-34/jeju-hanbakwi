# API 명세 — 제주 한 모금

웹(Next.js)과 앱(Flutter)이 함께 쓰는 약속입니다. 서버(FastAPI)는 이 문서대로 응답합니다.

- 로컬 주소: `http://localhost:8000` (안드로이드 에뮬레이터에서는 `http://10.0.2.2:8000`)
- 직접 눌러 보기: `http://localhost:8000/docs` (로컬에서만. 운영 서버는 `/docs` · `/redoc` · `/openapi.json` 을 숨겨 `404`. 필요하면 환경 변수 `SHOW_API_DOCS=1`)
- 모든 응답은 JSON, 오류는 `{ "detail": "설명" }`
- 로그인이 필요한 주소는 `Authorization: Bearer <Supabase 액세스 토큰>` 헤더가 있어야 하고, 없거나 틀리면 `401`

## 자료 모양

### Spot (관광지)

```json
{
  "id": 1,
  "title": "성산일출봉",
  "category": "관광지",
  "area": "동부",
  "address": "제주특별자치도 서귀포시 성산읍 일출로 284-12",
  "lat": 33.4581,
  "lng": 126.9426,
  "image_url": null,
  "image_credit": null,
  "image_source_url": null,
  "overview": "긴 소개 글",
  "one_liner": "한 줄 소개",
  "theme_tags": ["오름", "바다", "사진"],
  "indoor": false
}
```

- `image_url` 은 `null` 일 수 있습니다(화면은 대체 그림을 보여 줍니다). 값이 있으면 항상 `http` 로 시작하는 완성된 주소입니다. 우리 서버에 있는 사진은 요청이 들어온 서버 주소가 앞에 붙어 옵니다(예: `http://localhost:8000/photos/S001.jpg`, 에뮬레이터에서는 `http://10.0.2.2:8000/photos/S001.jpg`).
- `image_credit` 은 사진의 저작자와 라이선스입니다(예: `"홍길동 · CC BY-SA 4.0"`). 값이 있으면 **상세 화면의 사진 아래에 반드시 보여 줍니다.** `image_source_url` 이 있으면 그 글자를 원본 쪽으로 가는 링크로 만듭니다. 둘 다 `null` 일 수 있습니다.
- `category`: 관광지 · 문화시설 · 축제 · 레포츠 · 쇼핑 · 음식점
- `area`: 제주시 · 서귀포시 · 동부 · 서부

### Itinerary (일정)

```json
[
  {
    "day": 1,
    "date": "2026-12-01",
    "weather": "비",
    "items": [
      { "time": "오전", "kind": "spot", "spot_id": 12, "brewery_id": null, "title": "아쿠아플라넷 제주", "reason": "비가 와도 즐길 수 있는 실내 코스" },
      { "time": "오후", "kind": "brewery", "spot_id": null, "brewery_id": "jeju-saemju", "title": "제주샘주", "reason": "오메기술을 빚는 곳이에요. ..." }
    ]
  }
]
```

- `time`: 오전 · 점심 · 오후 · 저녁
- `kind`: `spot`(관광지, `spot_id` 가 있음) 또는 `brewery`(양조장, `brewery_id` 가 있음 — `GET /local/breweries` 의 `id`). 예전에 저장한 일정에는 `kind` 가 없으니 없으면 `spot` 으로 봅니다.
- `date`, `weather` 는 `null` 일 수 있습니다.

## 주소 목록

| 방법 | 주소 | 로그인 | 설명 |
|---|---|---|---|
| GET | `/health` | - | `{ "status": "ok" }` |
| GET | `/status` | - | 무엇이 연결됐는지 (운영 확인용) |
| GET | `/meta` | - | 화면에서 쓰는 선택지 |
| GET | `/spots` | - | 관광지 목록 |
| GET | `/spots/{id}` | - | 관광지 한 곳 (없으면 404) |
| GET | `/spots/{id}/reviews` | - | 관광지 후기 목록 · 평균 별점 (커서) |
| GET | `/local/drinks` | - | 내 주제: 제주 전통주 목록 |
| GET | `/local/products` | - | 내 주제: 특산품 (`month` 로 제철 거르기) |
| GET | `/local/breweries` | - | 내 주제: 양조장 (`drink` 로 거르기) |
| GET | `/local/season` | - | 내 주제: 고른 달의 꽃과 제철 특산품 |
| GET | `/local/gift` | - | 내 주제: 선물 고르기 (제철 특산품 · 전통주 조합) |
| GET | `/weather` | - | 제주시·서귀포시 오늘부터 4일 날씨 |
| POST | `/agent/plan` | - | AI 일정 짜기 |
| POST | `/agent/chat` | 필요 | 제주 전통주·특산품 상담 (사용자별 무료 3회, 이후 개인 키) |
| GET | `/me` | 필요 | 로그인한 사용자 |
| DELETE | `/me` | 필요 | 회원 탈퇴 (계정과 내 자료 모두 지움) |
| GET | `/me/consent` | 필요 | 개인정보 수집·이용 동의 상태 (지금 버전에 동의했는지) |
| POST | `/me/consent` | 필요 | 개인정보 수집·이용 동의 기록 |
| DELETE | `/me/consent` | 필요 | 동의 철회 (저장한 상담 기록도 모두 지움) |
| GET | `/me/chats` | 필요 | 저장한 상담 기록 목록 |
| POST | `/me/chats` | 필요 | 상담 대화 저장 ("대화 저장"을 누를 때만) |
| GET | `/me/chats/{id}` | 필요 | 저장한 대화 열어 보기 |
| DELETE | `/me/chats/{id}` | 필요 | 저장한 대화 지우기 |
| GET | `/me/favorites` | 필요 | 찜한 관광지 목록 |
| POST | `/me/favorites` | 필요 | 찜 추가 |
| DELETE | `/me/favorites/{spot_id}` | 필요 | 찜 삭제 |
| GET | `/me/local-favorites` | 필요 | 찜한 술 · 특산품 목록 |
| POST | `/me/local-favorites` | 필요 | 술 · 특산품 찜 추가 |
| DELETE | `/me/local-favorites/{type}/{id}` | 필요 | 술 · 특산품 찜 삭제 |
| GET | `/me/reviews/{spot_id}` | 필요 | 이 관광지에 내가 쓴 후기 (없으면 404) |
| PUT | `/me/reviews/{spot_id}` | 필요 | 후기 쓰기 · 고치기 (관광지당 한 사람 한 개) |
| DELETE | `/me/reviews/{spot_id}` | 필요 | 내 후기 지우기 |
| GET | `/me/trips` | 필요 | 저장한 일정 목록 |
| POST | `/me/trips` | 필요 | 일정 저장 |
| DELETE | `/me/trips/{id}` | 필요 | 일정 삭제 |
| GET | `/admin/me` | 관리자 | 내가 관리자인지 확인 (관리자 화면이 열릴 때 부름) |
| GET | `/admin/{kind}` | 관리자 | 목록 · 검색 · 커서 (`kind` = `breweries` · `drinks` · `products` · `spots` · `users` · `reviews`) |
| POST | `/admin/{kind}` | 관리자 | 새로 만들기 (`breweries` · `drinks` · `products` 만) |
| PUT | `/admin/{kind}/{id}` | 관리자 | 고치기 (같은 세 가지만) |
| PUT | `/admin/{kind}/{id}/hidden` | 관리자 | 숨기기 · 다시 보이기 (`breweries` · `drinks` · `products` · `spots`) |
| PUT | `/admin/reviews/{id}/hidden` | 관리자 | 후기 숨기기 · 다시 보이기 |
| PUT | `/admin/spots/{id}/theme` | 관리자 | 관광지에 "술·특산품" 주제 태그 켜기 · 끄기 |
| PUT | `/admin/users/{id}/suspension` | 관리자 | 사용자 이용 정지 · 해제 |
| POST | `/admin/ai/plan` | 관리자 | 말로 시킨 일을 할 일 목록으로 바꿔 미리 보여 줌 (DB 안 바뀜) |
| POST | `/admin/ai/apply` | 관리자 | 확인한 할 일 목록을 다시 검사해 반영 |

### GET /status

배포한 뒤 문제가 생기면 가장 먼저 여는 주소입니다. 키 값은 나오지 않고 "있다/없다"만 나옵니다.

```json
{ "database": "ok", "spots": 69, "ai": "ai", "login": "on", "photos": 55 }
```

- `database`: `ok` 또는 `error`(DB 주소·키가 틀렸거나 테이블이 없음). `error` 면 `spots` 는 `null`.
- `spots`: 관광지 수. `0` 이면 데이터를 아직 넣지 않은 것.
- `ai`: `ai`(AI 키가 있어 AI 로 일정을 짬) 또는 `rule`(키가 없어 규칙으로만 짬).
- `login`: `on` 또는 `off`(Supabase 설정이 비어 있음).
- `photos`: 서버에 들어 있는 사진 수.

### GET /meta

```json
{
  "themes": ["바다", "오름", "숲", "폭포", "박물관", "체험", "카페", "시장", "역사", "아이와", "사진", "드라이브", "술·특산품"],
  "areas": ["제주시", "서귀포시", "동부", "서부"],
  "categories": ["관광지", "문화시설", "축제", "레포츠", "쇼핑", "음식점"]
}
```

### GET /spots

쿼리(모두 선택):

| 이름 | 예 | 뜻 |
|---|---|---|
| `q` | `폭포` | 이름·한 줄 소개에서 찾기 |
| `theme` | `바다` | 테마 태그 하나 |
| `area` | `동부` | 지역 |
| `category` | `관광지` | 분류 |
| `indoor` | `true` / `false` | 실내 / 실외 |
| `cursor` | `eyJsIjow...` | 이어 받을 자리. 앞 응답의 `next_cursor` 를 그대로 보냅니다(처음에는 비움) |
| `limit` | `20` | 한 번에 받을 개수(1~50, 기본 20) |

응답:

```json
{ "items": [ Spot, ... ], "total": 42, "next_cursor": "eyJsIjowLCJpIjo1fQ" }
```

- 커서 방식입니다. `next_cursor` 가 `null` 이면 끝입니다. 쪽 번호(`page`)는 없습니다. 받는 사이에 관광지가 추가 · 숨김되어도 겹치거나 빠지지 않습니다.
- `next_cursor` 는 속을 읽을 수 없는 글자로 다루고, 고쳐 쓰지 마세요. 잘못된 값이면 `422`.
- `total` 은 조건(`q` · `theme` ...)에 맞는 전체 개수입니다(커서와 상관없음).
- `q` 는 대소문자를 가리지 않습니다.
- 순서: 내 주제 테마(`술·특산품`)가 붙은 곳이 먼저, 그다음은 `id` 순서입니다.
- `theme`, `area`, `category` 는 `/meta` 의 값과 똑같이 써야 합니다. 여러 조건을 주면 모두 맞는 곳만 나옵니다.

### GET /weather

```json
{
  "rainy_today": true,
  "message": "오늘 제주는 비 소식이 있어요. 실내 코스를 추천해요.",
  "areas": [
    {
      "area": "제주시",
      "days": [
        { "date": "2026-12-01", "label": "비", "icon": "rain", "temp_min": 8.1, "temp_max": 12.4, "rain_prob": 80 }
      ]
    },
    { "area": "서귀포시", "days": [ ... ] }
  ]
}
```

- `icon`: `sun` · `cloud` · `rain` · `snow` · `fog`
- `days` 는 오늘부터 4일. 날씨 서비스가 응답하지 않으면 `503`.

### POST /agent/plan

요청:

```json
{ "message": "부모님과 2박 3일, 많이 걷지 않는 코스", "days": 2, "companions": "부모님", "start_date": "2026-12-01", "include": ["brewery", "season"] }
```

- `message` 필수(1~500자). `days` 1~3(기본 2). `companions`, `start_date` 는 선택.
- `spot_ids`(선택, 기본 `[]`, 최대 30개): 비어 있지 않으면 이 관광지들 안에서만 일정을 짭니다("찜한 곳으로 일정 짜기"). 공개 자료의 번호라 로그인은 필요 없고, 모두 없거나 숨겨진 관광지면 `404`. 고른 곳이 적으면 일정이 `days` 보다 짧아질 수 있습니다.
- `include`(선택, 기본 `[]`): 내 주제(술 · 특산품)를 일정에 넣습니다.
  - `brewery` — 양조장 들르기: 마지막 날 장소들과 가장 가까운 양조장 1곳을 `오후` 에 넣습니다(`kind: "brewery"`).
  - `season` — 제철 특산품 맛보기: 테마가 `시장` 인 관광지 1곳을 첫날 `저녁` 에 넣고(이미 있으면 그대로), 추천 이유에 그 달(`start_date` 의 달, 없으면 이번 달)의 제철 특산품을 적습니다.
  - 넣는 곳도 DB 에 있는 양조장 · 관광지만 씁니다.
- `include` 와 상관없이, 내 주제 테마(`술·특산품`)가 붙은 관광지를 **하루에 1곳씩** 먼저 넣습니다(있을 때만). 규칙 작성기는 그날 `점심` 자리를 주제 장소(시장 · 향토 음식 거리 등)로 채우고, AI 작성기에는 같은 내용을 요청합니다.

응답:

```json
{
  "mode": "ai",
  "answer": "짧은 설명 글",
  "itinerary": [ ... Itinerary ... ],
  "sources": [ Spot, ... ]
}
```

- `mode`: `ai`(AI 가 짠 일정) 또는 `rule`(AI 를 쓸 수 없을 때 규칙으로 짠 일정). 화면은 `rule` 일 때 "간단 추천" 표시를 붙입니다.
- `GEMINI_API_KEY` 가 없거나 AI 응답을 사용할 수 없으면 규칙 추천으로 이어집니다. 일정에는 DB 에 등록된 관광지만 사용합니다.
- `sources` 는 일정에 나온 관광지입니다. 일정의 `spot_id` 는 항상 `sources` 안에 있습니다.
- 하루 안의 항목은 오전 → 점심 → 오후 → 저녁 순으로 옵니다.
- 글에서 말한 관광지는 먼저 넣습니다(규칙 방식은 하루 3곳까지). 다 넣지 못하면 `answer` 에 넣지 못한 곳을 적어 줍니다.
- 로그인 없이 부를 수 있어 AI 비용을 지키려고 **한 IP 에서 1분에 5번, 1시간에 30번**까지만 받습니다. 넘으면 `429`(`detail` 에 안내 문구). 서버 메모리에 세므로 서버 인스턴스마다 따로 셉니다.

### POST /agent/chat

제주 전통주와 특산품에 관해 이어서 대화합니다. 로그인한 사용자는 서버 키로 3회 무료 상담을 할 수 있고, 그 뒤에는 본인의 Gemini 키를 요청 헤더에 넣어 계속 이용할 수 있습니다. 화면은 최근 대화와 새 질문을 보내고, 서버는 DB 의 전통주·특산품·양조장·계절 꽃 정보를 참고해 Gemini 답변을 돌려줍니다. 상담은 전통주 종류·맛·도수 비교, 등록된 음식 페어링 안내, 제철 특산품 추천, 등록된 양조장 정보 안내에 초점을 둡니다. 등록 자료에 없는 가격·운영 시간·판매·체험 여부는 추측하지 않습니다.

인증 헤더:

```http
Authorization: Bearer <Supabase 액세스 토큰>
```

요청 헤더(무료 3회 뒤 개인 키가 필요합니다):

```http
X-Gemini-Api-Key: <개인 Gemini API 키>
```

요청 본문:

```json
{
  "messages": [
    { "role": "user", "content": "오메기술과 고소리술은 어떻게 달라?" },
    { "role": "assistant", "content": "등록된 맛과 도수 정보를 비교해 볼게요." },
    { "role": "user", "content": "빙떡과 어울리는 술은?" }
  ]
}
```

- `messages` 는 1~10개, 각 `content` 는 공백이 아닌 1~500자입니다. 마지막 메시지는 `user` 여야 합니다.
- 성공 응답은 `{ "answer": "...", "free_remaining": 2, "used_personal_key": false }` 입니다.
- 로그인 토큰이 없거나 유효하지 않으면 `401`, 지금 버전의 개인정보 수집·이용에 동의하지 않았으면 `403`, 무료 사용을 다 썼고 개인 키가 없으면 `402`, 분당 10회를 넘으면 `429` 입니다.
- 개인 키는 HTTPS 요청 헤더로만 전달하고 저장하지 않습니다. 앱·웹도 키를 로컬 저장소에 보관하지 않습니다. 서버 키가 없거나 Gemini 호출이 실패하면 `503` 을 돌려줍니다.
- 학습용 자료 기반 상담이며 공식 안내가 아닙니다. 음주는 성인에게만 권하고, 과음과 음주 운전을 권하지 않습니다.
- 무료 3회에는 API 서버의 `GEMINI_API_KEY` 를 씁니다. 개인 키는 서버에서 저장하거나 로그로 남기지 않습니다.

### GET /me

```json
{ "id": "사용자 UUID", "email": "user@example.com" }
```

### DELETE /me — 회원 탈퇴

- `204` (본문 없음). 로그인 토큰의 사용자만 지웁니다(요청 본문 · 쿼리의 ID 는 받지 않음).
- 지우는 것: 찜(관광지 · 술 · 특산품), 저장한 일정, 저장한 상담 기록, 후기, 개인정보 동의 기록, 무료 상담 횟수, 이용 정지 기록, 그리고 Supabase 로그인 계정.
  표마다 먼저 지운 뒤 계정을 지웁니다(표들은 계정이 지워지면 함께 지워지도록 `on delete cascade` 로도 묶여 있음).
- 되돌릴 수 없습니다. 화면은 누르기 전에 꼭 한 번 더 묻습니다. 같은 구글 계정으로 다시 로그인하면 빈 새 계정으로 시작합니다.
- 계정 지우기에 실패하면 `503`(자료는 이미 지워졌을 수 있음 — 다시 시도하면 됩니다).

### 관리자 주소 `/admin/...`

- 로그인 토큰의 이메일이 서버 환경변수 `ADMIN_EMAILS`(쉼표로 구분, 대소문자 무시)에 있어야 합니다. 이메일 목록은 `api/.env` 에만 두고 코드·문서에 적지 않습니다.
- 토큰이 없거나 만료되면 `401`, 로그인했지만 관리자가 아니면 `403`, `ADMIN_EMAILS` 가 비어 있으면 모두 `403` 입니다.
- `GET /admin/me` → `{ "id": "사용자 UUID", "email": "admin@example.com", "admin": true }`
- 지우기는 없습니다. 잘못 올린 것은 **숨기기**로 공개 목록에서 뺍니다(`hidden`, 되돌릴 수 있음). 숨긴 것은 `/spots` · `/local/...` · AI 일정 · 상담에서 보이지 않습니다.
- 숨기기 칸은 `supabase/migrations/009_admin.sql` 로 만듭니다. 이 SQL 을 실행하기 전에는 숨기기 · 정지가 `503` 입니다.

#### GET /admin/{kind}

쿼리: `q`(이름 · 이메일 등에 포함, 대소문자 무시) · `hidden`(true/false, 사용자는 `suspended`) · `cursor` · `limit`(1~50, 기본 20). 응답은 `/spots` 와 같은 `{ "items": [...], "total": N, "next_cursor": "..." | null }` 이고, 숨긴 것도 `hidden: true` 로 함께 보입니다. 순서는 화면 순서(`sort_order`, 관광지는 id, 사용자는 가입 순)이고 잘못된 `cursor` 는 `422` 입니다.

사용자 항목: `{ "id", "email", "created_at", "last_sign_in_at", "suspended", "suspended_reason" }`

#### 만들기 · 고치기 (`POST` 는 `201`, `PUT` 은 전체 바꿈)

- 양조장: `{ name, area("제주시"|"서귀포시"), town, lat, lng, drinks[], note }` — `lat`·`lng` 는 둘 다 넣거나 둘 다 비우고, 제주 안(위도 33.0~33.6, 경도 126.1~127.0)이어야 합니다. `drinks` 는 등록된 술 이름이어야 합니다.
- 술: `{ name, kind, strength, story, taste, pairing[] }`
- 특산품: `{ name, kind, area, months[1~12], note, image_url, image_credit, image_source_url }` — `image_url` 이 있으면 `http` 로 시작하고 출처(`image_credit`)도 있어야 합니다.
- 이름 · 종류가 비면 `422`, 없는 `id` 는 `404`. `id` 는 서버가 정합니다.

#### 말로 시키기 `/admin/ai/...` (양조장 · 술 · 특산품만)

관리자가 "서귀포 한라봉 추가하고 제철은 12~2월로 해줘"처럼 쓰면 서버가 Gemini(`GEMINI_API_KEY`)로 **할 일 목록**을 만들어 **미리 보여 주고**, 관리자가 확인한 뒤에만 반영합니다. 관광지 태그 · 사용자 정지 · 지우기는 AI 에게 시킬 수 없습니다.

- `POST /admin/ai/plan` 본문 `{ "text": "..." }`(1~1000자) → `{ "message": "AI 의 한 줄 설명", "actions": [Action, ...] }` 이고 **DB 는 바뀌지 않습니다.**
- `POST /admin/ai/apply` 본문 `{ "actions": [Action, ...] }` → `{ "results": [{ "ok": true|false, "message": "...", "item": {...} | null }, ...] }`. 서버가 모든 할 일을 **다시 확인**하고, 규칙에 맞는 것만 반영합니다(보낸 값을 믿지 않음). 하나가 실패해도 나머지는 반영하며 실패 이유는 `message` 에 있습니다.
- `Action`: `{ "op": "create"|"update"|"hide"|"unhide", "kind": "breweries"|"drinks"|"products", "id": "고칠 · 숨길 항목의 id(create 는 null)", "data": { ...칸들 }, "reason": "왜 이렇게 하는지", "problem": null | "적용할 수 없는 이유" }`
- `update` 의 `data` 는 바꿀 칸만 적어도 되고, 서버가 지금 값과 합쳐 확인합니다. 미리보기의 `data` 는 합친 **전체 값**입니다. `problem` 이 있는 할 일은 적용되지 않습니다.
- 한 번에 최대 10개. 같은 요청에서 새로 만드는 술은 양조장의 `drinks` 에 쓸 수 있습니다.
- 오류: 관리자 아님 `403`, 글이 비었거나 1000자 넘음 `422`, `GEMINI_API_KEY` 없음 · Gemini 실패 `503`. 사용 기록에는 요청 글을 남기지 않습니다.

#### 숨기기 · 주제 태그 · 정지

- `PUT .../hidden` 본문 `{ "hidden": true }` → 바뀐 항목.
- `PUT /admin/spots/{id}/theme` 본문 `{ "on": true }` → 바뀐 관광지(`theme_tags` 에 "술·특산품" 을 넣거나 뺌).
- `PUT /admin/users/{id}/suspension` 본문 `{ "suspended": true, "reason": "..." }` → 바뀐 사용자. 정지된 사용자는 로그인이 필요한 모든 주소에서 `403`. 자기 자신은 정지할 수 없습니다(`422`).
### 개인정보 수집·이용 동의 `/me/consent`

처음 Google 로그인(= 가입) 뒤 상담을 쓰기 전에 받는 동의입니다. 문서는 [개인정보 처리방침](privacy-policy.md) · [수집·이용 동의서](privacy-consent.md).
동의서 내용이 바뀌면 서버의 `CONSENT_VERSION`(`api/constants.py`)을 올리고, 화면은 새 버전에 다시 동의를 받습니다.

- `GET /me/consent` → `{ "version": "2026-12-04", "agreed": false, "agreed_at": null }`
  - `version` 은 지금 동의서 버전, `agreed` 는 그 버전에 동의했는지입니다.
- `POST /me/consent` 요청 `{ "version": "2026-12-04", "agree_privacy": true, "over_14": true }` → `200` `{ "version": "2026-12-04", "agreed": true, "agreed_at": "2026-12-04T01:00:00+00:00" }`
  - 두 항목이 모두 `true` 가 아니면 `422`, 화면이 가진 버전이 지금 버전과 다르면 `409` (화면을 새로 불러 다시 동의).
- `DELETE /me/consent` → `204` (동의 철회. 저장한 상담 기록도 모두 지우고, 이후 상담 · 저장은 `403`)
- 지금 동의서 버전은 `2026-12-04-2` 입니다(저장한 상담 기록 · 찜이 수집 항목에 들어감). 이전 버전에 동의한 사용자는 `agreed: false` 가 되어 다시 동의합니다.

### 저장한 상담 기록 (`supabase/migrations/008_chat_logs.sql`)

- `POST /me/chats` 요청 `{ "messages": [ { "role": "user", "content": "오메기술은 어떤 술이야?" }, { "role": "assistant", "content": "…" } ] }` → `201` `{ "id": 7, "title": "오메기술은 어떤 술이야?", "created_at": "…" }`
  - 메시지 1~40개, 한 메시지 4000자까지. 제목은 첫 질문 앞 30자.
  - 지금 버전에 동의하지 않았으면 `403`, 이미 50개를 저장했으면 `409`.
- `GET /me/chats` → `[ { "id": 7, "title": "…", "created_at": "…" } ]` (최근 순)
- `GET /me/chats/7` → `{ "id": 7, "title": "…", "created_at": "…", "messages": [ … ] }` (없거나 남의 것이면 `404`)
- `DELETE /me/chats/7` → `204` (없거나 남의 것이면 `404`)
- 보기 · 지우기는 동의와 상관없이 본인 것만 할 수 있습니다.

### 찜

- `GET /me/favorites` → `[ Spot, ... ]` (최근에 찜한 순)
- `POST /me/favorites` 요청 `{ "spot_id": 12 }` → `201` `{ "spot_id": 12 }` (이미 찜했어도 201, 없는 관광지면 404)
- `DELETE /me/favorites/12` → `204` (본문 없음)

> 관광지가 없거나 숨겨졌으면 찜할 수 없고(404), 목록에서도 빠집니다. 다른 사람의 찜은 보이지도 지워지지도 않습니다.

### 술 · 특산품 찜 (`supabase/migrations/007_local_favorites.sql`)

- `GET /me/local-favorites` → `{ "items": [ { "type": "drink", "id": "omegi", "name": "오메기술", "kind": "맑은 술(약주)" } ] }` (최근에 찜한 순)
- `POST /me/local-favorites` 요청 `{ "type": "product", "id": "tangerine" }` → `201` `{ "type": "product", "id": "tangerine" }`
  - `type` 은 `drink` 또는 `product`. 이미 찜했어도 `201`, 없는 술 · 특산품이면 `404`.
- `DELETE /me/local-favorites/product/tangerine` → `204` (찜하지 않았어도 `204`)

### 관광지 후기 (`supabase/migrations/010_reviews.sql`)

관광지마다 로그인한 사용자가 별점(1~5)과 한 줄 후기(1~200자)를 남깁니다. 한 사람이 한 관광지에 한 개만 쓰고, 다시 쓰면 고쳐집니다.

- `GET /spots/12/reviews?cursor=&limit=20` (누구나) → `{ "items": [ Review, ... ], "total": 3, "average": 4.3, "next_cursor": "..." | null }`
  - 최신 글이 먼저이고 `limit` 은 1~50(기본 20). `total` · `average` 는 숨긴 후기를 뺀 전체 기준이고, 후기가 없으면 `average` 는 `null`. 없는(또는 숨긴) 관광지는 `404`, 잘못된 `cursor` 는 `422`.
  - `Review`: `{ "id": 7, "author": "제주 여행자 4821", "rating": 5, "body": "...", "created_at": "..." }` — 이메일 · 사용자 ID 는 돌려주지 않고, `author` 는 사용자마다 늘 같은 익명 이름입니다.
- `GET /me/reviews/12` → 내 `Review` (없으면 `404`). 숨겨진 내 후기도 보입니다(`hidden: true` 가 함께 옴).
- `PUT /me/reviews/12` 요청 `{ "rating": 5, "body": "한라봉 막걸리가 맛있었어요" }` → `200` `Review` (처음 쓰면 `201`). 별점이 1~5 밖이거나 본문이 비었거나 200자를 넘으면 `422`, 없는 관광지는 `404`. 고치면 다시 보이는 상태는 바뀌지 않습니다(관리자가 숨긴 것은 그대로 숨김).
- `DELETE /me/reviews/12` → `204` (쓰지 않았어도 `204`)
- `GET /admin/reviews?q=&hidden=&cursor=&limit=` (관리자) → 후기 전체(숨긴 것 포함, 최신 먼저). 항목: `{ "id", "spot_id", "spot_title", "user_id", "author", "rating", "body", "hidden", "created_at" }`. `q` 는 후기 글 · 관광지 이름에 포함, 응답은 `/admin/...` 목록과 같은 `{ items, total, next_cursor }`. `010_reviews.sql` 전에는 빈 목록.
- `PUT /admin/reviews/7/hidden` 요청 `{ "hidden": true }` → 바뀐 후기(`id`, `spot_id`, `hidden`). 없는 후기는 `404`. 지우기는 없고 숨기기만 있습니다.
- 정지된 사용자는 쓰기 · 지우기가 `403`. `010_reviews.sql` 을 실행하기 전에는 목록은 빈 목록, 쓰기 · 숨기기는 `503` 입니다.

### 저장한 일정

AI 플래너가 만든 일정을 저장해 두고 다시 봅니다. 동의와 상관없이 로그인만 하면 됩니다.

- `GET /me/trips` → `[ { "id": 3, "title": "부모님과 제주", "itinerary": [ ... Itinerary ... ], "created_at": "2026-12-01T03:00:00+00:00" } ]` (최근 순)
- `POST /me/trips` 요청 `{ "title": "부모님과 제주", "itinerary": [ ... Itinerary ... ] }` → `201` 저장된 일정(위와 같은 모양)
  - `title` 1~40자(앞뒤 빈칸은 지움), `itinerary` 1~3일, 하루 항목 1~8개.
  - **DB 에 있는 관광지 · 양조장만 남깁니다.** 없는(또는 숨긴) 곳은 버리고, 이름은 DB 의 이름으로 바꿔 저장합니다. 남은 항목이 하나도 없으면 `422`.
  - 한 사람당 50개까지. 넘으면 `409`.
- `DELETE /me/trips/3` → `204` (없거나 남의 일정이면 `404`)

## 내 주제: 제주 술 · 특산품 (2026-12-01 추가)

탐라아라길 양조장 과제 — "양조장과 전통주를 사람들이 더 알고, 찾고, 경험하게 하려면?". 자료는 DB 표 네 개(`supabase/migrations/003_local_topic.sql`, 특산품 사진 칸은 `004_local_product_images.sql`)에 있고 수업용 샘플입니다(`supabase/seed_local_topic.sql`).

- 응답마다 `notice`(학습용 · 음주 나이 · 과음 · 운전 안내)가 옵니다. **화면은 이 글을 늘 맨 위에 보여 줍니다.**
- 목록은 표의 `sort_order` 순서로 옵니다.
- `month` 는 1~12 입니다. 밖이면 `422`.

### Drink · Product · Brewery · Flower

```json
{ "id": "omegi", "name": "오메기술", "kind": "맑은 술(약주)", "strength": "13~16도 안팎 (만드는 곳마다 다름)",
  "story": "…", "taste": "은은한 단맛에 새콤한 끝맛", "pairing": ["옥돔구이", "빙떡"] }
{ "id": "tangerine", "name": "노지 감귤", "kind": "과일", "area": "서귀포 · 남원", "months": [10, 11, 12, 1], "note": "…",
  "image_url": "https://thumb.wikimedia.org/…/960px-….jpg", "image_credit": "Wikimedia Commons · 퍼블릭 도메인",
  "image_source_url": "https://commons.wikimedia.org/wiki/File:…" }
{ "id": "jeju-saemju", "name": "제주샘주", "area": "제주시", "town": "애월읍", "lat": 33.433, "lng": 126.357,
  "drinks": ["오메기술", "고소리술"], "note": "…" }
{ "id": "camellia", "name": "동백", "months": [12, 1, 2, 3], "story": "…" }
```

- `months` 는 제철(꽃은 피는) 달입니다. 해를 넘는 겨울은 `[12, 1, 2]` 처럼 적습니다.
- 특산품의 `image_url` · `image_credit` · `image_source_url` 은 `null` 일 수 있습니다(화면은 대체 그림). 사진은 퍼블릭 도메인 · CC0 만 쓰고, 그 지역에서 찍은 것이 아니라 **같은 종류의 예시 사진**입니다. 값이 있으면 화면에 `image_credit` 을 함께 보여 줍니다.
- 양조장 `lat` · `lng` 는 마을 수준의 대략 값입니다. `drinks` 는 Drink 의 `name` 과 같은 글자입니다.

### GET /local/drinks

```json
{ "notice": "학습용 결과물입니다 …", "items": [ Drink, ... ] }
```

### GET /local/products

쿼리 `month`(선택, 1~12) — 그 달이 제철인 것만.

```json
{ "notice": "…", "month": 11, "items": [ Product, ... ] }
```

### GET /local/breweries

쿼리 `drink`(선택, 30자까지) — 그 술을 빚는 양조장만. 술 이름 전체가 같아야 합니다(앞뒤 공백은 무시).

```json
{ "notice": "…", "drink": "고소리술", "items": [ Brewery, ... ] }
```

### GET /local/season

쿼리 `month`(**필수**, 1~12).

```json
{ "notice": "…", "month": 4, "flowers": [ Flower, ... ], "products": [ Product, ... ] }
```

### GET /local/gift

쿼리: `budget`(**필수**, `small` 3만 원 안쪽 · `mid` 3~7만 원 · `big` 7만 원 넘게), `recipient`(**필수**, `부모님` · `친구` · `동료` · `아이`), `drink`(선택, `true`/`false`, 기본 `false`), `month`(선택, 1~12, 없으면 이번 달 · 한국 시간).

```json
{
  "notice": "…",
  "month": 12,
  "note": "가격은 자료에 없어 예산은 고르는 개수(1~3개)로만 맞췄어요. …",
  "items": [
    { "type": "drink", "id": "omegi", "name": "오메기술", "kind": "맑은 술(약주)", "reason": "…" },
    { "type": "product", "id": "okdom", "name": "옥돔", "kind": "수산물", "reason": "12월 제철 …" }
  ]
}
```

- DB 의 특산품 · 술만 씁니다. 예산은 개수(`small` 1 · `mid` 2 · `big` 3)로, 받는 사람은 좋아할 만한 종류를 먼저 고르는 데 씁니다.
- 특산품은 그 달이 제철인 것만. `recipient` 가 `아이` 면 `drink=true` 여도 술을 넣지 않습니다(`note` 에 이유).
- `budget`, `recipient` 가 목록에 없으면 422.
