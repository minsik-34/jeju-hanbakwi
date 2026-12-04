import { afterEach, describe, expect, it, vi } from "vitest";
import sample from "./sample-spots.json";
import { addLocalFavorite, agreeConsent, deleteChatLog, saveChatLog, createPlan, fetchConsent, fetchGift, fetchSpots, removeLocalFavorite, sendChatMessage, withdrawConsent } from "./api";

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

describe("개인정보 동의", () => {
  const json = (body: unknown, status = 200) =>
    Promise.resolve(new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } }));

  it("동의 상태를 로그인 토큰과 함께 묻는다", async () => {
    const request = vi.fn(() => json({ version: "2026-12-04", agreed: false, agreed_at: null }));
    vi.stubGlobal("fetch", request);

    const status = await fetchConsent("token-1");

    expect(status.agreed).toBe(false);
    expect(request).toHaveBeenCalledWith(
      expect.stringContaining("/me/consent"),
      expect.objectContaining({ headers: expect.objectContaining({ Authorization: "Bearer token-1" }) }),
    );
  });

  it("동의할 때 버전과 필수 두 항목을 true 로 보낸다", async () => {
    const request = vi.fn((...args: [RequestInfo | URL, RequestInit?]) =>
      json({ version: "2026-12-04", agreed: true, agreed_at: "2026-12-04T01:00:00Z", called: args.length }),
    );
    vi.stubGlobal("fetch", request);

    await agreeConsent("token-1", "2026-12-04");

    const init = request.mock.calls[0][1];
    expect(init?.method).toBe("POST");
    expect(JSON.parse(String(init?.body))).toEqual({ version: "2026-12-04", agree_privacy: true, over_14: true });
  });

  it("동의서가 바뀌었으면(409) 서버 설명을 그대로 오류로 낸다", async () => {
    vi.stubGlobal("fetch", vi.fn(() => json({ detail: "동의서가 바뀌었어요." }, 409)));
    await expect(agreeConsent("t", "old")).rejects.toMatchObject({ status: 409, message: "동의서가 바뀌었어요." });
  });

  it("철회는 본문 없는 204 를 받아도 오류가 아니다", async () => {
    const request = vi.fn(() => Promise.resolve(new Response(null, { status: 204 })));
    vi.stubGlobal("fetch", request);
    await expect(withdrawConsent("t")).resolves.toBeUndefined();
    expect(request).toHaveBeenCalledWith(expect.stringContaining("/me/consent"), expect.objectContaining({ method: "DELETE" }));
  });
});

describe("fetchGift", () => {
  it("고른 값을 쿼리로 실어 선물 조합을 불러온다", async () => {
    const body = { notice: "안내", month: 12, note: "가격은 자료에 없어", items: [] };
    const request = vi.fn((input: RequestInfo | URL) => {
      void input;
      return Promise.resolve(new Response(JSON.stringify(body), { status: 200, headers: { "Content-Type": "application/json" } }));
    });
    vi.stubGlobal("fetch", request);

    const result = await fetchGift({ budget: "mid", recipient: "부모님", drink: true, month: 12 });

    expect(result.note).toBe("가격은 자료에 없어");
    const url = decodeURIComponent(String(request.mock.calls[0][0]));
    expect(url).toContain("/local/gift?budget=mid&recipient=부모님&drink=true&month=12");
  });
});

describe("술 · 특산품 찜", () => {
  it("추가는 토큰과 종류 · id 를 보내고, 빼기는 204 를 오류 없이 받는다", async () => {
    const request = vi.fn((input: RequestInfo | URL, init?: RequestInit) => {
      void input;
      const status = init?.method === "DELETE" ? 204 : 201;
      return Promise.resolve(new Response(status === 204 ? null : JSON.stringify({ type: "drink", id: "omegi" }), { status }));
    });
    vi.stubGlobal("fetch", request);

    await addLocalFavorite("token", "drink", "omegi");
    await removeLocalFavorite("token", "drink", "omegi");

    const [addUrl, addInit] = request.mock.calls[0];
    expect(String(addUrl)).toContain("/me/local-favorites");
    expect(JSON.parse(String(addInit?.body))).toEqual({ type: "drink", id: "omegi" });
    expect((addInit?.headers as Record<string, string>).Authorization).toBe("Bearer token");
    expect(String(request.mock.calls[1][0])).toContain("/me/local-favorites/drink/omegi");
  });

  it("빼기가 실패하면 ApiError", async () => {
    vi.stubGlobal("fetch", vi.fn(() => Promise.resolve(new Response(null, { status: 401 }))));
    await expect(removeLocalFavorite("token", "product", "x")).rejects.toThrow("찜을 빼지 못했어요");
  });
});

describe("저장한 상담 기록", () => {
  it("저장은 대화 글을 보내고, 지우기 실패는 서버가 적은 이유를 보여 준다", async () => {
    const request = vi.fn((input: RequestInfo | URL, init?: RequestInit) => {
      void input;
      if (init?.method === "DELETE") {
        return Promise.resolve(new Response(JSON.stringify({ detail: "저장한 대화를 찾을 수 없어요." }), { status: 404 }));
      }
      return Promise.resolve(new Response(JSON.stringify({ id: 1, title: "질문", created_at: "2026-12-04T00:00:00Z" }), { status: 201 }));
    });
    vi.stubGlobal("fetch", request);

    const saved = await saveChatLog("token", [{ role: "user", content: "질문" }, { role: "assistant", content: "답" }]);
    expect(saved.id).toBe(1);
    const [url, init] = request.mock.calls[0];
    expect(String(url)).toContain("/me/chats");
    expect(JSON.parse(String(init?.body)).messages).toHaveLength(2);

    await expect(deleteChatLog("token", 9)).rejects.toThrow("저장한 대화를 찾을 수 없어요.");
    expect(String(request.mock.calls[1][0])).toContain("/me/chats/9");
  });
});
