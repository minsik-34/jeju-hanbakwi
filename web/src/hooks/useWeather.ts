"use client";

import { fetchWeather } from "@/lib/api";
import { useApi } from "./useApi";

export const useWeather = () => useApi("weather", fetchWeather);
