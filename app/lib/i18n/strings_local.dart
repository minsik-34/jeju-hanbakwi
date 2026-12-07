/// local 화면 문구(접두사 local.). 줄 하나는 [한국어, English, 日本語, 中文]. 이 파일은 해당 화면 담당만 고칩니다.
/// 컨트롤러 · 서버가 만든 한국어 글(오류, 종류, 받는 사람)은 한국어 칸이 그 글과 똑같아야
/// 화면에서 context.tx(글) 로 번역됩니다.
const Map<String, List<String>> kLocalStrings = {
  // 제목 · 부분 제목
  'local.title': ['제주 술 · 특산품', 'Jeju Drinks & Local Goods', '済州のお酒・特産品', '济州酒与特产'],
  'local.headKnow': [
    '알기 — {month}의 꽃과 제철',
    'Learn — Flowers & in-season goods for {month}',
    '知る — {month}の花と旬',
    '了解 — {month}的花与当季特产',
  ],
  'local.headFind': ['찾기 — 제주 전통주', 'Find — Jeju traditional liquor', '探す — 済州の伝統酒', '寻找 — 济州传统酒'],
  'local.headVisit': ['경험하기 — 양조장', 'Visit — Breweries', '体験する — 酒造', '体验 — 酒厂'],
  'local.headVisitDrink': [
    '경험하기 — 양조장 ({drink})',
    'Visit — Breweries ({drink})',
    '体験する — 酒造 ({drink})',
    '体验 — 酒厂 ({drink})',
  ],
  'local.headGift': ['🎁 선물 고르기 — {month}', '🎁 Pick a gift — {month}', '🎁 ギフトを選ぶ — {month}', '🎁 挑选礼物 — {month}'],

  // 달
  'local.month.1': ['1월', 'Jan', '1月', '1月'],
  'local.month.2': ['2월', 'Feb', '2月', '2月'],
  'local.month.3': ['3월', 'Mar', '3月', '3月'],
  'local.month.4': ['4월', 'Apr', '4月', '4月'],
  'local.month.5': ['5월', 'May', '5月', '5月'],
  'local.month.6': ['6월', 'Jun', '6月', '6月'],
  'local.month.7': ['7월', 'Jul', '7月', '7月'],
  'local.month.8': ['8월', 'Aug', '8月', '8月'],
  'local.month.9': ['9월', 'Sep', '9月', '9月'],
  'local.month.10': ['10월', 'Oct', '10月', '10月'],
  'local.month.11': ['11월', 'Nov', '11月', '11月'],
  'local.month.12': ['12월', 'Dec', '12月', '12月'],
  'local.yearRound': ['연중', 'Year-round', '通年', '全年'],
  // 한국어는 숫자를 모아 끝에 "월" 한 번(12 · 1 · 2월), 다른 언어는 달 이름을 이어 붙입니다.
  'local.monthsList': ['{months}월', '{months}', '{months}', '{months}'],
  'local.bloomMonths': ['피는 달 {months}', 'Blooms: {months}', '開花時期 {months}', '花期 {months}'],

  // 비어 있음 · 안내
  'local.emptySeason': [
    '{month}에 맞는 꽃과 특산품이 없어요',
    'No flowers or specialties for {month}',
    '{month}に合う花や特産品はありません',
    '{month}没有合适的花和特产',
  ],
  'local.pickOtherMonth': ['다른 달을 골라 보세요.', 'Try another month.', '別の月を選んでみてください。', '请选择其他月份。'],
  'local.photoNote': [
    '사진은 그 지역에서 찍은 것이 아니라 같은 종류의 예시 사진입니다.',
    'Photos are samples of the same kind, not taken in that area.',
    '写真はその地域で撮ったものではなく、同じ種類の例示写真です。',
    '照片并非在当地拍摄，而是同类的示例照片。',
  ],
  'local.photoCredit': ['사진: {credit}', 'Photo: {credit}', '写真: {credit}', '照片: {credit}'],
  'local.emptyDrinks': ['아직 소개할 술이 없어요', 'No drinks to show yet', 'まだ紹介するお酒がありません', '暂时没有可介绍的酒'],
  'local.emptyBreweries': ['양조장 정보가 없어요', 'No brewery information', '酒造の情報がありません', '没有酒厂信息'],
  'local.emptyBreweriesOf': [
    '{drink}을(를) 빚는 곳을 찾지 못했어요',
    'No brewery found that makes {drink}',
    '{drink}を造る酒造が見つかりませんでした',
    '没有找到酿造{drink}的酒厂',
  ],
  'local.emptyGift': ['고를 수 있는 선물이 없어요', 'No gifts to choose from', '選べるギフトがありません', '没有可选的礼物'],
  'local.showAllBreweries': ['모든 양조장 보기', 'Show all breweries', 'すべての酒造を見る', '查看所有酒厂'],

  // 카드
  'local.taste': ['맛: {taste}', 'Taste: {taste}', '味: {taste}', '口味: {taste}'],
  'local.pairing': ['어울리는 음식: {foods}', 'Pairs with: {foods}', '合う料理: {foods}', '搭配美食: {foods}'],
  'local.seeBreweries': ['이 술을 빚는 곳 보기 →', 'See where it is made →', 'このお酒を造る酒造を見る →', '查看酿造地 →'],
  'local.approxPlace': [
    '{area} {town} (대략의 위치)',
    '{area} {town} (approximate location)',
    '{area} {town} (おおよその位置)',
    '{area} {town}（大致位置）',
  ],
  'local.pinTooltip': [
    '{name} (대략의 위치)',
    '{name} (approximate location)',
    '{name} (おおよその位置)',
    '{name}（大致位置）',
  ],
  'local.pinLabel': ['{name} 위치', '{name} location', '{name}の位置', '{name}位置'],
  'local.mapEmpty': [
    '지도에 표시할 위치 정보가 없어요',
    'No location information to show on the map',
    '地図に表示する位置情報がありません',
    '没有可在地图上显示的位置信息',
  ],

  // 선물 고르기
  'local.budgetSmall': ['3만 원 안쪽', 'Under 30,000 KRW', '3万ウォン以内', '3万韩元以内'],
  'local.budgetMid': ['3~7만 원', '30,000-70,000 KRW', '3~7万ウォン', '3~7万韩元'],
  'local.budgetBig': ['7만 원 넘게', 'Over 70,000 KRW', '7万ウォン以上', '7万韩元以上'],
  'local.rcptParents': ['부모님', 'Parents', '両親', '父母'],
  'local.rcptFriend': ['친구', 'Friend', '友達', '朋友'],
  'local.rcptColleague': ['동료', 'Colleague', '同僚', '同事'],
  'local.rcptChild': ['아이', 'Child', '子ども', '孩子'],
  'local.giftWithLiquor': [
    '전통주도 함께 (만 19세 이상에게만)',
    'Include traditional liquor (only for ages 19 and over)',
    '伝統酒も一緒に (満19歳以上の方のみ)',
    '同时包含传统酒（仅限年满19岁者）',
  ],
  'local.giftKindDrink': ['🍶 전통주 · {kind}', '🍶 Traditional liquor · {kind}', '🍶 伝統酒 · {kind}', '🍶 传统酒 · {kind}'],
  'local.giftKindProduct': ['🎁 특산품 · {kind}', '🎁 Local specialty · {kind}', '🎁 特産品 · {kind}', '🎁 特产 · {kind}'],

  // 술 · 안주 페어링
  'local.pairBestTitle': ['{month} 추천 조합', 'Best pairings for {month}', '{month}のおすすめ組み合わせ', '{month}推荐搭配'],
  'local.pairBestHint': [
    '제철 특산품과 어울리는 술이에요. 누르면 그 술로 이동해요.',
    'Drinks that go with goods in season. Tap one to jump to the drink.',
    '旬の特産品に合うお酒です。押すとそのお酒に移動します。',
    '与当季特产相配的酒。点击可跳到该酒。',
  ],
  'local.pairBestNone': [
    '{month}에는 제철 안주와 이어지는 술이 없어요.',
    'No in-season food pairs with a drink in {month}.',
    '{month}は旬の食材に合うお酒がありません。',
    '{month}没有与当季食材相配的酒。',
  ],
  'local.pairInSeason': ['제철', 'In season', '旬', '当季'],
  'local.pairDrinksFor': ['함께 마시면 좋은 술', 'Goes well with', '一緒に飲みたいお酒', '适合搭配的酒'],

  // 제철 달력
  'local.calendarTitle': ['제철 달력', 'Seasonal calendar', '旬のカレンダー', '时令日历'],
  'local.calendarHint': [
    '색이 칠해진 달이 제철이에요. 달을 누르면 그 달의 꽃과 제철 특산품을 볼 수 있어요.',
    'Colored months are in season. Tap a month to see its flowers and seasonal goods.',
    '色のついた月が旬です。月を押すと、その月の花と旬の特産品が見られます。',
    '有颜色的月份是当季。点击月份可查看当月的花和时令特产。',
  ],
  'local.nowInSeason': [
    '{month} 제철: {names}',
    'In season in {month}: {names}',
    '{month}の旬：{names}',
    '{month}时令：{names}',
  ],
  'local.nowNone': [
    '{month}에는 따로 제철로 적힌 특산품이 없어요.',
    'No goods are marked in season for {month}.',
    '{month}に旬とされている特産品はありません。',
    '{month}没有标注为时令的特产。',
  ],
  'local.calendarProduct': ['특산품', 'Local goods', '特産品', '特产'],
  'local.calendarCell': ['{name} {month}: 제철', '{name} {month}: in season', '{name} {month}：旬', '{name} {month}：当季'],
  'local.calendarCellOff': ['{name} {month}: 제철 아님', '{name} {month}: not in season', '{name} {month}：旬ではありません', '{name} {month}：非当季'],
  'local.calendarSpan': ['{from}~{to}', '{from} to {to}', '{from}〜{to}', '{from}至{to}'],

  // 찜
  'local.favNeedLogin': [
    '찜은 로그인한 뒤에 할 수 있어요.',
    'You can save favorites after signing in.',
    'お気に入りはログイン後にできます。',
    '登录后才能收藏。',
  ],
  'local.goLogin': ['로그인하러 가기', 'Go to sign in', 'ログインする', '去登录'],
  'local.favRemove': ['{name} 찜 빼기', 'Remove {name} from favorites', '{name}をお気に入りから外す', '取消收藏{name}'],
  'local.favAdd': ['{name} 찜하기', 'Add {name} to favorites', '{name}をお気に入りに追加', '收藏{name}'],

  // 컨트롤러 · 서버 통신이 만든 한국어 글(context.tx 로 번역)
  'local.errConnect': [
    '서버에 연결할 수 없어요. 잠시 뒤에 다시 시도해 주세요.',
    'Cannot connect to the server. Please try again in a moment.',
    'サーバーに接続できません。しばらくしてからもう一度お試しください。',
    '无法连接服务器，请稍后再试。',
  ],
  'local.errFavLoad': [
    '찜 목록을 불러오지 못했어요.',
    'Could not load your favorites.',
    'お気に入り一覧を読み込めませんでした。',
    '无法加载收藏列表。',
  ],
  'local.errFavToggle': [
    '찜을 바꾸지 못했어요.',
    'Could not update your favorite.',
    'お気に入りを変更できませんでした。',
    '无法更改收藏。',
  ],

  // 서버가 보내는 종류 이름(없는 것은 받은 글 그대로 보임)
  'local.kind.fruit': ['과일', 'Fruit', '果物', '水果'],
  'local.kind.greens': ['나물', 'Wild greens', '山菜', '野菜'],
  'local.kind.livestock': ['축산물', 'Livestock products', '畜産物', '畜产品'],
  'local.kind.seafood': ['수산물', 'Seafood', '水産物', '水产品'],
  'local.kind.nut': ['견과', 'Nuts', 'ナッツ', '坚果'],
  'local.kind.grain': ['곡물', 'Grains', '穀物', '谷物'],
  'local.kind.rice_cake': ['떡', 'Rice cake', '餅', '年糕'],
  'local.kind.mushroom': ['버섯', 'Mushrooms', 'きのこ', '蘑菇'],
  'local.kind.tea': ['차', 'Tea', 'お茶', '茶'],
  'local.kind.vegetable': ['채소', 'Vegetables', '野菜', '蔬菜'],
  'local.kind.clearWine': ['맑은 술(약주)', 'Clear rice wine (yakju)', '清酒(薬酒)', '清酒(药酒)'],
  'local.kind.distilled': ['증류식 소주', 'Distilled soju', '蒸留式焼酎', '蒸馏烧酒'],
  'local.kind.diluted': ['희석식 소주', 'Diluted soju', '希釈式焼酎', '稀释式烧酒'],
  'local.kind.fruitWine': ['과실주', 'Fruit wine', '果実酒', '果酒'],
  'local.kind.makgeolli': ['탁주', 'Takju (cloudy rice wine)', '濁酒', '浊酒'],
  'local.kind.beer': ['맥주', 'Beer', 'ビール', '啤酒'],
  'local.kind.fermented': ['발효 음료', 'Fermented drink', '発酵飲料', '发酵饮品'],
  'local.kind.seaweed': ['해조류', 'Seaweed', '海藻', '海藻'],
};
