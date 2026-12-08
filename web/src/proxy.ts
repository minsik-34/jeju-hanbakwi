import { NextResponse, type NextRequest } from "next/server";
import { buildCsp } from "@/lib/csp";
import { API_URL } from "@/lib/api";

// 화면 요청마다 새 nonce 를 만들어 CSP 에 넣습니다. Next 는 요청 헤더의 CSP 에서 nonce 를 읽어
// 자기 스크립트에 자동으로 붙입니다(그래서 화면은 요청 때 그려야 합니다 — app/layout.tsx 의 connection()).
export function proxy(request: NextRequest) {
  const nonce = Buffer.from(crypto.randomUUID()).toString("base64");
  const csp = buildCsp({
    nonce,
    isDev: process.env.NODE_ENV === "development",
    apiUrl: API_URL,
    supabaseUrl: process.env.NEXT_PUBLIC_SUPABASE_URL,
  });

  const requestHeaders = new Headers(request.headers);
  requestHeaders.set("x-nonce", nonce);
  requestHeaders.set("Content-Security-Policy", csp);

  const response = NextResponse.next({ request: { headers: requestHeaders } });
  response.headers.set("Content-Security-Policy", csp);
  return response;
}

// 정적 파일(js · css · 이미지 · 3D 모델)과 링크 미리 불러오기에는 CSP 가 필요 없어 건너뜁니다.
export const config = {
  matcher: [
    {
      source: "/((?!_next/static|_next/image|favicon.ico|models/).*)",
      missing: [
        { type: "header", key: "next-router-prefetch" },
        { type: "header", key: "purpose", value: "prefetch" },
      ],
    },
  ],
};
