// 서비스 이름과 문구를 한 곳에 모았습니다. 브랜드를 바꾸려면 여기만 고치세요.
export const BRAND = {
  name: "제주 한 모금",
  tagline: "나만의 제주 여행 길잡이",
  description:
    "취향에 맞는 제주 관광지를 찾아볼 수 있어요.",
  greeting: "오늘은 어떤 한 모금을 만나볼까요?",
  chatTitle: "제주 술과 특산품, 궁금한 점을 물어보세요",
  chatGreeting: "안녕하세요! 제주 전통주나 특산품에 관해 궁금한 점을 물어보세요.",
  chatIntro: "제주 전통주 · 특산품 상담",
  chatDisclaimer:
    "등록된 자료로 전통주 비교, 음식 페어링, 제철 특산품과 양조장 정보를 안내해요. 수업용 정보이며 공식 안내가 아닙니다. 가격·운영·판매 여부는 직접 확인하고, 술은 만 19세부터 즐겨 주세요. 음주 운전은 금지예요.",
};

// 상단 메뉴·하단 탭에서 함께 쓰는 메뉴 목록
export const NAV_ITEMS = [
  { href: "/", label: "홈", icon: "home" },
  { href: "/explore", label: "탐색", icon: "compass" },
  { href: "/planner", label: "AI 플래너", icon: "sparkles" },
  { href: "/chat", label: "주제 상담", icon: "message" },
  { href: "/local", label: "술 · 특산품", icon: "wine" },
] as const;
