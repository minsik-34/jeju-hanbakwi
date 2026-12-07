"use client";

// 관리자 AI 입력창: 말로 시키면 "이렇게 하겠다"를 먼저 보여 주고, 관리자가 적용을 눌러야 반영됩니다.
import { useState, type FormEvent } from "react";
import { Sparkles } from "lucide-react";
import { useAdminAi } from "@/hooks/useAdminAi";
import { applicableActions, describeAction } from "@/lib/admin";
import { btnOutline, btnPrimary, card } from "../ui";

const EXAMPLE = "예: 서귀포 한라봉을 특산품으로 추가하고 제철은 12~2월로 해줘";

export function AdminAiBox({ accessToken, onApplied }: { accessToken: string; onApplied: () => void }) {
  const [text, setText] = useState("");
  const ai = useAdminAi(accessToken, onApplied);

  function submit(event: FormEvent) {
    event.preventDefault();
    if (text.trim()) void ai.ask(text.trim());
  }

  const ready = ai.plan ? applicableActions(ai.plan.actions).length : 0;
  return (
    <section className={`${card} space-y-3 p-4`} aria-label="AI 에게 시키기">
      <h2 className="flex items-center gap-2 font-bold">
        <Sparkles size={18} aria-hidden="true" /> AI 에게 시키기
      </h2>
      <p className="text-xs text-muted">양조장 · 술 · 특산품만 추가 · 수정 · 숨기기를 시킬 수 있어요. 먼저 미리 보여 드리고, 적용을 눌러야 반영돼요.</p>
      <form onSubmit={submit} className="space-y-2">
        <textarea
          className="w-full rounded-card border border-line bg-surface px-3 py-2 text-sm"
          rows={3}
          maxLength={1000}
          placeholder={EXAMPLE}
          aria-label="AI 에게 시킬 내용"
          value={text}
          onChange={(e) => setText(e.target.value)}
        />
        <button type="submit" className={btnPrimary} disabled={ai.busy || !text.trim()}>
          {ai.busy && !ai.plan ? "AI 가 생각하는 중..." : "미리보기"}
        </button>
      </form>

      {ai.error && (
        <p role="alert" className="text-sm text-red-800">
          {ai.error}
        </p>
      )}

      {ai.plan && (
        <div className="space-y-3" role="region" aria-label="미리보기">
          <p className="text-sm font-semibold">{ai.plan.message}</p>
          {ai.plan.actions.length === 0 ? (
            <p className="text-sm text-muted">할 일을 찾지 못했어요. 다르게 말해 보세요.</p>
          ) : (
            <ul className="space-y-2">
              {ai.plan.actions.map((action, i) => {
                const view = describeAction(action);
                return (
                  <li key={i} className={`rounded-card border p-3 text-sm ${action.problem ? "border-red-300 bg-red-50" : "border-line bg-sand"}`}>
                    <p className="font-semibold">{view.title}</p>
                    {view.lines.map((line) => (
                      <p key={line} className="text-muted">
                        {line}
                      </p>
                    ))}
                    {action.reason && <p className="text-xs text-muted">이유: {action.reason}</p>}
                    {action.problem && <p className="mt-1 text-red-800">적용할 수 없어요: {action.problem}</p>}
                  </li>
                );
              })}
            </ul>
          )}
          <div className="flex gap-2">
            <button type="button" className={btnPrimary} onClick={() => void ai.apply()} disabled={ai.busy || ready === 0}>
              {ai.busy ? "적용하는 중..." : `적용 (${ready}개)`}
            </button>
            <button type="button" className={btnOutline} onClick={ai.cancel} disabled={ai.busy}>
              취소
            </button>
          </div>
        </div>
      )}

      {ai.results && (
        <div role="status" className="space-y-1 text-sm">
          {ai.results.map((r, i) => (
            <p key={i} className={r.ok ? "font-semibold text-secondary" : "text-red-800"}>
              {r.ok ? "✓" : "✗"} {r.message}
            </p>
          ))}
          <button type="button" className={btnOutline} onClick={ai.cancel}>
            닫기
          </button>
        </div>
      )}
    </section>
  );
}
