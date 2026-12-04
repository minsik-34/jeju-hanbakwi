import { afterEach, describe, expect, it, vi } from "vitest";
import sample from "./sample-spots.json";
import { createPlan, fetchSpots, sendChatMessage } from "./api";

afterEach(() => vi.unstubAllGlobals());

describe("fetchSpots", () => {
  it("여러 쪽에 나뉜 관광지 전체를 불러온다", async () => {
    const all = Array.from({ length: 68 }, (_, index) => ({ ...sample[0], id: index + 1 }));
    const request = vi.fn((input: RequestInfo | URL) => {
      const page = String(input).includes("page=1") ? 1 : 2;
      const items = all.slice((page - 1) * 50, page * 50);
      return Promise.resolve(
        new Response(JSON.stringify({ items, total: all.length, page, size: 50 }), {
          status: 200,
          headers: { "Content-Type": "application/json" },
        }),
      );
    });
    vi.stubGlobal("fetch", request);

    const spots = await fetchSpots();

    expect(spots).toHaveLength(68);
    expect(request).toHaveBeenCalledTimes(2);
  });
});

describe("createPlan", () => {
  it("일정 요청을 서버에 보내고 응답을 반환한다", async () => {
    const body = {
      mode: "rule",
      answer: "바다와 숲을 둘러보는 일정이에요.",
      itinerary: [
        {
          day: 1,
          date: "2026-12-03",
          weather: null,
          items: [{ time: "오전", spot_id: 1, title: "성산일출봉", reason: "바다 풍경을 즐겨요." }],
        },
      ],
      sources: [sample[0]],
    };
    const request = vi.fn(() =>
      Promise.resolve(new Response(JSON.stringify(body), { status: 200 })),
    );
    vi.stubGlobal("fetch", request);

    const result = await createPlan({
      message: "부모님과 바다 여행",
      days: 1,
      companions: "부모님",
      start_date: "2026-12-03",
    });

    expect(request).toHaveBeenCalledWith(
      expect.stringContaining("/agent/plan"),
      expect.objectContaining({
        method: "POST",
        headers: { Accept: "application/json", "Content-Type": "application/json" },
      }),
    );
    expect(result.mode).toBe("rule");
    expect(result.itinerary[0].items[0].spot_id).toBe(1);
  });
});

describe("sendChatMessage", () => {
  it("대화 기록을 챗봇 API에 보내고 답변을 반환한다", async () => {
    const request = vi.fn(() =>
      Promise.resolve(
        new Response(JSON.stringify({ answer: "오메기술은 빙떡과 잘 어울려요.", free_remaining: 2, used_personal_key: false }), {
          status: 200,
        }),
      ),
    );
    vi.stubGlobal("fetch", request);

    const result = await sendChatMessage({
      messages: [
        { role: "user", content: "오메기술과 고소리술은 어떻게 달라?" },
        { role: "assistant", content: "등록된 맛과 도수를 비교해 볼게요." },
        { role: "user", content: "빙떡과 어울리는 술은?" },
      ],
    }, "test-user-token", "private-user-key");

    expect(request).toHaveBeenCalledWith(
      expect.stringContaining("/agent/chat"),
      expect.objectContaining({
        method: "POST",
        headers: {
          Accept: "application/json",
          "Content-Type": "application/json",
          Authorization: "Bearer test-user-token",
          "X-Gemini-Api-Key": "private-user-key",
        },
        body: JSON.stringify({
          messages: [
            { role: "user", content: "오메기술과 고소리술은 어떻게 달라?" },
            { role: "assistant", content: "등록된 맛과 도수를 비교해 볼게요." },
            { role: "user", content: "빙떡과 어울리는 술은?" },
          ],
        }),
      }),
    );
    expect(result.answer).toBe("오메기술은 빙떡과 잘 어울려요.");
    expect(result.free_remaining).toBe(2);
    expect(result.used_personal_key).toBe(false);
  });
});
