"use client";

// 관광지 불러오기. 화면 → 이 훅 → lib/api.ts → 서버
import { fetchSpot, fetchSpots } from "@/lib/api";
import { useApi } from "./useApi";

export const useSpots = () => useApi("spots", fetchSpots);
export const useSpot = (id: string) => useApi(`spot:${id}`, () => fetchSpot(id));
