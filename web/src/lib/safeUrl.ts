// 서버가 준 주소를 링크(href)에 쓰기 전에 거릅니다. javascript: · data: 같은 주소는 눌렀을 때 코드가 실행될 수 있어 막습니다.
export function httpUrlOrNull(value: string | null | undefined): string | null {
  if (!value) return null;
  try {
    const url = new URL(value);
    return url.protocol === "http:" || url.protocol === "https:" ? value : null;
  } catch {
    return null; // 절대 주소가 아니면(상대 주소 포함) 링크로 쓰지 않음
  }
}
