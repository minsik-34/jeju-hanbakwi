import { describe, expect, it } from "vitest";
import { bestPairs, drinksForProduct, foodLinks, isInSeason, matchProducts, monthToShow, productCore } from "./pairing";

const all = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];
const products = [
  { id: "okdom", name: "옥돔", months: [12, 1, 2, 3] },
  { id: "blackpork", name: "흑돼지", months: all },
  { id: "buckwheat", name: "메밀", months: [9, 10, 11] },
  { id: "tea", name: "녹차 (햇차)", months: [4, 5] },
  { id: "garlic", name: "대정 마늘", months: [5, 6] },
  { id: "mom", name: "모자반 (몸)", months: [3, 4] },
  { id: "pi", name: "무", months: [11] }, // 한 글자 이름은 연결하지 않음
];
const drinks = [
  { id: "omegi", name: "오메기술", pairing: ["옥돔구이", "빙떡"] },
  { id: "gosori", name: "고소리술", pairing: ["흑돼지 구이", "돔베고기"] },
  { id: "wine", name: "감귤 와인", pairing: ["회", "샐러드"] },
  { id: "makgeolli", name: "제주 막걸리", pairing: ["해물파전", "몸국"] },
];

describe("productCore", () => {
  it("괄호 안 별명과 공백을 뺀다", () => {
    expect(productCore("녹차 (햇차)")).toBe("녹차");
    expect(productCore("대정 마늘")).toBe("대정마늘");
  });
});

describe("matchProducts", () => {
  it("안주 글자에 특산품 이름이 들어 있으면 이어진다", () => {
    expect(matchProducts("옥돔구이", products).map((p) => p.id)).toEqual(["okdom"]);
    expect(matchProducts("흑돼지 구이", products).map((p) => p.id)).toEqual(["blackpork"]);
  });
  it("별칭 표로 같은 재료를 잇는다(빙떡-메밀, 몸국-모자반, 돔베고기-흑돼지)", () => {
    expect(matchProducts("빙떡", products).map((p) => p.id)).toEqual(["buckwheat"]);
    expect(matchProducts("몸국", products).map((p) => p.id)).toEqual(["mom"]);
    expect(matchProducts("돔베고기", products).map((p) => p.id)).toEqual(["blackpork"]);
  });
  it("너무 일반적인 말 · 한 글자 이름은 잇지 않는다", () => {
    expect(matchProducts("회", products)).toEqual([]);
    expect(matchProducts("샐러드", products)).toEqual([]);
    expect(matchProducts("무침", products)).toEqual([]); // "무" 한 글자 특산품과 우연히 겹치지 않음
  });
});

describe("isInSeason", () => {
  it("그 달 제철만, 연중은 아님", () => {
    expect(isInSeason(products[0], 12)).toBe(true);
    expect(isInSeason(products[0], 6)).toBe(false);
    expect(isInSeason(products[1], 12)).toBe(false);
  });
});

describe("foodLinks", () => {
  it("안주 순서를 지키고, 이어진 특산품과 제철 여부를 붙인다", () => {
    const links = foodLinks(drinks[0], products, 12);
    expect(links.map((l) => l.food)).toEqual(["옥돔구이", "빙떡"]);
    expect(links[0].products.map((x) => [x.product.id, x.inSeason])).toEqual([["okdom", true]]);
    expect(links[1].products.map((x) => [x.product.id, x.inSeason])).toEqual([["buckwheat", false]]);
  });
  it("이어지는 것이 없으면 빈 목록(글자만 보임)", () => {
    expect(foodLinks(drinks[2], products, 12).every((l) => l.products.length === 0)).toBe(true);
  });
});

describe("drinksForProduct", () => {
  it("그 특산품과 이어진 술만, 술의 원래 순서", () => {
    expect(drinksForProduct(products[0], drinks).map((d) => d.id)).toEqual(["omegi"]);
    expect(drinksForProduct(products[1], drinks).map((d) => d.id)).toEqual(["gosori"]);
    expect(drinksForProduct(products[4], drinks)).toEqual([]);
  });
});

describe("bestPairs", () => {
  it("그 달 제철 특산품마다 어울리는 술 하나, 연중은 뺀다", () => {
    const pairs = bestPairs(products, drinks, 12);
    expect(pairs.map((p) => [p.product.id, p.drink.id, p.food])).toEqual([["okdom", "omegi", "옥돔구이"]]);
  });
  it("몸국처럼 별칭으로 이어진 조합도 나오고, 제철에 짝이 없으면 빈 목록", () => {
    expect(bestPairs(products, drinks, 3).map((p) => p.product.id)).toEqual(["okdom", "mom"]);
    expect(bestPairs(products, drinks, 7)).toEqual([]);
  });
  it("limit 개까지만", () => {
    expect(bestPairs(products, drinks, 3, 1)).toHaveLength(1);
  });
});

describe("monthToShow", () => {
  it("고른 달이 제철이면 그대로, 아니면 제철의 첫 달", () => {
    expect(monthToShow(products[0], 1)).toBe(1);
    expect(monthToShow(products[0], 7)).toBe(1); // [12,1,2,3] 중 가장 작은 달
    expect(monthToShow(products[2], 1)).toBe(9);
    expect(monthToShow({ id: "x", name: "x", months: [] }, 5)).toBe(5);
  });
});
