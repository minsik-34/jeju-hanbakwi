import type { Metadata } from "next";

// 화면 파일(page.tsx)이 "use client" 라서, 제목·설명은 이 layout 에서 지정합니다.
export const metadata: Metadata = {
  title: "제주 술 · 특산품",
  description: "이달의 꽃과 제철 특산품, 제주 전통주와 양조장을 알아보세요.",
};

export default function Layout({ children }: { children: React.ReactNode }) {
  return children;
}
