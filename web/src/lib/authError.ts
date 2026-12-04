export function formatGoogleSignInError(message: string): string {
  if (
    /provider is not enabled/i.test(message) ||
    /unsupported provider/i.test(message) ||
    /validation_failed/i.test(message)
  ) {
    return "Supabase에서 Google 로그인을 사용할 수 없어요. 관리자에게 Supabase Authentication의 Google 공급자 설정을 확인해 달라고 요청해 주세요.";
  }

  return message;
}
