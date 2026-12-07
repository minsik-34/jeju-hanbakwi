"use client";

// 양조장 · 술 · 특산품을 만들고 고치는 입력 칸. 칸 정의와 값 변환은 lib/admin.ts 에 있습니다.
import { useState, type FormEvent } from "react";
import { FIELDS, buildPayload, emptyForm, formFromItem, type EditableKind } from "@/lib/admin";
import type { AdminItem } from "@/lib/types";
import { btnOutline, btnPrimary, card } from "../ui";

const input = "w-full rounded-card border border-line bg-surface px-3 py-2 text-sm";

export function AdminForm({
  kind,
  item,
  busy,
  error,
  onSave,
  onCancel,
}: {
  kind: EditableKind;
  item: AdminItem | null; // null = 새로 만들기
  busy: boolean;
  error: string | null;
  onSave: (payload: Record<string, unknown>) => void;
  onCancel: () => void;
}) {
  const [form, setForm] = useState(() => (item ? formFromItem(kind, item) : emptyForm(kind)));
  const [localError, setLocalError] = useState<string | null>(null);

  function submit(event: FormEvent) {
    event.preventDefault();
    const result = buildPayload(kind, form);
    if (!result.ok) return setLocalError(result.error);
    setLocalError(null);
    onSave(result.payload);
  }

  const shown = localError ?? error;
  return (
    <form onSubmit={submit} className={`${card} space-y-3 p-4`} aria-label={item ? "고치기" : "새로 만들기"}>
      <h2 className="font-bold">{item ? "고치기" : "새로 만들기"}</h2>
      <div className="grid gap-3 sm:grid-cols-2">
        {FIELDS[kind].map((f) => (
          <label key={f.name} className={`block text-sm ${f.type === "textarea" ? "sm:col-span-2" : ""}`}>
            <span className="font-semibold">
              {f.label}
              {f.required && <span className="text-primary"> *</span>}
            </span>
            {f.type === "textarea" ? (
              <textarea className={input} rows={3} value={form[f.name]} onChange={(e) => setForm({ ...form, [f.name]: e.target.value })} />
            ) : f.type === "select" ? (
              <select className={input} value={form[f.name]} onChange={(e) => setForm({ ...form, [f.name]: e.target.value })}>
                {f.options?.map((o) => (
                  <option key={o}>{o}</option>
                ))}
              </select>
            ) : (
              <input
                className={input}
                inputMode={f.type === "number" ? "decimal" : undefined}
                value={form[f.name]}
                onChange={(e) => setForm({ ...form, [f.name]: e.target.value })}
              />
            )}
            {f.hint && <span className="block text-xs text-muted">{f.hint}</span>}
          </label>
        ))}
      </div>
      {shown && (
        <p role="alert" className="text-sm text-red-800">
          {shown}
        </p>
      )}
      <div className="flex gap-2">
        <button type="submit" className={btnPrimary} disabled={busy}>
          {busy ? "저장하는 중..." : "저장"}
        </button>
        <button type="button" className={btnOutline} onClick={onCancel} disabled={busy}>
          취소
        </button>
      </div>
    </form>
  );
}
