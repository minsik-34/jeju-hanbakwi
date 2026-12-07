"use client";

// 내 주제(제주 술 · 특산품) 불러오기. 화면 → 이 훅 → lib/api.ts → 서버
import { fetchBreweries, fetchDrinks, fetchGift, fetchProducts, fetchSeason } from "@/lib/api";
import type { GiftRequest } from "@/lib/types";
import { useApi } from "./useApi";

export const useSeason = (month: number) => useApi(`season:${month}`, () => fetchSeason(month));
export const useProducts = () => useApi("products", fetchProducts);
export const useDrinks = () => useApi("drinks", fetchDrinks);
export const useBreweries = () => useApi("breweries", fetchBreweries);
// 고른 값이 바뀔 때마다 다시 불러옵니다(따로 "찾기" 버튼 없이).
export const useGift = (request: GiftRequest) =>
  useApi(`gift:${request.budget}:${request.recipient}:${request.drink}:${request.month}`, () => fetchGift(request));
