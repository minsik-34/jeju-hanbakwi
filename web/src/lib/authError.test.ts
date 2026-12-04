import { describe, expect, it } from "vitest";
import { formatGoogleSignInError } from "./authError";

describe("formatGoogleSignInError", () => {
  it("provider가 비활성화된 오류를 이해하기 쉬운 문구로 바꾼다", () => {
    expect(
      formatGoogleSignInError(
        '{"code":400,"error_code":"validation_failed","msg":"Unsupported provider: provider is not enabled"}',
      ),
    ).toContain("Google 공급자");
  });

  it("그 외 오류 문구는 그대로 보인다", () => {
    expect(formatGoogleSignInError("네트워크 오류")).toBe("네트워크 오류");
  });
});
