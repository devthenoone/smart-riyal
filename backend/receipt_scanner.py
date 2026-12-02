"""Receipt scanner — tries Claude Vision first, falls back to Gemini Vision."""
import os
import json
import re
import base64
try:
    import anthropic
    _ANTHROPIC_OK = True
except ImportError:
    anthropic = None  # type: ignore
    _ANTHROPIC_OK = False
try:
    from google import genai
    from google.genai import types
    _GEMINI_OK = True
except ImportError:
    genai = None  # type: ignore
    types = None  # type: ignore
    _GEMINI_OK = False

CATEGORIES = [
    "Food & Groceries", "Restaurants & Delivery", "Transport",
    "Gym & Sports", "Clothing & Shopping", "Entertainment",
    "Skincare & Personal Care", "Utilities", "Healthcare", "Education", "Other",
]

PROMPT = """Analyze this receipt photo from Qatar and extract the data.
Return ONLY a valid JSON object — no markdown, no explanation, no code fences.

{
  "store_name": "exact store name from receipt",
  "total": <total amount as a number in QAR>,
  "currency": "QAR",
  "category": "<best matching category>",
  "description": "<store name + brief description>",
  "date": "<date if visible, else null>",
  "items": [{"name": "<item>", "price": <price as number>}],
  "confidence": "<high|medium|low>"
}

Category must be one of: """ + ", ".join(CATEGORIES) + """

If the image is not a receipt or is unreadable, return:
{"error": "Cannot read receipt", "confidence": "low"}

IMPORTANT: Return ONLY the JSON. No other text."""


def _parse_json(text: str) -> dict:
    text = re.sub(r"^```[a-z]*\n?", "", text.strip())
    text = re.sub(r"\n?```$", "", text)
    match = re.search(r"\{[\s\S]*\}", text)
    if match:
        return json.loads(match.group())
    raise ValueError("No JSON found in response")


def _scan_claude(api_key: str, image_bytes: bytes, media_type: str) -> dict:
    client = anthropic.Anthropic(api_key=api_key)
    image_b64 = base64.standard_b64encode(image_bytes).decode("utf-8")
    media_map = {
        "image/jpeg": "image/jpeg", "image/jpg": "image/jpeg",
        "image/png": "image/png", "image/gif": "image/gif", "image/webp": "image/webp",
    }
    claude_media = media_map.get(media_type.lower(), "image/jpeg")
    response = client.messages.create(
        model="claude-3-5-haiku-20241022",
        max_tokens=1024,
        messages=[{
            "role": "user",
            "content": [
                {"type": "image", "source": {"type": "base64", "media_type": claude_media, "data": image_b64}},
                {"type": "text", "text": PROMPT},
            ],
        }],
    )
    return _parse_json(response.content[0].text)


def _scan_gemini(api_key: str, image_bytes: bytes, media_type: str) -> dict:
    client = genai.Client(api_key=api_key)
    response = client.models.generate_content(
        model="gemini-2.5-flash",
        contents=[types.Part.from_bytes(data=image_bytes, mime_type=media_type), PROMPT],
    )
    return _parse_json(response.text)


def _is_credits_error(err: str) -> bool:
    return any(x in err.lower() for x in [
        "credit balance is too low", "insufficient_quota", "billing", "payment", "quota exceeded"
    ])


def scan(image_bytes: bytes, media_type: str = "image/jpeg") -> dict:
    claude_key = os.environ.get("ANTHROPIC_API_KEY", "")
    gemini_key = os.environ.get("GEMINI_API_KEY", "")

    if not claude_key and not gemini_key:
        return {"error": "No AI key configured in .env file.", "confidence": "low"}

    # Try Claude first
    if claude_key:
        try:
            return _scan_claude(claude_key, image_bytes, media_type)
        except json.JSONDecodeError:
            return {"error": "Could not parse response", "confidence": "low"}
        except Exception as e:
            if not _is_credits_error(str(e)):
                return {"error": str(e)[:200], "confidence": "low"}

    # Fall back to Gemini
    if gemini_key:
        try:
            return _scan_gemini(gemini_key, image_bytes, media_type)
        except json.JSONDecodeError:
            return {"error": "Could not parse response", "confidence": "low"}
        except Exception as e:
            return {"error": str(e)[:200], "confidence": "low"}

    return {"error": "AI unavailable — add credits at console.anthropic.com", "confidence": "low"}
