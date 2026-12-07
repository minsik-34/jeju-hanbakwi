"use client";

// 한 종류(양조장 · 술 · 특산품 · 관광지 · 사용자)의 목록: 검색 → 거르기 → 카드 목록 → 더 보기.
// 표 대신 카드로 그려 휴대폰 폭에서도 넘치지 않습니다.
import { useState, type FormEvent } from "react";
import { useAdminActions, useAdminList } from "@/hooks/useAdmin";
import { hasLocalTheme, isEditable, itemMeta, itemTitle } from "@/lib/admin";
import type { AdminItem, AdminKind } from "@/lib/types";
import { Empty, ErrorState, Loading } from "../States";
import { btnOutline, btnPrimary, card, inputClass } from "../ui";
import { AdminForm } from "./AdminForm";

type Edit = { item: AdminItem | null } | null; // null = 닫힘, item null = 새로 만들기

export function AdminPanel({ accessToken, kind }: { accessToken: string; kind: AdminKind }) {
  const [text, setText] = useState("");
  const [q, setQ] = useState("");
  const [flag, setFlag] = useState<boolean | undefined>(undefined);
  const [edit, setEdit] = useState<Edit>(null);
  const list = useAdminList(accessToken, kind, q, flag);
  const actions = useAdminActions(accessToken, kind, list.refresh);
  const flagLabel = kind === "users" ? "정지" : "숨김";

  function search(event: FormEvent) {
    event.preventDefault();
    setQ(text.trim());
  }

  async function save(payload: Record<string, unknown>) {
    if (await actions.save(edit?.item?.id ?? null, payload)) setEdit(null);
  }

  function suspend(item: AdminItem) {
    const reason = item.suspended ? "" : window.prompt("정지 이유를 적어 주세요(비워도 됩니다).");
    if (reason === null) return; // 취소
    void actions.toggleSuspend(item, reason);
  }

  return (
    <section className="space-y-4">
      <form onSubmit={search} className="flex flex-wrap gap-2" role="search">
        <input
          className={`${inputClass} min-w-0 flex-1`}
          placeholder={kind === "users" ? "이메일로 찾기" : kind === "reviews" ? "후기 글 · 관광지 이름으로 찾기" : "이름으로 찾기"}
          aria-label="검색"
          value={text}
          onChange={(e) => setText(e.target.value)}
        />
        <button type="submit" className={btnOutline}>
          검색
        </button>
        <select
          aria-label="거르기"
          className="rounded-pill border border-line bg-surface px-3 py-2 text-sm"
          value={flag === undefined ? "" : String(flag)}
          onChange={(e) => setFlag(e.target.value === "" ? undefined : e.target.value === "true")}
        >
          <option value="">전체</option>
          <option value="true">{flagLabel}만</option>
          <option value="false">{flagLabel} 아닌 것만</option>
        </select>
        {isEditable(kind) && (
          <button type="button" className={btnPrimary} onClick={() => setEdit({ item: null })}>
            새로 만들기
          </button>
        )}
      </form>

      {edit && isEditable(kind) && (
        <AdminForm
          key={edit.item ? String(edit.item.id) : "new"}
          kind={kind}
          item={edit.item}
          busy={actions.busy}
          error={actions.error}
          onSave={(payload) => void save(payload)}
          onCancel={() => setEdit(null)}
        />
      )}

      {actions.notice && (
        <p role="status" className="text-sm font-semibold text-secondary">
          {actions.notice}
        </p>
      )}
      {!edit && actions.error && (
        <p role="alert" className="text-sm text-red-800">
          {actions.error}
        </p>
      )}

      {list.loading ? (
        <Loading />
      ) : list.error ? (
        <ErrorState message={list.error} onRetry={list.retry} />
      ) : list.items.length === 0 ? (
        <Empty title="맞는 항목이 없어요" hint="검색어나 거르기를 바꿔 보세요." />
      ) : (
        <>
          <p className="text-sm text-muted">총 {list.total}건</p>
          <ul className="grid gap-3 md:grid-cols-2">
            {list.items.map((item) => (
              <li key={String(item.id)} className={`${card} flex flex-col gap-3 p-4`}>
                <div className="min-w-0">
                  <p className="break-words font-bold">
                    {itemTitle(kind, item)}
                    {(item.hidden || item.suspended) && (
                      <span className="ml-2 rounded-pill bg-primary-soft px-2 py-0.5 text-xs font-semibold text-primary-dark">
                        {flagLabel}
                      </span>
                    )}
                    {kind === "spots" && hasLocalTheme(item) && (
                      <span className="ml-2 rounded-pill bg-secondary-soft px-2 py-0.5 text-xs font-semibold text-secondary">술·특산품</span>
                    )}
                  </p>
                  <p className="break-words text-sm text-muted">{itemMeta(kind, item)}</p>
                </div>
                <div className="flex flex-wrap gap-2">
                  {isEditable(kind) && (
                    <button type="button" className={btnOutline} disabled={actions.busy} onClick={() => setEdit({ item })}>
                      고치기
                    </button>
                  )}
                  {kind !== "users" && (
                    <button type="button" className={btnOutline} disabled={actions.busy} onClick={() => void actions.toggleHidden(item)}>
                      {item.hidden ? "다시 보이기" : "숨기기"}
                    </button>
                  )}
                  {kind === "spots" && (
                    <button type="button" className={btnOutline} disabled={actions.busy} onClick={() => void actions.toggleTheme(item)}>
                      {hasLocalTheme(item) ? "주제 태그 끄기" : "주제 태그 켜기"}
                    </button>
                  )}
                  {kind === "users" && (
                    <button type="button" className={btnOutline} disabled={actions.busy} onClick={() => suspend(item)}>
                      {item.suspended ? "정지 풀기" : "정지"}
                    </button>
                  )}
                </div>
              </li>
            ))}
          </ul>
          {list.moreError && (
            <p role="alert" className="text-center text-sm text-red-800">
              {list.moreError}
            </p>
          )}
          {list.hasMore && (
            <div className="text-center">
              <button type="button" className={btnOutline} onClick={list.loadMore} disabled={list.loadingMore}>
                {list.loadingMore ? "불러오는 중..." : "더 보기"}
              </button>
            </div>
          )}
        </>
      )}
    </section>
  );
}
