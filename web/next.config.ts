import type { NextConfig } from "next";

// 교재용으로 설정을 최소로 유지합니다.
// 모든 응답에 붙이는 기본 보안 헤더.
// - frame-ancestors / X-Frame-Options: 다른 사이트가 우리 화면을 iframe 에 넣어 클릭을 가로채는 것(클릭재킹)을 막습니다.
// - nosniff: 브라우저가 파일 종류를 멋대로 추측해 실행하지 못하게 합니다.
// - Referrer-Policy: 다른 사이트로 넘어갈 때 주소(경로 · 검색어)가 새어 나가는 것을 줄입니다.
// - Permissions-Policy: 쓰지 않는 기기 권한(카메라 · 마이크 · 위치)을 끕니다.
// 전체 CSP(스크립트 · 이미지 · 연결 출처 제한)는 요청마다 nonce 를 새로 만들어야 해서 src/proxy.ts 에서 붙입니다.
const securityHeaders = [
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
