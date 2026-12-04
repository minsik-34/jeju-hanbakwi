"use client";

import dynamic from "next/dynamic";

export const SpotMapView = dynamic(() => import("./SpotMap"), {
  ssr: false,
  loading: () => (
    <div role="status" className="flex h-full min-h-48 items-center justify-center rounded-card bg-sand text-sm text-muted">
      지도를 불러오는 중이에요...
    </div>
  ),
});
