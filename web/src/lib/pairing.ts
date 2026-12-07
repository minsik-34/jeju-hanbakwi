// 술 · 안주 페어링의 순수 계산. 술의 안주 글자("옥돔구이")를 특산품("옥돔")과 이어 줍니다.
// 서버는 안주를 자유 글자로 주므로, 이름이 들어 있는지 보는 근사입니다. 틀린 곳은 FOOD_ALIASES 에 한 줄 더하세요.

type DrinkLike = { id: string; name: string; pairing: string[] };
type ProductLike = { id: string; name: string; months: number[] };

/** 안주 글자가 특산품 이름을 담고 있지 않지만 같은 재료인 경우(빙떡은 메밀, 몸국은 모자반 …). */
export const FOOD_ALIASES: Record<string, string> = {
  빙떡: "메밀",
  몸국: "모자반",
  돔베고기: "흑돼지",
};

const squash = (text: string) => text.replace(/\s+/g, "");

/** "녹차 (햇차)" → "녹차". 괄호 안은 별명이라 비교에서 뺍니다. */
export function productCore(name: string): string {
  return squash(name.replace(/\(.*?\)/g, ""));
}

/** 그 안주에 쓰인 특산품. 두 글자 미만의 이름은 우연히 겹치기 쉬워 연결하지 않습니다. */
export function matchProducts<P extends ProductLike>(food: string, products: P[]): P[] {
  const text = squash(food);
  const alias = FOOD_ALIASES[food.trim()];
  return products.filter((p) => {
    const core = productCore(p.name);
    return core.length >= 2 && (text.includes(core) || (alias !== undefined && core === squash(alias)));
  });
}

const isAllYear = (p: ProductLike) => [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12].every((m) => p.months.includes(m));

/** 그 달 제철인가. 열두 달 내내 나는 것은 "지금이 제철"이라 알릴 게 없어 false. */
export const isInSeason = (p: ProductLike, month: number) => p.months.includes(month) && !isAllYear(p);

export type FoodLink<P extends ProductLike> = { food: string; products: { product: P; inSeason: boolean }[] };

/** 술 하나의 안주마다 이어진 특산품(없으면 빈 목록)과 그 달 제철 여부. 안주 순서는 그대로. */
export function foodLinks<P extends ProductLike>(drink: DrinkLike, products: P[], month: number): FoodLink<P>[] {
  return drink.pairing.map((food) => ({
    food,
    products: matchProducts(food, products).map((product) => ({ product, inSeason: isInSeason(product, month) })),
  }));
}

/** 특산품 하나와 어울리는 술(안주 중 하나라도 그 특산품과 이어지면). 술의 원래 순서. */
export function drinksForProduct<D extends DrinkLike>(product: ProductLike, drinks: D[]): D[] {
  return drinks.filter((d) => d.pairing.some((food) => matchProducts(food, [product]).length > 0));
}

export type BestPair<P extends ProductLike, D extends DrinkLike> = { product: P; drink: D; food: string };

/** 고른 달의 추천 조합: 그 달 제철인 특산품마다 어울리는 첫 술 하나. 술이 없는 특산품은 뺍니다. limit 개까지. */
export function bestPairs<P extends ProductLike, D extends DrinkLike>(products: P[], drinks: D[], month: number, limit = 4): BestPair<P, D>[] {
  const pairs: BestPair<P, D>[] = [];
  for (const product of products) {
    if (!isInSeason(product, month)) continue;
    for (const drink of drinks) {
      const food = drink.pairing.find((f) => matchProducts(f, [product]).length > 0);
      if (food !== undefined) {
        pairs.push({ product, drink, food });
        break; // 특산품마다 하나
      }
    }
    if (pairs.length >= limit) break;
  }
  return pairs;
}

/** 그 특산품이 제철인 달 중 보여 줄 달: 고른 달이 제철이면 그대로, 아니면 제철의 첫 달. 제철이 없으면 고른 달. */
export function monthToShow(product: ProductLike, month: number): number {
  if (product.months.includes(month) || product.months.length === 0) return month;
  return Math.min(...product.months);
}
