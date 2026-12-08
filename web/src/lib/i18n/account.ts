// 회원 탈퇴 문구
import { defineDict } from "./core";

export const account = defineDict(
  {
    title: "회원 탈퇴",
    desc: "탈퇴하면 찜, 저장한 일정, 상담 기록, 후기, 동의 기록과 로그인 계정이 모두 지워지고 되돌릴 수 없어요.",
    button: "탈퇴하기",
    deleting: "지우는 중…",
    confirm: "정말 탈퇴할까요? 내 자료와 계정이 모두 지워지고 되돌릴 수 없어요.",
    done: "탈퇴했어요. 그동안 이용해 주셔서 고마워요.",
    failed: "탈퇴를 마치지 못했어요. 잠시 뒤에 다시 시도해 주세요.",
    loginNeeded: "탈퇴는 로그인한 뒤에 할 수 있어요.",
    link: "회원 탈퇴",
  },
  {
    en: {
      title: "Delete account",
      desc: "Deleting your account removes your favorites, saved trips, saved chats, reviews, consent record and sign-in account. This cannot be undone.",
      button: "Delete my account",
      deleting: "Deleting…",
      confirm: "Really delete your account? All your data and your account will be removed and cannot be restored.",
      done: "Your account has been deleted. Thank you for using the service.",
      failed: "Could not finish deleting your account. Please try again soon.",
      loginNeeded: "Sign in to delete your account.",
      link: "Delete account",
    },
    ja: {
      title: "退会",
      desc: "退会すると、お気に入り・保存した日程・相談記録・レビュー・同意記録とログインアカウントがすべて削除され、元に戻せません。",
      button: "退会する",
      deleting: "削除中…",
      confirm: "本当に退会しますか？あなたのデータとアカウントはすべて削除され、元に戻せません。",
      done: "退会しました。ご利用ありがとうございました。",
      failed: "退会を完了できませんでした。しばらくしてからもう一度お試しください。",
      loginNeeded: "退会はログイン後にできます。",
      link: "退会",
    },
    zh: {
      title: "注销账号",
      desc: "注销后，收藏、保存的行程、咨询记录、评价、同意记录和登录账号都会被删除，且无法恢复。",
      button: "注销账号",
      deleting: "正在删除…",
      confirm: "确定要注销吗？你的所有资料和账号都会被删除，且无法恢复。",
      done: "账号已注销。感谢你的使用。",
      failed: "未能完成注销，请稍后再试。",
      loginNeeded: "登录后才能注销账号。",
      link: "注销账号",
    },
  },
);
