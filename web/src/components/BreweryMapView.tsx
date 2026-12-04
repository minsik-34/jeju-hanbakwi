"use client";

import dynamic from "next/dynamic";

// 지도는 브라우저에서만 그릴 수 있어 서버 렌더링을 끕니다. (SpotMapView 와 같은 방식)
export const BreweryMapView = dynamic(() => import("./BreweryMap"), {
  ssr: false,
  loading: () => (
    <div role="status" className="flex h-full min-h-48 items-center justify-center rounded-card bg-sand text-sm text-muted">
      지도를 불러오는 중이에요...
    </div>
  ),
});
