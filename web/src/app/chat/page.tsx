"use client";

import { useState, type FormEvent } from "react";
import { MessageCircle, Send, Sparkles } from "lucide-react";
import { ConsentForm } from "@/components/ConsentForm";
import { ErrorState } from "@/components/States";
import { card } from "@/components/ui";
import { useAuth } from "@/hooks/useAuth";
import { useChat } from "@/hooks/useChat";
import { useConsent } from "@/hooks/useConsent";
import { BRAND } from "@/lib/brand";

const EXAMPLES = [
  "오메기술과 고소리술의 차이를 알려줘",
  "빙떡과 어울리는 제주 전통주를 추천해 줘",
  "겨울에 나는 제주 특산품은 뭐야?",
];

export default function ChatPage() {
  const auth = useAuth();

  return (
    <div className="mx-auto flex min-h-[calc(100dvh-10rem)] max-w-3xl flex-col gap-5">
      {!auth.ready ? (
        <p role="status" className="text-sm text-muted">로그인 상태를 확인하고 있어요...</p>
      ) : !auth.session ? (
        <section className={`${card} space-y-4 p-6`}>
          <h1 className="text-2xl font-extrabold">로그인 후 상담을 이용할 수 있어요</h1>
          <p className="text-sm leading-relaxed text-muted">
            Google 계정으로 로그인하면 전통주·특산품 상담을 3회 무료로 이용할 수 있습니다.
          </p>
          {!auth.configured && (
            <p role="alert" className="text-sm text-red-800">
              Supabase 로그인이 설정되지 않았어요. 웹 환경변수의 공개 URL과 공개 키를 설정해 주세요.
            </p>
          )}
          {auth.error && <p role="alert" className="text-sm text-red-800">{auth.error}</p>}
          <button
            type="button"
            disabled={!auth.configured}
            onClick={() => void auth.signInWithGoogle()}
            className="rounded-pill bg-primary px-4 py-2 text-sm font-bold text-white disabled:opacity-50"
          >
            Google로 로그인
          </button>
        </section>
      ) : (
        <ConsentGate
          key={auth.session.user.id}
          accessToken={auth.session.access_token}
          onSignOut={auth.signOut}
        />
      )}
    </div>
  );
}

/** 로그인 뒤 동의 여부를 서버에 묻고, 동의 전이면 동의서를, 동의했으면 상담 화면을 보여 줍니다. */
function ConsentGate({ accessToken, onSignOut }: { accessToken: string; onSignOut: () => Promise<void> }) {
  const consent = useConsent(accessToken);

  if (consent.loading && !consent.status) {
    return <p role="status" className="text-sm text-muted">동의 상태를 확인하고 있어요...</p>;
  }
  if (!consent.status) {
    return <ErrorState message={consent.error ?? "동의 상태를 확인하지 못했어요."} onRetry={consent.reload} />;
  }
  if (!consent.status.agreed) {
    return (
      <ConsentForm
        version={consent.status.version}
        saving={consent.saving}
        error={consent.error}
        onAgree={() => void consent.agree()}
        onSignOut={() => void onSignOut()}
      />
    );
  }
  return (
    <ChatConversation
      accessToken={accessToken}
      onSignOut={onSignOut}
      onWithdraw={() => void consent.withdraw()}
      onConsentRequired={consent.reload}
    />
  );
}

