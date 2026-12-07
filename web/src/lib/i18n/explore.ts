// 탐색 화면 문구 + 테마 · 지역 · 분류 이름(여러 화면이 함께 쓰는 값→보이는 이름 표)
import { defineDict, translate, type Dict, type Lang } from "./core";

export const explore = defineDict(
  {
    title: "탐색",
    area: "지역",
    indoorOutdoor: "실내 실외",
    all: "전체",
    indoor: "실내",
    outdoor: "실외",
    clearFilters: "필터 지우기",
    viewMode: "보는 방식",
    viewList: "목록",
    viewMap: "지도",
    view3d: "3D 지도",
    emptyTitle: "조건에 맞는 장소가 없어요",
    emptyHint: "검색어나 테마를 바꿔 보세요.",
    total: "총 {n}곳",
    loadMore: "더 보기",
    loadingMore: "불러오는 중...",
  },
  {
    en: {
      title: "Explore",
      area: "Area",
      indoorOutdoor: "Indoor or outdoor",
      all: "All",
      indoor: "Indoor",
      outdoor: "Outdoor",
      clearFilters: "Clear filters",
      viewMode: "View mode",
      viewList: "List",
      viewMap: "Map",
      view3d: "3D map",
      emptyTitle: "No places match your filters",
      emptyHint: "Try changing the search or theme.",
      total: "{n} places",
      loadMore: "Load more",
      loadingMore: "Loading...",
    },
    ja: {
      title: "探す",
      area: "エリア",
      indoorOutdoor: "屋内・屋外",
      all: "すべて",
      indoor: "屋内",
      outdoor: "屋外",
      clearFilters: "絞り込みを解除",
      viewMode: "表示方法",
      viewList: "リスト",
      viewMap: "地図",
      view3d: "3D地図",
      emptyTitle: "条件に合う場所がありません",
      emptyHint: "検索ワードやテーマを変えてみてください。",
      total: "全{n}件",
      loadMore: "もっと見る",
      loadingMore: "読み込み中...",
    },
    zh: {
      title: "探索",
      area: "地区",
      indoorOutdoor: "室内或室外",
      all: "全部",
      indoor: "室内",
      outdoor: "室外",
      clearFilters: "清除筛选",
      viewMode: "查看方式",
      viewList: "列表",
      viewMap: "地图",
      view3d: "3D地图",
      emptyTitle: "没有符合条件的地点",
      emptyHint: "请试着更换搜索词或主题。",
      total: "共{n}处",
      loadMore: "加载更多",
      loadingMore: "加载中...",
    },
  },
);

