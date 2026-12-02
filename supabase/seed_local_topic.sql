-- seed_local_topic.sql — 내 주제(제주 술 · 특산품) 샘플 자료
-- 003_local_topic.sql · 004_local_product_images.sql 다음에 실행합니다. 같은 id 는 덮어쓰므로 여러 번 실행해도 안전합니다.
--
-- 수업용 샘플 자료입니다. 제철은 대략의 시기이고, 양조장 위치는 마을 수준의 대략 값입니다.
-- 방문 · 체험 · 판매 여부는 확인하지 않았습니다. 실제 서비스에는 업체에 확인한 자료로 바꿔 넣으세요.

-- 꽃 3가지
insert into public.local_flowers
  (id, name, months, story, sort_order)
values
  ('camellia', '동백', array[12,1,2,3]::int[], '겨울에 피어 꽃송이째 떨어지는 꽃. 마을 돌담과 숲길에서 만납니다.', 1),
  ('canola', '유채', array[3,4]::int[], '봄이면 오름 아래 밭과 해안 길을 노랗게 덮습니다.', 2),
  ('buckwheat-flower', '메밀꽃', array[5,6,9,10]::int[], '제주는 메밀을 한 해에 두 번 가꿉니다. 제주 신화(세경본풀이)에서는 농사의 신 자청비가 하늘에서 뒤늦게 가져온 씨앗이 메밀이라고 전합니다.', 3)
on conflict (id) do update set name = excluded.name, months = excluded.months, story = excluded.story, sort_order = excluded.sort_order;

-- 술 6가지
insert into public.local_drinks
  (id, name, kind, strength, story, taste, pairing, sort_order)
values
  ('omegi', '오메기술', '맑은 술(약주)', '13~16도 안팎 (만드는 곳마다 다름)', '쌀이 귀하던 제주에서 차조(오메기)로 떡을 빚어 담가 온 술입니다. 제주특별자치도 무형문화재로 지정되어 있습니다.', '은은한 단맛에 새콤한 끝맛', array['옥돔구이','빙떡']::text[], 1),
  ('gosori', '고소리술', '증류식 소주', '40도 안팎', '오메기술을 고소리(소줏고리의 제주 말)에 넣고 불을 때 한 방울씩 받아 낸 술입니다. 제주특별자치도 무형문화재로 지정되어 있습니다.', '곡물 향이 진하고 뒤가 깔끔함', array['흑돼지 구이','돔베고기']::text[], 2),
  ('citrus-wine', '감귤 와인', '과실주', '12도 안팎', '감귤즙을 발효해 만드는 술입니다. 감귤 농가가 모여 만든 양조장에서 시작했습니다.', '감귤 향과 산뜻한 신맛', array['회','샐러드']::text[], 3),
  ('makgeolli', '제주 막걸리', '탁주', '6도 안팎', '제주 사람들이 가장 흔하게 마시는 술입니다. 좁쌀이나 땅콩을 넣은 막걸리도 있습니다.', '부드럽고 살짝 달큰함', array['해물파전','몸국']::text[], 4),
  ('craft-beer', '제주 수제 맥주', '맥주', '5도 안팎', '제주에 양조장을 둔 수제 맥주입니다. 감귤 껍질을 넣은 밀맥주가 널리 알려져 있습니다.', '가볍고 감귤 향이 남', array['흑돼지 튀김','피자']::text[], 5),
  ('soju', '제주 지역 소주', '희석식 소주', '17~21도', '제주의 화산 암반수로 만드는 지역 소주입니다. 제주 식당 어디서나 볼 수 있습니다.', '깔끔하고 뒤가 짧음', array['회','고기국수']::text[], 6)
on conflict (id) do update set name = excluded.name, kind = excluded.kind, strength = excluded.strength, story = excluded.story, taste = excluded.taste, pairing = excluded.pairing, sort_order = excluded.sort_order;

-- 특산품 20가지 (사진은 Wikimedia Commons 의 퍼블릭 도메인 · CC0 사진. 그 지역에서 찍은 것이 아니라 같은 종류의 예시 사진입니다)
-- 004_local_product_images.sql 을 먼저 실행해야 사진 칸이 있습니다.
insert into public.local_products
  (id, name, kind, area, months, note, sort_order, image_url, image_credit, image_source_url)
