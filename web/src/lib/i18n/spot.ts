// 관광지 카드 · 검색바 · 테마 칩 · 필터 · 사진처럼 여러 화면이 같이 쓰는 작은 부품의 문구
import { defineDict } from "./core";

export const spot = defineDict(
  {
    indoor: "실내",
    outdoor: "실외",
    all: "전체",
    searchPlaceholder: "관광지 이름이나 키워드를 검색해 보세요",
    searchLabel: "관광지 검색",
    searchButton: "검색",
    themeLabel: "테마",
    noPhoto: "{title} (사진 없음)",
  },
  {
    en: {
      indoor: "Indoor",
      outdoor: "Outdoor",
      all: "All",
      searchPlaceholder: "Search by spot name or keyword",
      searchLabel: "Search spots",
      searchButton: "Search",
      themeLabel: "Themes",
      noPhoto: "{title} (no photo)",
    },
    ja: {
      indoor: "屋内",
      outdoor: "屋外",
      all: "すべて",
      searchPlaceholder: "観光地名やキーワードで検索",
      searchLabel: "観光地を検索",
      searchButton: "検索",
      themeLabel: "テーマ",
      noPhoto: "{title}（写真なし）",
    },
    zh: {
      indoor: "室内",
      outdoor: "室外",
      all: "全部",
      searchPlaceholder: "搜索景点名称或关键词",
      searchLabel: "搜索景点",
      searchButton: "搜索",
      themeLabel: "主题",
      noPhoto: "{title}（无照片）",
    },
  },
);

export type SpotKey = keyof (typeof spot)["ko"];
