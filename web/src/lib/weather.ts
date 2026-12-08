// 날씨 배너의 글자를 화면 언어로 바꾸기 위한 순수 함수.
// 서버(/weather)는 날씨 이름 · 지역 이름을 한국어로 주므로, 화면이 사전 키로 바꿔 번역합니다.
// 서버 응답 모양은 그대로 두고 웹 · 앱이 각자 번역하는 쪽을 골랐습니다(API 를 바꾸지 않아도 됨).

/** 서버의 한국어 날씨 이름 → 사전 키 (api/services/weather.py 의 describe 와 같은 목록) */
const LABEL_KEYS = {
  맑음: "wxClear",
  "대체로 맑음": "wxMostlyClear",
  "구름 조금": "wxPartlyCloudy",
  흐림: "wxOvercast",
  안개: "wxFog",
  이슬비: "wxDrizzle",
  비: "wxRain",
  눈: "wxSnow",
  소나기: "wxShowers",
  뇌우: "wxThunder",
} as const;

/** 서버의 한국어 지역 이름 → 사전 키 */
const AREA_KEYS = {
  제주시: "areaJeju",
  서귀포시: "areaSeogwipo",
} as const;

export type WeatherLabelKey = (typeof LABEL_KEYS)[keyof typeof LABEL_KEYS];
export type WeatherAreaKey = (typeof AREA_KEYS)[keyof typeof AREA_KEYS];

/** 모르는 이름이면 null — 화면은 서버 글자를 그대로 보여 줍니다. */
export function weatherLabelKey(label: string): WeatherLabelKey | null {
  return (LABEL_KEYS as Record<string, WeatherLabelKey>)[label] ?? null;
}

export function weatherAreaKey(area: string): WeatherAreaKey | null {
  return (AREA_KEYS as Record<string, WeatherAreaKey>)[area] ?? null;
}
