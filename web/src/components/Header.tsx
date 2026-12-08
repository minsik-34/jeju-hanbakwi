"use client";

// 넓은 화면: 위쪽 메뉴 / 768px 미만: 아래쪽 탭 3개
import Link from "next/link";
import { usePathname } from "next/navigation";
import { useEffect } from "react";
import {
  Compass,
  Globe,
  Bookmark,
  Heart,
  Home,
  LogIn,
  LogOut,
  MapPin,
  MessageCircle,
  Sparkles,
  Wine,
  type LucideIcon,
} from "lucide-react";
import { useAuth } from "@/hooks/useAuth";
import { BRAND, NAV_ITEMS } from "@/lib/brand";
import { common } from "@/lib/i18n/common";
import { favorites } from "@/lib/i18n/favorites";
import { trips } from "@/lib/i18n/trips";
import { isLang, LANGS } from "@/lib/i18n/core";
import { setLang, useLang, useT } from "@/lib/i18n/useLang";

const ICONS: Record<(typeof NAV_ITEMS)[number]["icon"], LucideIcon> = {
  home: Home,
  compass: Compass,
  sparkles: Sparkles,
  message: MessageCircle,
  wine: Wine,
};

// 메뉴 글자는 언어별 사전(common)에서 가져옵니다.
const NAV_KEYS = {
  "/": "navHome",
  "/explore": "navExplore",
  "/planner": "navPlanner",
  "/chat": "navChat",
  "/local": "navLocal",
} as const;

// 머리글 오른쪽 버튼. 휴대폰에서도 한 줄에 들어가도록 좁은 화면에서는 여백을 줄이고 줄바꿈을 막습니다.
const HEADER_BUTTON =
  "flex shrink-0 items-center gap-1.5 whitespace-nowrap rounded-pill border border-line bg-surface px-2.5 py-1.5 text-sm font-semibold text-ink hover:bg-sand sm:px-3";
// 버튼 글자는 자리가 넉넉한 폭(640~767px, 1024px 이상)에서만 보이고, 나머지는 아이콘 + aria-label 로 알립니다.
const BUTTON_TEXT = "hidden sm:inline md:hidden lg:inline";

// 지금 주소가 메뉴의 href 에 해당하는지("/" 는 정확히 같을 때만)
function isActive(pathname: string, href: string) {
  return href === "/"
    ? pathname === "/"
    : pathname === href || pathname.startsWith(href + "/");
}

// 언어 고르기. 고른 언어는 브라우저에 기억됩니다.
function LanguageSelect() {
  const lang = useLang();
  const t = useT(common);
  return (
    <label className="flex shrink-0 items-center gap-1.5 rounded-pill border border-line bg-surface px-2.5 py-1.5 text-sm font-semibold text-ink sm:px-3">
      <Globe size={16} aria-hidden="true" className="hidden sm:block" />
      <span className="sr-only">{t("language")}</span>
      <select
        value={lang}
        onChange={(e) => isLang(e.target.value) && setLang(e.target.value)}
        className="bg-transparent text-sm font-semibold outline-none"
      >
        {LANGS.map((l) => (
          <option key={l.code} value={l.code}>
            {l.label}
          </option>
        ))}
      </select>
    </label>
  );
}

