-- 004_local_product_images.sql — 특산품에 사진 칸 세 개를 더합니다.
-- 003_local_topic.sql 다음에 실행합니다. 여러 번 실행해도 안전합니다(if not exists).
--
-- 사진은 저작권 걱정 없는 것(퍼블릭 도메인 · CC0)만 씁니다. 그래도 어디서 왔는지는 밝혀 둡니다.
--   image_url         사진 주소 (http 로 시작하는 완성된 주소, 없으면 null → 화면은 대체 그림)
--   image_credit      출처와 라이선스 글 (예: "Wikimedia Commons · CC0")
--   image_source_url  사진 원본 설명 쪽 주소

alter table public.local_products add column if not exists image_url        text;
alter table public.local_products add column if not exists image_credit     text;
alter table public.local_products add column if not exists image_source_url text;
