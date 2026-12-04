"use client";

import "maplibre-gl/dist/maplibre-gl.css";
import "@/lib/maplibreWorker";
import { Map as MapLibreMap, Marker, Popup, type StyleSpecification } from "maplibre-gl";
import { useEffect, useMemo, useRef } from "react";
import { maps } from "@/lib/i18n/maps";
import { useT } from "@/lib/i18n/useLang";
import { boundsOf } from "@/lib/map3d";
import { withLocation } from "@/lib/mapSpots";
import type { Spot } from "@/lib/types";

// 오픈스트리트맵 바탕 지도. 양조장 지도(BreweryMap)도 같은 바탕을 씁니다.
export const OSM_STYLE: StyleSpecification = {
  version: 8,
  sources: {
    osm: {
      type: "raster",
      tiles: ["https://tile.openstreetmap.org/{z}/{x}/{y}.png"],
      tileSize: 256,
      attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>',
    },
  },
  layers: [{ id: "osm", type: "raster", source: "osm" }],
};

export default function SpotMap({ spots, className = "" }: { spots: Spot[]; className?: string }) {
  const t = useT(maps);
  const container = useRef<HTMLDivElement>(null);
  const located = useMemo(() => withLocation(spots), [spots]);

  useEffect(() => {
    if (!container.current) return;
    const map = new MapLibreMap({
      container: container.current,
      style: OSM_STYLE,
      center: [126.55, 33.38],
      zoom: 8.5,
      cooperativeGestures: true,
      attributionControl: { compact: true },
    });

    for (const spot of located) {
      const marker = document.createElement("button");
      marker.type = "button";
      marker.className = "jeju-pin";
      marker.setAttribute("aria-label", t("pinLabel", { name: spot.title }));
      marker.title = spot.title;
      const link = document.createElement("a");
      link.href = `/spots/${spot.id}`;
      link.textContent = t("details", { name: spot.title });
      link.className = "font-semibold text-secondary underline";
      new Marker({ element: marker, anchor: "bottom" })
        .setLngLat([spot.lng, spot.lat])
        .setPopup(new Popup({ offset: 22 }).setDOMContent(link))
        .addTo(map);
    }

    const bounds = boundsOf(located);
    if (bounds && located.length > 1) map.fitBounds(bounds, { padding: 48, maxZoom: 12, duration: 0 });
    if (located.length === 1) map.jumpTo({ center: [located[0].lng, located[0].lat], zoom: 12 });
    return () => map.remove();
  }, [located, t]);

  return <div ref={container} className={`z-0 overflow-hidden ${className}`} aria-label={t("spotMap")} />;
}