function ChatConversation({
  accessToken,
  onSignOut,
  onWithdraw,
  onConsentRequired,
}: {
  accessToken: string;
  onSignOut: () => Promise<void>;
  onWithdraw: () => void;
  onConsentRequired: () => void;
}) {
  const [input, setInput] = useState("");
  const [personalApiKey, setPersonalApiKey] = useState("");
  const { messages, error, loading, freeRemaining, requiresPersonalKey, send, retry } = useChat(
    accessToken,
    onConsentRequired,
  );

  function submit(event: FormEvent) {
    event.preventDefault();
    const question = input.trim();
    if (!question || loading) return;
    void send(question, personalApiKey || undefined);
    setInput("");
  }

  return (
    <>
      <header className={`${card} space-y-3 bg-gradient-to-br from-primary-soft to-surface p-6 sm:p-8`}>
        <div className="inline-flex items-center gap-2 rounded-pill bg-primary/10 px-3 py-1 text-sm font-semibold text-primary-dark">
          <Sparkles size={16} aria-hidden="true" />
          {BRAND.chatIntro}
        </div>
        <div className="flex items-start justify-between gap-3">
          <h1 className="text-2xl font-extrabold sm:text-3xl">{BRAND.chatTitle}</h1>
          <div className="flex shrink-0 gap-3 text-sm">
            <button
              type="button"
              onClick={() => {
                if (window.confirm("동의를 철회하면 AI 상담을 쓸 수 없어요. 철회할까요?")) onWithdraw();
              }}
              className="underline"
            >
              동의 철회
            </button>
            <button type="button" onClick={() => void onSignOut()} className="underline">
              로그아웃
            </button>
          </div>
        </div>
        <p className="text-sm leading-relaxed text-muted">{BRAND.chatDisclaimer}</p>
      </header>
      <p className="text-sm text-muted" role="status">
        무료 상담 남은 횟수: {freeRemaining ?? 3}회
      </p>
      {requiresPersonalKey && (
        <section className={`${card} space-y-2 p-4`}>
          <label htmlFor="personal-gemini-key" className="text-sm font-bold">AI Studio 개인 API 키</label>
          <input
            id="personal-gemini-key"
            type="password"
            autoComplete="off"
            value={personalApiKey}
            onChange={(event) => setPersonalApiKey(event.target.value)}
            className="w-full rounded-card border border-line bg-surface px-3 py-2 text-sm"
          />
          <p className="text-xs text-muted">키는 현재 화면에만 보관하며, 서버에 저장하지 않습니다.</p>
        </section>
      )}

      <section
        aria-label="대화 내용"
        aria-live="polite"
        className={`${card} flex-1 space-y-4 overflow-y-auto p-4 sm:p-6`}
      >
        {messages.length === 0 && (
          <div className="flex max-w-[90%] items-start gap-3">
            <span className="flex size-9 shrink-0 items-center justify-center rounded-full bg-primary/10 text-primary">
              <MessageCircle size={18} aria-hidden="true" />
            </span>
            <p className="rounded-2xl rounded-tl-sm bg-sand px-4 py-3 text-sm leading-relaxed">
              {BRAND.chatGreeting}
            </p>
          </div>
        )}
        {messages.map((message, index) => (
          <div
            key={`${index}-${message.role}`}
            className={`flex ${message.role === "user" ? "justify-end" : "justify-start"}`}
          >
            <p
              className={`max-w-[90%] whitespace-pre-wrap rounded-2xl px-4 py-3 text-sm leading-relaxed sm:max-w-[80%] ${
                message.role === "user"
                  ? "rounded-br-sm bg-primary text-white"
                  : "rounded-bl-sm bg-sand text-ink"
              }`}
            >
              {message.content}
            </p>
          </div>
        ))}
        {loading && (
          <p role="status" className="text-sm text-muted">답변을 생각하고 있어요...</p>
        )}
        {error && (
          <div role="alert" className="flex flex-wrap items-center justify-between gap-3 rounded-card bg-red-50 p-4 text-sm text-red-800">
            <p>{error}</p>
            <button type="button" onClick={() => void retry(personalApiKey || undefined)} className="font-bold underline underline-offset-2">
              다시 보내기
            </button>
          </div>
        )}
      </section>

      {messages.length === 0 && (
        <div className="flex flex-wrap gap-2" aria-label="질문 예시">
          {EXAMPLES.map((example) => (
            <button
              key={example}
              type="button"
              onClick={() => setInput(example)}
              className="rounded-pill border border-line bg-surface px-3 py-2 text-xs font-semibold text-muted transition hover:border-primary hover:text-primary"
            >
              {example}
            </button>
          ))}
        </div>
      )}

      <form onSubmit={submit} className={`${card} flex items-end gap-3 p-3 sm:p-4`}>
        <label className="sr-only" htmlFor="chat-message">질문</label>
        <textarea
          id="chat-message"
          rows={2}
          maxLength={500}
          value={input}
          onChange={(event) => setInput(event.target.value)}
          placeholder="전통주·특산품에 관해 물어보세요"
          className="min-h-12 flex-1 resize-y rounded-card border border-line bg-surface px-3 py-2 text-sm outline-none transition focus:border-secondary"
        />
        <button
          type="submit"
          disabled={loading || !input.trim()}
          aria-label="질문 보내기"
          className="flex size-12 shrink-0 items-center justify-center rounded-full bg-primary text-white transition hover:bg-primary-dark disabled:cursor-not-allowed disabled:opacity-50"
        >
          <Send size={18} aria-hidden="true" />
        </button>
      </form>
    </>
  );
}
