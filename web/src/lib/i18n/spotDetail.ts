// 관광지 상세 화면 문구
import { defineDict } from "./core";

export const spotDetail = defineDict(
  {
    notFoundTitle: "이 장소를 찾을 수 없어요",
    notFoundHint: "주소가 틀렸거나 사라진 장소일 수 있어요.",
    themeTags: "테마 태그",
  },
  {
    en: {
      notFoundTitle: "We couldn't find this place",
      notFoundHint: "The link may be wrong, or the place may have been removed.",
      themeTags: "Theme tags",
    },
    ja: {
      notFoundTitle: "この場所が見つかりません",
      notFoundHint: "アドレスが間違っているか、削除された場所かもしれません。",
      themeTags: "テーマタグ",
    },
    zh: {
      notFoundTitle: "找不到这个地点",
      notFoundHint: "链接可能有误，或该地点已被移除。",
      themeTags: "主题标签",
    },
  },
);
