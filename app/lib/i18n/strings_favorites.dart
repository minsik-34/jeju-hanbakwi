/// 관광지 찜 문구(접두사 spotFav.). 줄 하나는 [한국어, English, 日本語, 中文].
const Map<String, List<String>> kSpotFavoritesStrings = {
  'spotFav.nav': ['찜한 곳', 'Favorites', 'お気に入り', '我的收藏'],
  'spotFav.title': ['찜한 관광지', 'Favorite places', 'お気に入りの観光地', '收藏的景点'],
  'spotFav.add': ['{name} 찜하기', 'Save {name} to favorites', '{name}をお気に入りに追加', '收藏{name}'],
  'spotFav.remove': ['{name} 찜 빼기', 'Remove {name} from favorites', '{name}をお気に入りから外す', '取消收藏{name}'],
  'spotFav.loginNeeded': [
    '찜은 로그인한 뒤에 할 수 있어요.',
    'You can save favorites after signing in.',
    'お気に入りはログイン後に使えます。',
    '登录后才能收藏。',
  ],
  'spotFav.goLogin': ['로그인하러 가기', 'Go to sign in', 'ログインする', '去登录'],
  'spotFav.empty': ['아직 찜한 곳이 없어요', 'No favorites yet', 'お気に入りはまだありません', '还没有收藏'],
  'spotFav.emptyHint': [
    '마음에 드는 관광지에서 ♡ 를 눌러 보세요.',
    'Tap ♡ on a place you like.',
    '気に入った観光地で ♡ を押してください。',
    '在喜欢的景点点击 ♡ 即可收藏。',
  ],
};
