import { describe, expect, it } from "vitest";
import { httpUrlOrNull } from "./safeUrl";

describe("httpUrlOrNull", () => {
  it("http · https 주소만 통과", () => {
    expect(httpUrlOrNull("https://commons.wikimedia.org/wiki/File:A.jpg")).toBe("https://commons.wikimedia.org/wiki/File:A.jpg");
    expect(httpUrlOrNull("http://example.com")).toBe("http://example.com");
  });
  it("javascript: · data: · 대소문자 섞은 우회는 막는다", () => {
    expect(httpUrlOrNull("javascript:alert(1)")).toBeNull();
    expect(httpUrlOrNull("JaVaScRiPt:alert(1)")).toBeNull();
    expect(httpUrlOrNull(" javascript:alert(1)")).toBeNull();
    expect(httpUrlOrNull("data:text/html,<script>1</script>")).toBeNull();
    expect(httpUrlOrNull("vbscript:x")).toBeNull();
  });
  it("비었거나 주소가 아니면 null", () => {
    expect(httpUrlOrNull(null)).toBeNull();
    expect(httpUrlOrNull(undefined)).toBeNull();
    expect(httpUrlOrNull("")).toBeNull();
    expect(httpUrlOrNull("/photos/a.jpg")).toBeNull();
    expect(httpUrlOrNull("not a url")).toBeNull();
  });
});
