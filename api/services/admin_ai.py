"""관리자가 말로 시킨 일을 Gemini 로 "할 일 목록"으로 바꾸고, 확인한 뒤 반영합니다.

원칙: AI 의 말은 믿지 않고 사람이 입력한 것과 똑같이 검사합니다(services/admin.py 의 규칙).
미리보기(plan)는 DB 를 바꾸지 않고, 반영(apply)은 보낸 값을 다시 검사한 것만 씁니다.
AI 는 양조장 · 술 · 특산품의 만들기 · 고치기 · 숨기기만 할 수 있습니다(지우기 · 정지 · 관광지 태그는 없음).
"""

import json
import logging
from typing import Any

import httpx

from constants import GEMINI_ENDPOINT
from schemas import AdminAction, AdminAiPlan, AdminApplyResult
from services import admin as admin_service
from services.admin import INPUTS, TABLES, AdminInvalid, AdminNotFound

logger = logging.getLogger(__name__)

MAX_ACTIONS = 10
OPS = ("create", "update", "hide", "unhide")
KINDS = ("breweries", "drinks", "products")


class AdminAiError(Exception):
    """AI 를 쓸 수 없을 때(키 없음 · Gemini 실패 · 엉뚱한 답)."""


def _context(repo) -> dict[str, Any]:
    """AI 에게 보여 줄 지금 자료. 고칠 대상을 id 로 짚을 수 있게 짧게만 보냅니다."""
    pick = {
        "breweries": ("id", "name", "area", "drinks", "hidden"),
        "drinks": ("id", "name", "kind", "hidden"),
        "products": ("id", "name", "kind", "months", "hidden"),
    }
    return {
        kind: [{k: row.get(k) for k in keys} for row in repo.admin_list(TABLES[kind])] for kind, keys in pick.items()
    }


def _prompt(text: str, repo) -> str:
    return (
        "당신은 제주 술 · 특산품 안내 사이트의 관리자 도우미입니다. 관리자의 말을 아래 형식의 JSON 으로만 바꾸세요.\n"
        '{"message": "한 줄 설명(한국어)", "actions": [{"op": "create|update|hide|unhide", '
        '"kind": "breweries|drinks|products", "id": "고치거나 숨길 항목의 id(create 는 null)", '
        '"data": {칸들}, "reason": "왜"}]}\n'
        f"규칙: 할 일은 최대 {MAX_ACTIONS}개. 지우기 · 사용자 · 관광지는 다루지 않습니다(그런 말은 actions 를 비우고 message 로 안내).\n"
        "관리자가 말하지 않은 사실(가격 · 운영 시간 · 사진 주소 · 좌표)은 지어내지 말고 그 칸을 비우세요. "
        "update 는 바꿀 칸만 data 에 적고, 대상은 아래 자료의 id 로 짚으세요. 이미 있는 것을 또 만들지 말고 update 하세요.\n"
        "칸: breweries={name, area(제주시|서귀포시), town, lat, lng, drinks[등록된 술 이름], note}, "
        "drinks={name, kind, strength, taste, pairing[], story}, "
        "products={name, kind, area, months[1~12], note, image_url, image_credit, image_source_url}.\n"
        f"지금 자료: {json.dumps(_context(repo), ensure_ascii=False)}\n"
        f"관리자의 말: {text}"
    )


def _ask_gemini(prompt: str, api_key: str) -> dict:
    """Gemini 에게 묻고 JSON 으로 읽습니다. 테스트에서는 이 함수를 가짜로 바꿉니다."""
    try:
        response = httpx.post(
            GEMINI_ENDPOINT,
            headers={"x-goog-api-key": api_key},  # 키를 주소에 넣으면 로그에 남을 수 있어 머리글로
            json={
                "contents": [{"parts": [{"text": prompt}]}],
                "generationConfig": {"responseMimeType": "application/json"},
            },
            timeout=60,
        )
        response.raise_for_status()
        text = response.json()["candidates"][0]["content"]["parts"][0]["text"]
        text = text.strip().removeprefix("```json").removeprefix("```").removesuffix("```").strip()
        data = json.loads(text)
    except (httpx.HTTPError, ValueError, KeyError, IndexError, TypeError) as error:
        # 오류 종류만 남기고 요청 글 · 키는 남기지 않습니다.
        logger.warning("관리자 AI 응답을 가져오지 못했습니다 (%s)", type(error).__name__)
        raise AdminAiError("AI 응답을 사용할 수 없어요. 잠시 뒤에 다시 시도해 주세요.") from error
    if not isinstance(data, dict):
        raise AdminAiError("AI 가 이해할 수 없는 답을 했어요. 다시 말해 주세요.")
    return data


