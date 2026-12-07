"""seed_local_topic.sql 의 자료가 서로 맞는지 — 자료를 늘릴 때 오타로 지도 · 일정이 끊기지 않게.

SQL 을 DB 없이 글자로만 읽습니다. 각 표의 insert 덩어리에서 한 줄씩 꺼내 봅니다.
"""

import re
from pathlib import Path

SEED = (Path(__file__).parent.parent.parent / "supabase" / "seed_local_topic.sql").read_text(encoding="utf-8")


def _rows(table: str) -> list[str]:
    """그 표의 values 부분에서 ( 로 시작하는 자료 줄만 돌려줍니다."""
    block = SEED.split(f"insert into public.{table}")[1].split("on conflict")[0]
    return [line.strip() for line in block.splitlines() if line.strip().startswith("('")]


def _ids(rows: list[str]) -> list[str]:
    return [re.match(r"\('([^']+)'", row).group(1) for row in rows]


def test_counts_after_step3():
    assert len(_rows("local_drinks")) == 10
    assert len(_rows("local_products")) == 30
    assert len(_rows("local_breweries")) == 7


def test_ids_are_unique():
    for table in ("local_flowers", "local_drinks", "local_products", "local_breweries"):
        ids = _ids(_rows(table))
        assert len(ids) == len(set(ids)), table


def test_every_brewery_drink_is_a_known_drink():
    """양조장의 drinks 는 술 이름과 똑같아야 "이 술을 빚는 곳 보기"가 그 양조장을 찾습니다."""
    names = {re.match(r"\('[^']+', '([^']+)'", row).group(1) for row in _rows("local_drinks")}
    for row in _rows("local_breweries"):
        drinks = re.findall(r"'([^']+)'", re.search(r"array\[([^\]]*)\]::text\[\]", row).group(1))
        assert drinks and set(drinks) <= names, row[:40]


def test_every_product_has_photo_with_credit_and_source():
    """사진은 주소 · 출처 글 · 원본 쪽 주소가 한 벌이고, 퍼블릭 도메인 · CC0 로 확인한 Wikimedia Commons 것만 씁니다."""
    pattern = re.compile(
        r"'(https://(?:upload|thumb)\.wikimedia\.org/[^']+)', "
        r"'Wikimedia Commons · (CC0|퍼블릭 도메인)', "
        r"'(https://commons\.wikimedia\.org/wiki/File:[^']+)'\)"
    )
    rows = _rows("local_products")
    assert all(pattern.search(row) for row in rows), [row[:30] for row in rows if not pattern.search(row)]


def test_product_months_are_real_months():
    for row in _rows("local_products"):
        months = [int(m) for m in re.search(r"array\[([\d,]+)\]::int\[\]", row).group(1).split(",")]
        assert months and all(1 <= m <= 12 for m in months), row[:40]
