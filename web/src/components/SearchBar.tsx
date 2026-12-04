"use client";

// 알약 모양 검색바. 확인(엔터)을 누르면 onSearch 로 글자를 넘깁니다.
import { useState } from "react";
import { Search } from "lucide-react";
import { spot } from "@/lib/i18n/spot";
import { useT } from "@/lib/i18n/useLang";

type Props = { initial?: string; onSearch: (q: string) => void; placeholder?: string };

export function SearchBar({ initial = "", onSearch, placeholder }: Props) {
  const t = useT(spot);
  const [text, setText] = useState(initial);

  return (
    <form
      role="search"
      onSubmit={(event) => {
        event.preventDefault(); // 페이지가 새로고침되지 않게 막기
        onSearch(text.trim());
      }}
      className="flex items-center gap-2 rounded-pill border border-line bg-surface py-1.5 pl-4 pr-1.5 shadow-sm"
    >
      <Search size={18} className="text-muted" aria-hidden="true" />
      <input
        type="search"
        value={text}
        onChange={(event) => setText(event.target.value)}
        placeholder={placeholder ?? t("searchPlaceholder")}
        aria-label={t("searchLabel")}
        className="min-w-0 flex-1 bg-transparent py-1.5 text-sm outline-none placeholder:text-muted"
      />
      <button
        type="submit"
        className="rounded-pill bg-primary px-4 py-2 text-sm font-semibold text-white hover:bg-primary-dark"
      >
        {t("searchButton")}
      </button>
    </form>
  );
}
