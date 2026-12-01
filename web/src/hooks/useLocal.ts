"use client";

// 내 주제(제주 술 · 특산품) 불러오기. 화면 → 이 훅 → lib/api.ts → 서버
import { fetchBreweries, fetchDrinks, fetchSeason } from "@/lib/api";
import { useApi } from "./useApi";

export const useSeason = (month: number) => useApi(`season:${month}`, () => fetchSeason(month));
export const useDrinks = () => useApi("drinks", fetchDrinks);
export const useBreweries = () => useApi("breweries", fetchBreweries);
