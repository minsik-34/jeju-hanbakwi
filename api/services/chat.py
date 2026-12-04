"""제주 여행 대화 답변을 Gemini 로 작성합니다."""

import json
import logging
from typing import Any

import httpx

from constants import LOCAL_NOTICE
from schemas import Brewery, ChatRequest, ChatResponse, Drink, Flower, Product

logger = logging.getLogger(__name__)


class GeminiChatError(Exception):
    """Gemini 답변을 만들 수 없을 때 사용합니다."""


_ENDPOINT = "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent"


def reply_to_chat(request: ChatRequest, repo, api_key: str) -> ChatResponse:
    if not api_key:
        raise GeminiChatError("Gemini 키가 설정되지 않았습니다.")

    topic_data = _load_topic_data(repo)
    payload = {
        "systemInstruction": {
            "parts": [
                {
                    "text": (
                        "당신은 제주 전통주와 특산품을 안내하는 학습용 챗봇입니다. 한국어로 간결하고 친절하게 답하세요. "
                        "등록된 자료를 바탕으로 전통주의 종류·맛·도수를 비교하고, 자료에 있는 음식 페어링을 안내하며, "
                        "제철 특산품과 등록된 양조장 정보를 설명하세요. "
                        "자료에 없는 가격·운영 시간·판매·체험 여부는 지어내지 말고 공식 안내를 확인하도록 말하세요. "
                        "자료의 도수와 제철은 참고 정보로만 안내하세요. "
                        "미성년자의 음주를 권하지 말고, 과음이나 음주 운전을 권하지 마세요. "
                        f"{LOCAL_NOTICE}\n등록 자료: {json.dumps(topic_data, ensure_ascii=False)}"
                    )
                }
            ]
        },
        "contents": [
            {
                "role": "model" if message.role == "assistant" else "user",
                "parts": [{"text": message.content}],
            }
            for message in request.messages
        ],
        "generationConfig": {"maxOutputTokens": 512},
    }

    try:
        response = httpx.post(
            _ENDPOINT,
            headers={"x-goog-api-key": api_key},
            json=payload,
            timeout=25,
        )
        response.raise_for_status()
        response_data: dict[str, Any] = response.json()
        answer = response_data["candidates"][0]["content"]["parts"][0]["text"]
    except (httpx.HTTPError, ValueError, KeyError, IndexError, TypeError) as error:
        logger.warning("Gemini 채팅 응답을 가져오지 못했습니다 (%s)", type(error).__name__)
        raise GeminiChatError("Gemini 응답을 사용할 수 없습니다.") from error

    if not isinstance(answer, str) or not answer.strip():
        logger.warning("Gemini 채팅 응답에 답변이 없습니다")
        raise GeminiChatError("Gemini 응답에 답변이 없습니다.")

    return ChatResponse(answer=answer.strip()[:4000])


def _load_topic_data(repo) -> dict[str, object]:
    return {
        "drinks": [Drink.model_validate(item).model_dump() for item in repo.list_local_drinks()],
        "products": [Product.model_validate(item).model_dump() for item in repo.list_local_products()],
        "breweries": [Brewery.model_validate(item).model_dump() for item in repo.list_local_breweries()],
        "flowers": [Flower.model_validate(item).model_dump() for item in repo.list_local_flowers()],
    }
