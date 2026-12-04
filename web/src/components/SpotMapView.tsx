"use client";

import dynamic from "next/dynamic";
import { maps } from "@/lib/i18n/maps";
import { useT } from "@/lib/i18n/useLang";

// 로딩 문구도 언어를 따르도록 작은 컴포넌트로 뺍니다.
function Loading() {
  const t = useT(maps);
  return (
    <div role="status" className="flex h-full min-h-48 items-center justify-center rounded-card bg-sand text-sm text-muted">
      {t("loadingMap")}
    </div>
  );
}

export const SpotMapView = dynamic(() => import("./SpotMap"), {
  ssr: false,
  loading: () => <Loading />,
});
