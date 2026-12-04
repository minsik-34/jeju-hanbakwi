// 지도(평면 · 3D) 문구
import { defineDict } from "./core";

export const maps = defineDict(
  {
    spotMap: "관광지 지도",
    map3d: "3D 지도",
    pinLabel: "{name} 위치",
    details: "{name} · 자세히",
    loadingMap: "지도를 불러오는 중이에요...",
    loadingMap3d: "3D 지도를 불러오는 중이에요...",
    gestureWindows: "Ctrl 을 누른 채 스크롤하면 지도가 확대돼요",
    gestureMac: "⌘ 을 누른 채 스크롤하면 지도가 확대돼요",
    gestureMobile: "두 손가락으로 지도를 움직여요",
  },
  {
    en: {
      spotMap: "Attractions map",
      map3d: "3D map",
      pinLabel: "Location of {name}",
      details: "{name} · Details",
      loadingMap: "Loading map...",
      loadingMap3d: "Loading 3D map...",
      gestureWindows: "Hold Ctrl and scroll to zoom the map",
      gestureMac: "Hold ⌘ and scroll to zoom the map",
      gestureMobile: "Use two fingers to move the map",
    },
    ja: {
      spotMap: "観光地マップ",
      map3d: "3D地図",
      pinLabel: "{name}の位置",
      details: "{name} · 詳細",
      loadingMap: "地図を読み込み中です...",
      loadingMap3d: "3D地図を読み込み中です...",
      gestureWindows: "Ctrlキーを押しながらスクロールすると地図を拡大できます",
      gestureMac: "⌘キーを押しながらスクロールすると地図を拡大できます",
      gestureMobile: "2本指で地図を動かします",
    },
    zh: {
      spotMap: "景点地图",
      map3d: "3D地图",
      pinLabel: "{name}的位置",
      details: "{name} · 详情",
      loadingMap: "地图加载中...",
      loadingMap3d: "3D地图加载中...",
      gestureWindows: "按住 Ctrl 并滚动可缩放地图",
      gestureMac: "按住 ⌘ 并滚动可缩放地图",
      gestureMobile: "请用两根手指移动地图",
    },
  },
);
