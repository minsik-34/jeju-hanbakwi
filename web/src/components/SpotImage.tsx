"use client";

// 관광지 사진. 주소가 없거나(null) 불러오기에 실패하면 테마 색의 "대체 그림"을 보여 줍니다.
import { useState } from "react";
import { Mountain, Sun, Waves, type LucideIcon } from "lucide-react";
import { spot } from "@/lib/i18n/spot";
import { useT } from "@/lib/i18n/useLang";
import { pickFallbackTone, type FallbackTone } from "@/lib/format";

const TONES: Record<FallbackTone, { bg: string; Icon: LucideIcon }> = {
  sea: { bg: "bg-linear-to-br from-tone-sea-from to-tone-sea-to text-secondary", Icon: Waves },
  green: { bg: "bg-linear-to-br from-tone-green-from to-tone-green-to text-moss", Icon: Mountain },
  sand: { bg: "bg-linear-to-br from-tone-sand-from to-tone-sand-to text-primary-dark", Icon: Sun },
};

type Props = {
  imageUrl: string | null;
  title: string;
  tags: string[];
  className?: string; // 크기·비율은 부르는 쪽에서 정합니다
};

export function SpotImage({ imageUrl, title, tags, className = "" }: Props) {
  const t = useT(spot);
  // "어떤 주소가 실패했는지"를 기억해 두면, 주소가 바뀔 때 따로 초기화하지 않아도 됩니다.
  const [failedUrl, setFailedUrl] = useState<string | null>(null);

  if (imageUrl && failedUrl !== imageUrl) {
    return (
      <img
        src={imageUrl}
        alt={title}
        loading="lazy"
        onError={() => setFailedUrl(imageUrl)}
        className={`object-cover ${className}`}
      />
    );
  }

  const { bg, Icon } = TONES[pickFallbackTone(tags)];
  return (
    <div role="img" aria-label={t("noPhoto", { title })} className={`flex items-center justify-center ${bg} ${className}`}>
      <Icon size={36} aria-hidden="true" />
    </div>
  );
}
