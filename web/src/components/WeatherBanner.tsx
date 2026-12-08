"use client";

import Link from "next/link";
import { Cloud, CloudFog, CloudRain, Snowflake, Sun, type LucideIcon } from "lucide-react";
import { home } from "@/lib/i18n/home";
import { useT } from "@/lib/i18n/useLang";
import type { Weather, WeatherDay } from "@/lib/types";
import { weatherAreaKey, weatherLabelKey } from "@/lib/weather";
import { btnPrimary } from "./ui";

const ICONS: Record<WeatherDay["icon"], LucideIcon> = {
  sun: Sun,
  cloud: Cloud,
  rain: CloudRain,
  snow: Snowflake,
  fog: CloudFog,
};

export function WeatherBanner({ weather }: { weather: Weather }) {
  const t = useT(home);
  // 서버는 한국어로 주므로 아는 이름은 사전으로 번역하고, 모르는 이름은 서버 글자를 그대로 씁니다.
  const label = (ko: string) => {
    const key = weatherLabelKey(ko);
    return key ? t(key) : ko;
  };
  const areaName = (ko: string) => {
    const key = weatherAreaKey(ko);
    return key ? t(key) : ko;
  };
  const firstToday = weather.areas[0]?.days[0];
  const message = weather.rainy_today
    ? t("weatherRainyMsg")
    : firstToday
      ? t("weatherFineMsg", { label: label(firstToday.label) })
      : weather.message;
  return (
    <section
      aria-label={t("weatherSection")}
      className={`space-y-3 rounded-card border p-5 ${
        weather.rainy_today ? "border-secondary/25 bg-secondary-soft" : "border-primary-line bg-primary-soft"
      }`}
    >
      <p className="font-semibold">{message}</p>
      <ul className="flex flex-wrap gap-x-6 gap-y-2">
        {weather.areas.map(({ area, days }) => {
          const today = days[0];
          if (!today) return null;
          const Icon = ICONS[today.icon];
          return (
            <li key={area} className="flex items-center gap-2 text-sm">
              <Icon size={20} aria-hidden="true" />
              <span className="font-semibold">{areaName(area)}</span>
              <span>{label(today.label)}</span>
              {today.temp_min !== null && today.temp_max !== null && (
                <span className="text-muted">{Math.round(today.temp_min)}° / {Math.round(today.temp_max)}°</span>
              )}
            </li>
          );
        })}
      </ul>
      {weather.rainy_today && (
        <Link href="/explore?indoor=true" className={btnPrimary}>
          {t("indoorCourse")}
        </Link>
      )}
    </section>
  );
}
