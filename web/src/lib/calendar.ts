// 제철 달력의 순수 계산. 특산품의 months(제철 달) → 12칸 표. 화면 없이 테스트합니다.
import { MONTHS } from "./local";

export type SeasonRow = {
  id: string;
  name: string;
  kind: string;
  /** cells[0] 은 1월 … cells[11] 은 12월. 제철이면 true */
  cells: boolean[];
  allYear: boolean;
};

/** 특산품 목록을 달력의 한 줄씩으로. 제철 달이 하나도 없는 것도 빈 줄로 남깁니다(빠뜨리지 않음). */
export function seasonRows(products: { id: string; name: string; kind: string; months: number[] }[]): SeasonRow[] {
  return products.map((p) => {
    const cells = MONTHS.map((m) => p.months.includes(m));
    return { id: p.id, name: p.name, kind: p.kind, cells, allYear: cells.every(Boolean) };
  });
}

/** 그 달이 제철인 줄. 연중(열두 달 내내)은 "이번 달 제철" 요약에서 뺍니다(늘 나오는 것이라 알려 줄 게 없음). */
export function inSeason(rows: SeasonRow[], month: number): SeasonRow[] {
  return rows.filter((r) => r.cells[month - 1] && !r.allYear);
}

/** 그 달 제철인 줄을 위로(연중 · 나머지는 원래 순서 그대로). 원래 배열은 바꾸지 않습니다. */
export function sortForMonth(rows: SeasonRow[], month: number): SeasonRow[] {
  const rank = (r: SeasonRow) => (r.cells[month - 1] && !r.allYear ? 0 : 1);
  return rows
    .map((row, index) => ({ row, index }))
    .sort((a, b) => rank(a.row) - rank(b.row) || a.index - b.index)
    .map((x) => x.row);
}

/** 제철이 이어지는 달을 한 구간으로 묶음. [12, 1, 2] 처럼 해를 넘는 겨울도 한 구간. 열두 달 내내면 빈 목록. */
export function seasonSpans(cells: boolean[]): { from: number; to: number }[] {
  if (cells.every(Boolean) || !cells.some(Boolean)) return [];
  // 12월 → 1월로 이어지는지 보려고, 쉬는 달(false)을 찾아 거기서부터 돌아가며 훑습니다.
  const start = cells.findIndex((c) => !c);
  const spans: { from: number; to: number }[] = [];
  let from: number | null = null;
  for (let i = 1; i <= 12; i++) {
    const idx = (start + i) % 12;
    const month = idx + 1;
    if (cells[idx]) {
      if (from === null) from = month;
    } else if (from !== null) {
      spans.push({ from, to: ((idx + 11) % 12) + 1 });
      from = null;
    }
  }
  return spans;
}
