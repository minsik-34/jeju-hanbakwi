import { describe, expect, it } from "vitest";
import nextConfig from "../../next.config";
import { buildCsp } from "./csp";

const base = { nonce: "abc123", apiUrl: "https://api.example.com/", supabaseUrl: "https://proj.supabase.co" };

// 보안 헤더가 실수로 빠지거나 느슨해지지 않았는지 확인합니다.
describe("CSP", () => {
  const csp = buildCsp({ ...base, isDev: false });

  it("스크립트는 nonce 가 붙은 것만 — 인라인 · eval 허용 없음", () => {
    expect(csp).toContain("script-src 'self' 'nonce-abc123' 'strict-dynamic'");
    expect(csp).not.toMatch(/script-src[^;]*'unsafe-(inline|eval)'/);
  });

  it("iframe · 플러그인 · base · 폼 전송 대상을 막는다", () => {
    for (const part of ["frame-ancestors 'none'", "object-src 'none'", "base-uri 'self'", "form-action 'self'"]) {
      expect(csp).toContain(part);
    }
  });

  it("서버 · 로그인 · 지도 타일 주소에만 연결한다", () => {
    expect(csp).toContain(
      "connect-src 'self' https://api.example.com https://proj.supabase.co https://tile.openstreetmap.org https://s3.amazonaws.com",
    );
  });

  it("서버가 내주는 사진(로컬 http 포함)은 보인다", () => {
    const local = buildCsp({ ...base, apiUrl: "http://localhost:8000", isDev: false });
    expect(local).toContain("img-src 'self' data: blob: https: http://localhost:8000");
  });

  it("개발 중에만 eval · 웹소켓을 허용하고, 로그인 설정이 없으면 그 주소는 빠진다", () => {
    const dev = buildCsp({ ...base, supabaseUrl: undefined, isDev: true });
    expect(dev).toContain("'unsafe-eval'");
    expect(dev).toContain(" ws:");
    expect(dev).not.toContain("supabase");
  });
});

describe("기본 보안 헤더", () => {
  it("클릭재킹 · 파일 종류 추측을 막는 헤더가 있다", async () => {
    const rules = await nextConfig.headers!();
    const keys = rules[0].headers.map((h) => h.key);
    expect(keys).toEqual(expect.arrayContaining(["X-Frame-Options", "X-Content-Type-Options", "Referrer-Policy"]));
  });
});
