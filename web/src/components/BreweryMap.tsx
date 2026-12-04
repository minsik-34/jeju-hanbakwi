"use client";

// 양조장 지도. 핀은 한 번만 그리고, 고른 술이 바뀌면 그 술을 빚는 곳으로 지도만 옮깁니다.
import "maplibre-gl/dist/maplibre-gl.css";
import "@/lib/maplibreWorker";
import { Map as MapLibreMap, Marker, Popup } from "maplibre-gl";
import { useEffect, useRef } from "react";
import { OSM_STYLE } from "@/components/SpotMap";
import { boundsOf } from "@/lib/map3d";
import { local } from "@/lib/i18n/local";
import { useT } from "@/lib/i18n/useLang";
import type { BreweryPin } from "@/lib/local";

export default function BreweryMap({ pins, className = "" }: { pins: BreweryPin[]; className?: string }) {
  const t = useT(local);
  const pinLabelSample = t("pinLabel", { name: "" }) + t("approxParen"); // 언어가 바뀌면 핀 글자를 다시 만들려고 key 에 넣습니다.
  const container = useRef<HTMLDivElement>(null);
  const map = useRef<MapLibreMap | null>(null);
  const markers = useRef(new Map<string, HTMLElement>());

  // 지도와 핀 만들기: 양조장 목록(위치)이 바뀔 때만
  const key = pins.map((p) => `${p.id}:${p.lat}:${p.lng}`).join("|") + pinLabelSample;
  useEffect(() => {
    if (!container.current) return;
    const m = new MapLibreMap({
      container: container.current,
      style: OSM_STYLE,
      center: [126.55, 33.38],
      zoom: 8.5,
      cooperativeGestures: true,
      attributionControl: { compact: true },
    });
    map.current = m;
    const elements = markers.current;
    for (const pin of pins) {
      const el = document.createElement("button");
      el.type = "button";
      el.className = "jeju-pin";
      el.setAttribute("aria-label", t("pinLabel", { name: pin.name }));
      el.title = pin.name;
      const label = document.createElement("strong");
      label.textContent = `${pin.name} ${t("approxParen")}`;
      new Marker({ element: el, anchor: "bottom" }).setLngLat([pin.lng, pin.lat]).setPopup(new Popup({ offset: 22 }).setDOMContent(label)).addTo(m);
      elements.set(pin.id, el);
    }
    return () => {
      elements.clear();
      m.remove();
      map.current = null;
    };
    // pins 는 key 로 비교합니다(focused 만 바뀌면 지도를 다시 만들지 않음)
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [key]);

  // 고른 술이 바뀌면: 흐리게/진하게 바꾸고 그 양조장들로 이동. 화면이 다시 그려질 때마다 날아가지 않도록 글자 key 로 비교합니다.
  const focusKey = pins.map((p) => (p.focused ? p.id : "")).join("|");
  useEffect(() => {
    const m = map.current;
    if (!m) return;
    for (const pin of pins) markers.current.get(pin.id)?.classList.toggle("is-dim", !pin.focused);
    const focused = pins.filter((p) => p.focused);
    if (focused.length === 1) m.flyTo({ center: [focused[0].lng, focused[0].lat], zoom: 12 });
    const bounds = boundsOf(focused.map((p) => ({ id: 0, title: p.name, lat: p.lat, lng: p.lng })));
    if (bounds && focused.length > 1) m.fitBounds(bounds, { padding: 48, maxZoom: 12 });
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [key, focusKey]);

  return <div ref={container} className={`z-0 overflow-hidden ${className}`} aria-label={t("mapLabel")} />;
}