values
  ('tangerine', '노지 감귤', '과일', '서귀포 · 남원', array[10,11,12,1]::int[], '밭에서 햇볕을 받고 자란 감귤. 늦가을부터 겨울이 제철입니다.', 1, 'https://thumb.wikimedia.org/wikipedia/commons/thumb/2/2f/Citrus_reticulata_fruit_2009_G1.jpg/960px-Citrus_reticulata_fruit_2009_G1.jpg', 'Wikimedia Commons · 퍼블릭 도메인', 'https://commons.wikimedia.org/wiki/File:Citrus_reticulata_fruit_2009_G1.jpg'),
  ('hallabong', '한라봉', '과일', '서귀포', array[12,1,2,3]::int[], '꼭지가 볼록 솟은 모양이 한라산을 닮았습니다. 달고 향이 진합니다.', 2, 'https://upload.wikimedia.org/wikipedia/commons/6/6e/Dekopon-at-greenhouse.jpg', 'Wikimedia Commons · 퍼블릭 도메인', 'https://commons.wikimedia.org/wiki/File:Dekopon-at-greenhouse.jpg'),
  ('cheonhyehyang', '천혜향', '과일', '서귀포', array[2,3,4]::int[], '껍질이 얇고 향이 좋아 붙은 이름입니다.', 3, 'https://thumb.wikimedia.org/wikipedia/commons/thumb/3/3f/Cheonhyehyang.jpg/960px-Cheonhyehyang.jpg', 'Wikimedia Commons · CC0', 'https://commons.wikimedia.org/wiki/File:Cheonhyehyang.jpg'),
  ('carrot', '구좌 당근', '채소', '구좌읍', array[11,12,1,2,3]::int[], '화산재 흙에서 자라 달고 향이 진합니다. 당근 주스와 케이크로도 유명합니다.', 4, 'https://thumb.wikimedia.org/wikipedia/commons/thumb/9/9e/Carrot_harvesting.jpg/960px-Carrot_harvesting.jpg', 'Wikimedia Commons · CC0', 'https://commons.wikimedia.org/wiki/File:Carrot_harvesting.jpg'),
  ('radish', '월동무', '채소', '성산 · 구좌', array[12,1,2,3]::int[], '겨울을 밭에서 나며 단맛이 듭니다.', 5, 'https://thumb.wikimedia.org/wikipedia/commons/thumb/7/7b/Daikon_radish_with_plant_growing_in_the_background_LCCN2009630031.jpg/960px-Daikon_radish_with_plant_growing_in_the_background_LCCN2009630031.jpg', 'Wikimedia Commons · 퍼블릭 도메인', 'https://commons.wikimedia.org/wiki/File:Daikon_radish_with_plant_growing_in_the_background_LCCN2009630031.jpg'),
  ('gosari', '고사리', '나물', '중산간', array[4,5]::int[], '봄비가 지나가면 돋습니다. 제주에서는 이 비를 고사리 장마라고 부릅니다.', 6, 'https://thumb.wikimedia.org/wikipedia/commons/thumb/f/f6/Mild_bracken.jpg/960px-Mild_bracken.jpg', 'Wikimedia Commons · CC0', 'https://commons.wikimedia.org/wiki/File:Mild_bracken.jpg'),
  ('greentea', '녹차 (햇차)', '차', '서광 · 도순', array[4,5]::int[], '봄에 처음 딴 어린 잎으로 만든 차가 가장 귀합니다.', 7, 'https://thumb.wikimedia.org/wikipedia/commons/thumb/e/eb/O%27Sulloc_Tea_Fields%2C_Jeju_-_Osulloc2565.jpg/960px-O%27Sulloc_Tea_Fields%2C_Jeju_-_Osulloc2565.jpg', 'Wikimedia Commons · CC0', 'https://commons.wikimedia.org/wiki/File:O%27Sulloc_Tea_Fields,_Jeju_-_Osulloc2565.jpg'),
  ('jaridom', '자리돔', '수산물', '보목 · 모슬포', array[5,6,7,8]::int[], '여름 제주의 물회는 자리돔으로 만듭니다.', 8, 'https://upload.wikimedia.org/wikipedia/commons/0/02/Chromis_enchrysura.jpg', 'Wikimedia Commons · 퍼블릭 도메인', 'https://commons.wikimedia.org/wiki/File:Chromis_enchrysura.jpg'),
  ('hanchi', '한치', '수산물', '제주 연안', array[6,7,8]::int[], '여름밤 바다에 떠 있는 불빛이 한치잡이 배입니다.', 9, 'https://thumb.wikimedia.org/wikipedia/commons/thumb/4/43/Frozen_fresh_squid.jpg/960px-Frozen_fresh_squid.jpg', 'Wikimedia Commons · CC0', 'https://commons.wikimedia.org/wiki/File:Frozen_fresh_squid.jpg'),
  ('galchi', '갈치', '수산물', '서귀포 · 성산', array[7,8,9,10,11]::int[], '은빛이 고운 제주 은갈치. 구이와 조림, 국으로 먹습니다.', 10, 'https://thumb.wikimedia.org/wikipedia/commons/thumb/7/74/Trichiurus_lepturus_FishMarketInTokyo.JPG/960px-Trichiurus_lepturus_FishMarketInTokyo.JPG', 'Wikimedia Commons · 퍼블릭 도메인', 'https://commons.wikimedia.org/wiki/File:Trichiurus_lepturus_FishMarketInTokyo.JPG'),
  ('bangeo', '방어', '수산물', '모슬포', array[11,12,1,2]::int[], '찬 바람이 불면 살이 오릅니다. 모슬포에서 방어 축제가 열립니다.', 11, 'https://thumb.wikimedia.org/wikipedia/commons/thumb/e/ec/Naturalis_Biodiversity_Center_-_RMNH.ART.484_-_Seriola_quinqueradiata_Temminck_and_Schlegel_-_Y%C5%ABshi_Ishizaki_-_Cock_Blomhoff_Collection_-_pencil_drawing_-_water_colour.jpg/960px-thumbnail.jpg', 'Wikimedia Commons · 퍼블릭 도메인', 'https://commons.wikimedia.org/wiki/File:Naturalis_Biodiversity_Center_-_RMNH.ART.484_-_Seriola_quinqueradiata_Temminck_and_Schlegel_-_Y%C5%ABshi_Ishizaki_-_Cock_Blomhoff_Collection_-_pencil_drawing_-_water_colour.jpg'),
  ('okdom', '옥돔', '수산물', '제주 연안', array[11,12,1,2,3]::int[], '제주에서 생선이라고 하면 옥돔을 가리킬 만큼 귀하게 여깁니다.', 12, 'https://thumb.wikimedia.org/wikipedia/commons/thumb/3/3a/Tilefish_3952.jpg/960px-Tilefish_3952.jpg', 'Wikimedia Commons · 퍼블릭 도메인', 'https://commons.wikimedia.org/wiki/File:Tilefish_3952.jpg'),
  ('peanut', '우도 땅콩', '견과', '우도', array[9,10]::int[], '알이 작고 고소합니다. 껍질째 먹습니다.', 13, 'https://thumb.wikimedia.org/wikipedia/commons/thumb/4/4c/Peanuts_%28NIH_BioArt_623%29.png/960px-Peanuts_%28NIH_BioArt_623%29.png', 'Wikimedia Commons · 퍼블릭 도메인', 'https://commons.wikimedia.org/wiki/File:Peanuts_(NIH_BioArt_623).png'),
  ('buckwheat', '메밀', '곡물', '중산간', array[6,7,10,11]::int[], '제주는 메밀을 한 해에 두 번 거둡니다. 빙떡과 메밀 국수의 재료입니다.', 14, 'https://thumb.wikimedia.org/wikipedia/commons/thumb/1/15/Buckwheat_Bhutan.jpg/960px-Buckwheat_Bhutan.jpg', 'Wikimedia Commons · 퍼블릭 도메인', 'https://commons.wikimedia.org/wiki/File:Buckwheat_Bhutan.jpg'),
  ('blackpork', '흑돼지', '축산물', '제주 전역', array[1,2,3,4,5,6,7,8,9,10,11,12]::int[], '연중 먹을 수 있습니다. 멜젓(멸치젓)에 찍어 먹습니다.', 15, 'https://thumb.wikimedia.org/wikipedia/commons/thumb/6/67/Jeju_Black_pig.jpg/960px-Jeju_Black_pig.jpg', 'Wikimedia Commons · CC0', 'https://commons.wikimedia.org/wiki/File:Jeju_Black_pig.jpg'),
  ('omegitteok', '오메기떡', '떡', '제주 전역', array[1,2,3,4,5,6,7,8,9,10,11,12]::int[], '차조 반죽에 팥을 묻힌 떡. 오메기술을 빚던 떡에서 나왔습니다.', 16, 'https://thumb.wikimedia.org/wikipedia/commons/thumb/8/8b/Injeolmi_%28tteok%29_%28rice_cake%29.jpg/960px-Injeolmi_%28tteok%29_%28rice_cake%29.jpg', 'Wikimedia Commons · CC0', 'https://commons.wikimedia.org/wiki/File:Injeolmi_(tteok)_(rice_cake).jpg'),
  ('abalone', '전복', '수산물', '제주 연안', array[5,6,7,8]::int[], '해녀가 물질로 따 올리는 조개. 전복죽과 구이로 먹습니다.', 17, 'https://thumb.wikimedia.org/wikipedia/commons/thumb/2/28/Sashimi_of_Haliotis_discus.jpg/960px-Sashimi_of_Haliotis_discus.jpg', 'Wikimedia Commons · 퍼블릭 도메인', 'https://commons.wikimedia.org/wiki/File:Sashimi_of_Haliotis_discus.jpg'),
  ('shiitake', '표고버섯', '버섯', '한라산 중산간', array[3,4,10,11]::int[], '참나무 원목에서 기릅니다. 봄과 가을에 많이 납니다.', 18, 'https://thumb.wikimedia.org/wikipedia/commons/thumb/7/7c/Lentinula_edodes_20101113_a.jpg/960px-Lentinula_edodes_20101113_a.jpg', 'Wikimedia Commons · 퍼블릭 도메인', 'https://commons.wikimedia.org/wiki/File:Lentinula_edodes_20101113_a.jpg'),
  ('opuntia', '백년초 (손바닥선인장 열매)', '과일', '한림읍 월령리', array[10,11,12]::int[], '월령리 바닷가 돌담에 선인장이 저절로 자랍니다. 보랏빛 열매로 즙과 초콜릿을 만듭니다.', 19, 'https://thumb.wikimedia.org/wikipedia/commons/thumb/0/01/Opuntia_ficus_indica_Spain.jpg/960px-Opuntia_ficus_indica_Spain.jpg', 'Wikimedia Commons · CC0', 'https://commons.wikimedia.org/wiki/File:Opuntia_ficus_indica_Spain.jpg'),
  ('garlic', '대정 마늘', '채소', '대정읍', array[5,6]::int[], '바닷바람을 맞고 자란 마늘. 초여름에 거둡니다.', 20, 'https://thumb.wikimedia.org/wikipedia/commons/thumb/6/61/Garlic_Bulbs_%28Unsplash%29.jpg/960px-Garlic_Bulbs_%28Unsplash%29.jpg', 'Wikimedia Commons · CC0', 'https://commons.wikimedia.org/wiki/File:Garlic_Bulbs_(Unsplash).jpg')
