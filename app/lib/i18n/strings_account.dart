/// 회원 탈퇴 문구(접두사 account.). 줄 하나는 [한국어, English, 日本語, 中文].
/// 컨트롤러의 오류 글도 여기 있어야 context.tx 로 번역됩니다.
const Map<String, List<String>> kAccountStrings = {
  'account.leave': ['회원 탈퇴', 'Delete account', '退会', '注销账号'],
  'account.leaveBody': [
    '탈퇴하면 찜, 저장한 일정, 상담 기록, 후기, 동의 기록과 로그인 계정이 모두 지워지고 되돌릴 수 없어요. 정말 탈퇴할까요?',
    'Deleting your account removes your favorites, saved trips, saved chats, reviews, consent record and sign-in account. This cannot be undone. Delete?',
    '退会すると、お気に入り・保存した日程・相談記録・レビュー・同意記録とログインアカウントがすべて削除され、元に戻せません。本当に退会しますか？',
    '注销后，收藏、保存的行程、咨询记录、评价、同意记录和登录账号都会被删除，且无法恢复。确定要注销吗？',
  ],
  'account.leaveBtn': ['탈퇴하기', 'Delete', '退会する', '注销'],
  'account.done': [
    '탈퇴했어요. 그동안 이용해 주셔서 고마워요.',
    'Your account has been deleted. Thank you for using the service.',
    '退会しました。ご利用ありがとうございました。',
    '账号已注销。感谢你的使用。',
  ],
  'account.failed': [
    '탈퇴를 마치지 못했어요. 잠시 뒤에 다시 시도해 주세요.',
    'Could not finish deleting your account. Please try again soon.',
    '退会を完了できませんでした。しばらくしてからもう一度お試しください。',
    '未能完成注销，请稍后再试。',
  ],
};
