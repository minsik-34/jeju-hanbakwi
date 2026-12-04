import type { Metadata } from "next";
import { card } from "@/components/ui";
import { BRAND } from "@/lib/brand";

export const metadata: Metadata = { title: `개인정보 처리방침 - ${BRAND.name}` };

// docs/privacy-policy.md 와 같은 내용입니다. 한쪽을 고치면 다른 쪽도 함께 고칩니다.
const SECTIONS: { title: string; items: string[] }[] = [
  {
    title: "1. 수집하는 항목과 방법",
    items: [
      "Google 로그인(가입): 이메일, 이름, 프로필 사진 주소, Google 계정 식별값 — Supabase Auth 가 받습니다.",
      "동의할 때: 동의한 동의서 버전, 동의 시각",
      "AI 상담을 쓸 때: 사용자별 무료 상담 횟수, 최근 1분 요청 수",
      "술·특산품을 찜할 때: 찜한 술·특산품, 찜한 시각",
      "상담 화면에서 \"대화 저장\"을 누를 때: 그 대화의 글(질문·답), 저장 시각",
      "서비스 이용 중: 접속 기록(IP, 요청 시각)이 서버·호스팅 업체 로그에 자동으로 남습니다.",
      "상담 대화는 자동으로 저장하지 않습니다. \"대화 저장\"을 누른 대화만 저장합니다. 개인 Gemini 키는 저장하지 않습니다.",
      "로그인 없이 쓰는 기능(관광지·술·특산품 보기, AI 플래너)에서는 개인정보를 받지 않습니다.",
    ],
  },
  {
    title: "2. 이용 목적",
    items: ["로그인 사용자 구별, 무료 상담 횟수 관리, 과도한 요청 막기", "제주 전통주·특산품 AI 상담 제공, 찜한 것과 저장한 상담 기록 다시 보기", "오류 확인과 보안 대응"],
  },
  {
    title: "3. 보관 기간",
    items: [
      "계정 정보·동의 기록·상담 횟수·찜: 탈퇴(계정 삭제)할 때까지",
      "저장한 상담 기록: 이용자가 지우거나, 동의를 철회하거나, 탈퇴할 때까지 — 그때 바로 지웁니다.",
      "접속 기록: 호스팅 업체(Vercel·Supabase)가 정한 기간",
    ],
  },
  {
    title: "4. 처리를 맡기는 곳 (국외 이전 포함)",
    items: [
      "Supabase Inc. — 로그인, DB 보관 (미국)",
      "Vercel Inc. — 웹·서버 호스팅 (미국)",
      "Google LLC — Google 로그인, Gemini AI 답변 생성(상담 내용 전송) (미국)",
      "위 목적 밖으로 개인정보를 다른 곳에 주거나 팔지 않습니다.",
    ],
  },
  {
    title: "5. 이용자의 권리",
    items: [
      "언제든지 상담 화면의 \"동의 철회\"로 동의를 철회할 수 있습니다. 철회하면 AI 상담과 대화 저장을 쓸 수 없고, 저장한 상담 기록은 모두 지워집니다.",
      "저장한 상담 기록과 찜은 화면에서 직접 보고 지울 수 있습니다.",
      "개인정보 열람·정정·삭제(탈퇴)를 요청할 수 있습니다.",
      "만 14세 미만은 가입할 수 없습니다. 술 정보는 만 19세 이상을 위한 것입니다.",
    ],
  },
  {
    title: "6. 안전하게 지키는 방법",
    items: [
      "DB 는 행 단위 보안(RLS)으로 웹·앱의 공개 키로는 읽을 수 없고, 서버만 비밀 키로 접근합니다.",
      "비밀 키는 서버 설정 파일에만 두고, 통신은 HTTPS 로 암호화합니다.",
    ],
  },
  {
    title: "7. 개인정보 보호 책임자",
    items: ["제주 한 모금 개발자 (수업 프로젝트) — GitHub 저장소 이슈로 연락해 주세요."],
  },
  {
    title: "8. 바뀌는 경우",
    items: ["처리방침이 바뀌면 시행 7일 전에 화면으로 알리고, 동의서 버전을 올려 다시 동의를 받습니다."],
  },
];

export default function PrivacyPage() {
  return (
    <article className="mx-auto max-w-3xl space-y-5">
      <header className="space-y-2">
        <h1 className="text-2xl font-extrabold sm:text-3xl">개인정보 처리방침</h1>
        <p className="text-sm text-muted">시행일 2026-12-04 · {BRAND.name}</p>
        <p className="rounded-card bg-sand p-3 text-sm text-muted">
          수업용 프로젝트에서 만든 간단한 처리방침입니다. 실제 서비스로 운영하기 전에는 전문가 검토가 필요합니다.
        </p>
      </header>
      {SECTIONS.map((section) => (
        <section key={section.title} className={`${card} space-y-2 p-5`}>
          <h2 className="font-bold">{section.title}</h2>
          <ul className="list-disc space-y-1 pl-5 text-sm leading-relaxed text-muted">
            {section.items.map((item) => (
              <li key={item}>{item}</li>
            ))}
          </ul>
        </section>
      ))}
      <p className="text-sm">
        전체 문서:{" "}
        <a
          href="https://github.com/minsik-34/jeju-hanbakwi/blob/my-jeju/docs/privacy-policy.md"
          target="_blank"
          rel="noreferrer"
          className="font-bold text-primary underline underline-offset-2"
        >
          docs/privacy-policy.md
        </a>
      </p>
    </article>
  );
}
