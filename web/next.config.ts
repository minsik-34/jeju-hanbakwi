import type { NextConfig } from "next";

// 교재용으로 설정을 최소로 유지합니다.
// 모든 응답에 붙이는 기본 보안 헤더.
// - frame-ancestors / X-Frame-Options: 다른 사이트가 우리 화면을 iframe 에 넣어 클릭을 가로채는 것(클릭재킹)을 막습니다.
// - nosniff: 브라우저가 파일 종류를 멋대로 추측해 실행하지 못하게 합니다.
// - Referrer-Policy: 다른 사이트로 넘어갈 때 주소(경로 · 검색어)가 새어 나가는 것을 줄입니다.
// - Permissions-Policy: 쓰지 않는 기기 권한(카메라 · 마이크 · 위치)을 끕니다.
// - object-src / base-uri / form-action: 플러그인 실행, <base> 로 링크 바꿔치기, 폼을 다른 사이트로 보내기를 막습니다.
//   (지도 · 사진 · 로그인에 영향이 없는 것만 먼저 넣었습니다)
// 전체 CSP(스크립트 · 이미지 출처 제한)는 지도 타일 · Supabase · 외부 사진 주소 때문에 따로 시험한 뒤에 넣습니다.
const securityHeaders = [
  {
    key: "Content-Security-Policy",
    value: "frame-ancestors 'none'; object-src 'none'; base-uri 'self'; form-action 'self'",
  },
  { key: "X-Frame-Options", value: "DENY" },
  { key: "X-Content-Type-Options", value: "nosniff" },
  { key: "Referrer-Policy", value: "strict-origin-when-cross-origin" },
  { key: "Permissions-Policy", value: "camera=(), microphone=(), geolocation=()" },
];

const nextConfig: NextConfig = {
  async headers() {
    return [{ source: "/:path*", headers: securityHeaders }];
  },
  // Tailwind CSS v4 를 Turbopack 에서 처리하는 설정 (create-next-app 이 만들어 준 그대로)
  turbopack: {
    rules: {
      "*.css": {
        loaders: ["@tailwindcss/turbopack"],
        as: "*.css",
      },
    },
  },
};

export default nextConfig;