def _vet(raw: dict, repo, new_drinks: list[str]) -> AdminAction:
    """할 일 하나를 검사해 정리합니다. 문제가 있으면 problem 에 이유를 적어 돌려줍니다."""
    op, kind = raw.get("op"), raw.get("kind")
    if op not in OPS or kind not in KINDS:
        return AdminAction(op="hide", kind="drinks", problem="알 수 없는 일이라 건너뜁니다.")
    data = raw.get("data") if isinstance(raw.get("data"), dict) else {}
    item_id = raw.get("id") if isinstance(raw.get("id"), str) else None
    action = AdminAction(op=op, kind=kind, id=item_id, data=data, reason=str(raw.get("reason") or "")[:300])
    try:
        if op == "create":
            action.id = None
            action.data = admin_service.parse_input(kind, data)
            admin_service._check(kind, action.data, repo, tuple(new_drinks))
            if kind == "drinks":
                new_drinks.append(action.data["name"])
        else:
            current = repo.admin_get(TABLES[kind], item_id) if item_id else None
            if current is None:
                raise AdminInvalid("없는 항목이에요. 이름을 다시 확인해 주세요.")
            if op == "update":
                merged = {**{k: current.get(k) for k in INPUTS[kind].model_fields}, **data}
                action.data = admin_service.parse_input(kind, merged)
                admin_service._check(kind, action.data, repo, tuple(new_drinks))
            else:
                action.data = {}
    except AdminInvalid as error:
        action.problem = str(error)
    return action


def plan(text: str, repo, api_key: str) -> AdminAiPlan:
    """말 → 할 일 목록(미리보기). DB 는 바꾸지 않습니다."""
    if not api_key:
        raise AdminAiError("Gemini 키가 설정되지 않았어요.")
    result = _ask_gemini(_prompt(text, repo), api_key)
    raw_actions = result.get("actions") if isinstance(result.get("actions"), list) else []
    new_drinks: list[str] = []
    actions = [_vet(raw, repo, new_drinks) for raw in raw_actions[:MAX_ACTIONS] if isinstance(raw, dict)]
    message = str(result.get("message") or "")[:300] or ("할 일을 찾지 못했어요." if not actions else "")
    return AdminAiPlan(message=message, actions=actions)


def apply(actions: list[AdminAction], repo) -> list[AdminApplyResult]:
    """확인한 할 일을 반영합니다. 클라이언트가 보낸 값도 AI 의 말과 똑같이 다시 검사합니다."""
    results: list[AdminApplyResult] = []
    new_drinks: list[str] = []
    for sent in actions:
        # 보낸 problem 은 믿지 않고 처음부터 다시 검사합니다.
        raw = {"op": sent.op, "kind": sent.kind, "id": sent.id, "data": sent.data, "reason": sent.reason}
        action = _vet(raw, repo, new_drinks)
        if action.problem:
            results.append(AdminApplyResult(ok=False, message=action.problem))
            continue
        try:
            if action.op == "create":
                item = admin_service.create_item(repo, action.kind, action.data)
            elif action.op == "update":
                item = admin_service.update_item(repo, action.kind, action.id, action.data)
            else:
                item = admin_service.set_hidden(repo, action.kind, action.id, action.op == "hide")
        except AdminInvalid as error:
            results.append(AdminApplyResult(ok=False, message=str(error)))
            continue
        except AdminNotFound:
            results.append(AdminApplyResult(ok=False, message="없는 항목이에요."))
            continue
        label = {"create": "만들었어요", "update": "고쳤어요", "hide": "숨겼어요", "unhide": "다시 보이게 했어요"}[action.op]
        results.append(AdminApplyResult(ok=True, message=f"{item.get('name', action.id)}: {label}", item=item))
    return results