on conflict (id) do update set name = excluded.name, kind = excluded.kind, area = excluded.area, months = excluded.months, note = excluded.note, sort_order = excluded.sort_order,
  image_url = excluded.image_url, image_credit = excluded.image_credit, image_source_url = excluded.image_source_url;

-- 양조장 6곳
insert into public.local_breweries
  (id, name, area, town, lat, lng, drinks, note, sort_order)
values
  ('jeju-saemju', '제주샘주', '제주시', '애월읍', 33.433, 126.357, array['오메기술','고소리술']::text[], '오메기술과 고소리술을 함께 빚는 양조장.', 1),
  ('sul-ikneun-jip', '제주술익는집', '서귀포시', '표선면 성읍리', 33.387, 126.8, array['고소리술','오메기술']::text[], '성읍민속마을 가까이에서 대를 이어 고소리술을 내립니다.', 2),
  ('citrus', '시트러스', '서귀포시', '남원읍 신례리', 33.283, 126.632, array['감귤 와인']::text[], '감귤 농가가 모여 감귤로 술을 만듭니다.', 3),
  ('hallasan-soju', '한라산소주', '제주시', '한림읍', 33.405, 126.258, array['제주 지역 소주']::text[], '제주를 대표하는 지역 소주 공장.', 4),
  ('jeju-beer', '제주맥주 양조장', '제주시', '한림읍 금능', 33.389, 126.235, array['제주 수제 맥주']::text[], '감귤 껍질을 넣은 밀맥주로 알려진 양조장.', 5),
  ('magpie', '맥파이 브루어리', '제주시', '회천동', 33.49, 126.62, array['제주 수제 맥주']::text[], '감귤 창고를 고쳐 만든 수제 맥주 양조장.', 6)
on conflict (id) do update set name = excluded.name, area = excluded.area, town = excluded.town, lat = excluded.lat, lng = excluded.lng, drinks = excluded.drinks, note = excluded.note, sort_order = excluded.sort_order;

