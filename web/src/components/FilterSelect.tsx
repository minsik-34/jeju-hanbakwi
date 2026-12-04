"use client";

import { labelFor } from "@/lib/i18n/explore";
import { spot } from "@/lib/i18n/spot";
import { useLang, useT } from "@/lib/i18n/useLang";
import { inputClass } from "./ui";

export function FilterSelect({
  label,
  value,
  options,
  onChange,
}: {
  label: string;
  value: string;
  options: string[];
  onChange: (value: string) => void;
}) {
  const t = useT(spot);
  const lang = useLang();
  return (
    <label className="flex items-center gap-2 text-sm">
      <span>{label}</span>
      <select className={inputClass} value={value} onChange={(event) => onChange(event.target.value)}>
        <option value="">{t("all")}</option>
        {options.map((option) => <option key={option} value={option}>{labelFor(lang, option)}</option>)}
      </select>
    </label>
  );
}
