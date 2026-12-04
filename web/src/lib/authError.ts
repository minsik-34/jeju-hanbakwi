import { chat } from "./i18n/chat";
import { DEFAULT_LANG, translate, type Lang } from "./i18n/core";

// lang 을 안 주면 한국어. 화면(useAuth)에서는 선택한 언어를 넘깁니다.
export function formatGoogleSignInError(message: string, lang: Lang = DEFAULT_LANG): string {
  if (
    /provider is not enabled/i.test(message) ||
    /unsupported provider/i.test(message) ||
    /validation_failed/i.test(message)
  ) {
    return translate(chat, lang, "authProviderDisabled");
  }

  return message;
}