// 서버로 보내는 값(바다, 동부 ...)은 한국어 그대로 두고, 화면에 보이는 이름만 바꿉니다.
export const valueNames = defineDict(
  {
    // 테마
    바다: "바다", 오름: "오름", 숲: "숲", 폭포: "폭포", 박물관: "박물관", 체험: "체험",
    카페: "카페", 시장: "시장", 역사: "역사", 아이와: "아이와", 사진: "사진", 드라이브: "드라이브",
    "술·특산품": "술·특산품",
    // 지역
    제주시: "제주시", 서귀포시: "서귀포시", 동부: "동부", 서부: "서부",
    // 분류
    관광지: "관광지", 문화시설: "문화시설", 레포츠: "레포츠", 쇼핑: "쇼핑", 음식점: "음식점", 숙박: "숙박",
    // 특산품 · 술 종류(술 · 특산품 화면)
    견과: "견과", 곡물: "곡물", 과일: "과일", 나물: "나물", 떡: "떡", 버섯: "버섯", 수산물: "수산물", 차: "차", 채소: "채소", 축산물: "축산물", 해조류: "해조류",
    과실주: "과실주", "맑은 술(약주)": "맑은 술(약주)", 맥주: "맥주", "증류식 소주": "증류식 소주", 탁주: "탁주", "희석식 소주": "희석식 소주", "발효 음료": "발효 음료",
  },
  {
    en: {
      바다: "Sea", 오름: "Oreum", 숲: "Forest", 폭포: "Waterfall", 박물관: "Museum", 체험: "Activities",
      카페: "Cafe", 시장: "Market", 역사: "History", 아이와: "With kids", 사진: "Photo spots", 드라이브: "Drive",
      "술·특산품": "Drinks & specialties",
      제주시: "Jeju City", 서귀포시: "Seogwipo", 동부: "East", 서부: "West",
      관광지: "Attraction", 문화시설: "Cultural facility", 레포츠: "Leisure sports", 쇼핑: "Shopping", 음식점: "Restaurant", 숙박: "Lodging",
      견과: "Nuts", 곡물: "Grains", 과일: "Fruit", 나물: "Wild greens", 떡: "Rice cake", 버섯: "Mushrooms", 수산물: "Seafood", 차: "Tea", 채소: "Vegetables", 축산물: "Meat", 해조류: "Seaweed",
      과실주: "Fruit wine", "맑은 술(약주)": "Clear rice wine (yakju)", 맥주: "Beer", "증류식 소주": "Distilled soju", 탁주: "Makgeolli (takju)", "희석식 소주": "Diluted soju", "발효 음료": "Fermented drink",
    },
    ja: {
      바다: "海", 오름: "オルム", 숲: "森", 폭포: "滝", 박물관: "博物館", 체험: "体験",
      카페: "カフェ", 시장: "市場", 역사: "歴史", 아이와: "子連れ", 사진: "写真", 드라이브: "ドライブ",
      "술·특산품": "お酒・特産品",
      제주시: "済州市", 서귀포시: "西帰浦市", 동부: "東部", 서부: "西部",
      관광지: "観光地", 문화시설: "文化施設", 레포츠: "レジャースポーツ", 쇼핑: "ショッピング", 음식점: "飲食店", 숙박: "宿泊",
      견과: "ナッツ", 곡물: "穀物", 과일: "果物", 나물: "山菜", 떡: "餅", 버섯: "きのこ", 수산물: "水産物", 차: "お茶", 채소: "野菜", 축산물: "畜産物", 해조류: "海藻",
      과실주: "果実酒", "맑은 술(약주)": "清酒(薬酒)", 맥주: "ビール", "증류식 소주": "蒸留式焼酎", 탁주: "マッコリ(濁酒)", "희석식 소주": "希釈式焼酎", "발효 음료": "発酵飲料",
    },
    zh: {
      바다: "海", 오름: "岳(Oreum)", 숲: "森林", 폭포: "瀑布", 박물관: "博物馆", 체험: "体验",
      카페: "咖啡馆", 시장: "市场", 역사: "历史", 아이와: "亲子", 사진: "拍照", 드라이브: "兜风",
      "술·특산품": "酒・特产",
      제주시: "济州市", 서귀포시: "西归浦市", 동부: "东部", 서부: "西部",
      관광지: "景点", 문화시설: "文化设施", 레포츠: "休闲运动", 쇼핑: "购物", 음식점: "餐厅", 숙박: "住宿",
      견과: "坚果", 곡물: "谷物", 과일: "水果", 나물: "山野菜", 떡: "年糕", 버섯: "蘑菇", 수산물: "水产品", 차: "茶", 채소: "蔬菜", 축산물: "畜产品", 해조류: "海藻",
      과실주: "果酒", "맑은 술(약주)": "清酒(药酒)", 맥주: "啤酒", "증류식 소주": "蒸馏烧酒", 탁주: "浊酒(马格利)", "희석식 소주": "稀释烧酒", "발효 음료": "发酵饮品",
    },
  },
);

/** 테마 · 지역 · 분류 값을 화면에 보일 이름으로. 표에 없으면(서버의 새 값) 원래 글자를 그대로 돌려줍니다. */
export function labelFor(lang: Lang, value: string): string {
  const dict = valueNames as Dict<string>;
  return value in dict.ko ? translate(dict, lang, value) : value;
}
