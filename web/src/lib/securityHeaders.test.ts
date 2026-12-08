import { describe, expect, it } from "vitest";
import nextConfig from "../../next.config";

// 보안 헤더가 실수로 빠지지 않았는지 확인합니다.
describe("보안 헤더", () => {
  it("CSP 가 iframe · 플러그인 · base · 폼 전송 대상을 막는다", async () => {
    const rules = await nextConfig.headers!();
    const csp = rules[0].headers.find((h) => h.key === "Content-Security-Policy")?.value ?? "";
    for (const part of ["frame-ancestors 'none'", "object-src 'none'", "base-uri 'self'", "form-action 'self'"]) {
      expect(csp).toContain(part);
    }
  });
});
