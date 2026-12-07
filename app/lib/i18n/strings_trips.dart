/// 저장한 일정 문구(접두사 trips.). 줄 하나는 [한국어, English, 日本語, 中文].
/// 컨트롤러의 안내 글(저장했어요 등)도 여기 있어야 context.tx 로 번역됩니다.
const Map<String, List<String>> kTripsStrings = {
  'trips.nav': ['내 일정', 'My trips', 'マイ日程', '我的行程'],
  'trips.title': ['저장한 일정', 'Saved trips', '保存した日程', '保存的行程'],
  'trips.save': ['이 일정 저장', 'Save this trip', 'この日程を保存', '保存这个行程'],
  'trips.saving': ['저장하는 중…', 'Saving…', '保存中…', '正在保存…'],
  'trips.saved': ['일정을 저장했어요.', 'Trip saved.', '日程を保存しました。', '行程已保存。'],
  'trips.goList': ['내 일정 보기', 'See my trips', 'マイ日程を見る', '查看我的行程'],
  'trips.loginToSave': [
    '로그인하면 이 일정을 저장해 두고 다시 볼 수 있어요.',
    'Sign in to save this trip and see it again later.',
    'ログインするとこの日程を保存して、あとで見られます。',
    '登录后可以保存这个行程，以后再看。',
  ],
  'trips.goLogin': ['로그인하러 가기', 'Go to sign in', 'ログインする', '去登录'],
  'trips.loginNeeded': [
    '내 일정은 로그인한 뒤에 볼 수 있어요.',
    'Sign in to see your saved trips.',
    'マイ日程はログイン後に見られます。',
    '登录后才能查看我的行程。',
  ],
  'trips.empty': ['아직 저장한 일정이 없어요', 'No saved trips yet', '保存した日程はまだありません', '还没有保存的行程'],
  'trips.emptyHint': [
    'AI 플래너에서 일정을 만든 뒤 "이 일정 저장"을 눌러 보세요.',
    'Make a plan in the AI Planner and tap "Save this trip".',
    'AIプランナーで日程を作り、「この日程を保存」を押してください。',
    '在AI行程规划中生成行程后，点击“保存这个行程”。',
  ],
  'trips.remove': ['지우기', 'Delete', '削除', '删除'],
  'trips.confirmRemove': [
    '"{title}" 일정을 지울까요?',
    'Delete the trip "{title}"?',
    '「{title}」の日程を削除しますか？',
    '要删除“{title}”行程吗？',
  ],
  'trips.cancel': ['취소', 'Cancel', 'キャンセル', '取消'],
  'trips.removed': ['일정을 지웠어요.', 'Trip deleted.', '日程を削除しました。', '行程已删除。'],
  'trips.failed': [
    '일정을 저장하지 못했어요. 잠시 뒤에 다시 시도해 주세요.',
    'Could not save the trip. Please try again soon.',
    '日程を保存できませんでした。しばらくしてからもう一度お試しください。',
    '无法保存行程，请稍后再试。',
  ],
  'trips.removeFailed': [
    '일정을 지우지 못했어요. 잠시 뒤에 다시 시도해 주세요.',
    'Could not delete the trip. Please try again soon.',
    '日程を削除できませんでした。しばらくしてからもう一度お試しください。',
    '无法删除行程，请稍后再试。',
  ],
  'trips.loadFailed': ['일정을 불러오지 못했어요.', 'Could not load your trips.', '日程を読み込めませんでした。', '无法加载行程。'],
  'trips.summary': ['{days}일 · {places}곳', '{days} days · {places} places', '{days}日 · {places}か所', '{days}天 · {places}处'],
  'trips.fallbackTitle': ['제주 {days}일 일정', '{days}-day Jeju trip', '済州 {days}日の日程', '济州 {days}天行程'],
};
