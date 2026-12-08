// 화면이 무엇을 어디서 불러와도 되는지 정하는 규칙(Content-Security-Policy)을 만듭니다.
// 스크립트는 요청마다 새로 만드는 nonce 가 붙은 것(Next 가 자동으로 붙임)만 실행되어,
// 누군가 화면에 <script> 를 끼워 넣어도(XSS) 실행되지 않습니다.
type CspOptions = {
  nonce: string;
  isDev: boolean;
  apiUrl: string; // 서버(api) 주소
  supabaseUrl?: string; // 구글 로그인 · 세션 갱신 주소
};

// 지도 타일(2D · 3D 공통)과 3D 지형 높이 타일. 주소는 lib/map3d.ts · components/SpotMap.tsx 와 같습니다.
const MAP_TILE_ORIGINS = ["https://tile.openstreetmap.org", "https://s3.amazonaws.com"];
// Pretendard 글꼴(app/layout.tsx)
const FONT_CDN = "https://cdn.jsdelivr.net";

/** 주소에서 "https://호스트:포트" 만 남깁니다. 주소가 아니면 빈 문자열. */
function originOf(url: string | undefined): string {
  if (!url) return "";
  try {
    return new URL(url).origin;
  } catch {
    return "";
  }
}

export function buildCsp({ nonce, isDev, apiUrl, supabaseUrl }: CspOptions): string {
  const connect = ["'self'", originOf(apiUrl), originOf(supabaseUrl), ...MAP_TILE_ORIGINS];
  // 개발 서버의 화면 새로 고침(HMR)은 웹소켓을 씁니다.
  if (isDev) connect.push("ws:");

  const directives = [
    "default-src 'self'",
    // 개발 중에는 React 가 오류 위치를 보여 주려고 eval 을 씁니다(운영에는 넣지 않음).
    `script-src 'self' 'nonce-${nonce}' 'strict-dynamic'${isDev ? " 'unsafe-eval'" : ""}`,
    // 지도 · React 의 style 속성 때문에 인라인 스타일은 허용합니다(스타일로는 코드를 실행할 수 없음).
    `style-src 'self' 'unsafe-inline' ${FONT_CDN}`,
    `font-src 'self' data: ${FONT_CDN}`,
    // 관광지 사진은 관리자가 넣은 여러 https 주소에서 오므로 https 전체를 허용합니다.
    // 서버가 직접 내주는 사진(/photos)도 있어 서버 주소를 더합니다(로컬은 http 라서 따로 필요).
    `img-src 'self' data: blob: https: ${originOf(apiUrl)}`.trim(),
    `connect-src ${connect.filter(Boolean).join(" ")}`,
    // 지도(MapLibre)는 계산을 워커에서 합니다.
    "worker-src 'self' blob:",
    "object-src 'none'",
    "base-uri 'self'",
    "form-action 'self'",
    "frame-ancestors 'none'",
  ];
  return directives.join("; ");
}