// 로그인 · 로그아웃. 로그인하면 지금 보던 쪽으로 돌아옵니다. 로그인 설정이 없는 환경에서는 숨깁니다.
function AuthButton() {
  const auth = useAuth();
  const t = useT(common);
  const tf = useT(favorites);
  const tt = useT(trips);
  const pathname = usePathname();
  if (!auth.ready || !auth.configured) return null;
  const signedIn = auth.session !== null;
  const Icon = signedIn ? LogOut : LogIn;
  return (
    <>
      {signedIn && (
        <Link
          href="/favorites"
          aria-label={tf("nav")}
          className={HEADER_BUTTON}
        >
          <Heart size={16} aria-hidden="true" />
          <span className={BUTTON_TEXT}>{tf("nav")}</span>
        </Link>
      )}
      {signedIn && (
        <Link
          href="/trips"
          aria-label={tt("nav")}
          className={HEADER_BUTTON}
        >
          <Bookmark size={16} aria-hidden="true" />
          <span className={BUTTON_TEXT}>{tt("nav")}</span>
        </Link>
      )}
      <button
        type="button"
        aria-label={signedIn ? t("logout") : t("login")}
        onClick={() =>
          void (signedIn ? auth.signOut() : auth.signInWithGoogle(pathname))
        }
        className={HEADER_BUTTON}
      >
        <Icon size={16} aria-hidden="true" />
        <span className={BUTTON_TEXT}>{signedIn ? t("logout") : t("login")}</span>
      </button>
    </>
  );
}

export function Header() {
  const pathname = usePathname();
  const lang = useLang();
  const t = useT(common);

  // 읽어 주는 프로그램과 번역 기능이 화면 언어를 알도록 <html lang> 을 맞춥니다.
  useEffect(() => {
    document.documentElement.lang = lang;
  }, [lang]);

  return (
    <>
      <header className="sticky top-0 z-40 border-b border-line/80 bg-surface/90 backdrop-blur-xl">
        <div className="mx-auto flex h-16 max-w-6xl items-center justify-between gap-3 px-4">
          {/* 자리가 모자란 폭(420px 미만, 위쪽 메뉴가 함께 보이는 768~1023px)에서는 이름을 화면에서만 숨깁니다. 읽어 주는 프로그램은 그대로 읽습니다. */}
          <Link
            href="/"
            className="flex shrink-0 items-center gap-2 whitespace-nowrap text-lg font-extrabold tracking-tight text-ink"
          >
            <span className="flex size-9 items-center justify-center rounded-xl bg-primary text-white shadow-sm">
              <MapPin size={19} aria-hidden="true" />
            </span>
            <span className="sr-only min-[420px]:not-sr-only md:sr-only lg:not-sr-only">{BRAND.name}</span>
          </Link>
          {/* 넓은 화면에서만 보이는 상단 메뉴 */}
          <nav aria-label={t("mainMenu")} className="hidden gap-1 md:flex">
            {NAV_ITEMS.map((item) => {
              const active = isActive(pathname, item.href);
              return (
                <Link
                  key={item.href}
                  href={item.href}
                  aria-current={active ? "page" : undefined}
                  className={`whitespace-nowrap rounded-pill px-3 py-2 text-sm font-semibold transition-colors lg:px-4 ${
                    active
                      ? "bg-primary-soft text-primary-dark ring-1 ring-primary-line"
                      : "text-ink hover:bg-sand"
                  }`}
                >
                  {t(NAV_KEYS[item.href])}
                </Link>
              );
            })}
          </nav>
          <div className="flex items-center gap-1.5 sm:gap-2">
            <AuthButton />
            <LanguageSelect />
          </div>
        </div>
      </header>

      {/* 좁은 화면에서만 보이는 하단 탭 */}
      <nav
        aria-label={t("bottomMenu")}
        className="fixed inset-x-0 bottom-0 z-40 grid grid-cols-5 border-t border-line bg-surface/95 pb-[env(safe-area-inset-bottom)] shadow-[0_-8px_24px_rgba(31,36,48,0.06)] backdrop-blur-xl md:hidden"
      >
        {NAV_ITEMS.map((item) => {
          const Icon = ICONS[item.icon];
          const active = isActive(pathname, item.href);
          return (
            <Link
              key={item.href}
              href={item.href}
              aria-current={active ? "page" : undefined}
              className={`flex flex-col items-center gap-0.5 py-2 text-xs font-semibold ${
                active ? "text-primary" : "text-muted"
              }`}
            >
              <Icon size={22} aria-hidden="true" />
              {t(NAV_KEYS[item.href])}
            </Link>
          );
        })}
      </nav>
    </>
  );
}
