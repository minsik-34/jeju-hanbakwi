/// 서비스 이름과 화면 문구. 웹의 `web/src/lib/brand.ts` 와 같은 글을 씁니다.
/// 브랜드를 바꾸려면 여기만 고치세요.
class Brand {
  static const String name = '제주 한 모금';
  static const String tagline = '나만의 제주 여행 길잡이';
  static const String greeting = '오늘은 어떤 한 모금을 만나볼까요?';
  static const String searchHint = '관광지 이름이나 키워드를 검색해 보세요';
  static const String localTitle = '제주 술 · 특산품';
  static const String chatTab = '주제 상담';
  static const String chatIntro = '제주 전통주 · 특산품 상담';
  static const String chatTitle = '제주 술과 특산품, 궁금한 점을 물어보세요';
  static const String chatGreeting = '안녕하세요! 제주 전통주나 특산품에 관해 궁금한 점을 물어보세요.';
  static const String chatDisclaimer =
      '등록 자료로 술 비교, 음식 페어링, 제철 특산품과 양조장 정보를 안내해요. 수업용 정보이며 공식 안내가 아닙니다. 술은 만 19세부터, 음주 운전은 금지예요.';

  // 개인정보 수집·이용 동의서. docs/privacy-consent.md · web/src/lib/consent.ts 와 같아야 합니다.
  static const String consentTitle = '개인정보 수집·이용 동의';
  static const List<(String, String)> consentTable = [
    (
      '수집 항목',
      '이메일, 이름, 프로필 사진 주소, Google 계정 식별값, 동의 기록, 상담 이용 횟수, 찜한 술·특산품, 저장한 상담 기록("대화 저장"을 누른 대화의 글)',
    ),
    ('이용 목적', '로그인 사용자 구별, 무료 상담 횟수 관리, 제주 전통주·특산품 AI 상담 제공, 찜·상담 기록 다시 보기'),
    ('보관 기간', '탈퇴(계정 삭제) 시까지. 저장한 상담 기록은 직접 지우거나 동의를 철회하면 바로 지웁니다.'),
    (
      '처리 위탁 · 국외 이전',
      'Supabase(로그인·DB), Vercel(호스팅), Google(로그인·Gemini 답변 생성 — 상담 내용 전송) — 모두 미국',
    ),
  ];
  static const String consentRefusal =
      '동의를 거부할 수 있어요. 거부하면 AI 상담만 이용할 수 없고, 관광지·술·특산품 보기와 AI 플래너는 그대로 쓸 수 있어요.';
  static const String consentPrivacyItem = '위 개인정보 수집·이용에 동의합니다. (필수)';
  static const String consentOver14Item = '만 14세 이상입니다. (필수)';
  // 처리방침 전체는 웹 화면(/privacy)에서 보여 줍니다.
  static const String privacyPolicyUrl =
      'https://my-jeju-web.vercel.app/privacy';
}
