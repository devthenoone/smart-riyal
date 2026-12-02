"""Invoice scanner — extracts expense data from PDFs using pdfplumber + Claude/Gemini."""
import os
import io
import json
import re
try:
    import pdfplumber
    _PDFPLUMBER_OK = True
except ImportError:
    pdfplumber = None  # type: ignore
    _PDFPLUMBER_OK = False
try:
    import anthropic
    _ANTHROPIC_OK = True
except ImportError:
    anthropic = None  # type: ignore
    _ANTHROPIC_OK = False
try:
    from google import genai
    _GEMINI_OK = True
except ImportError:
    genai = None  # type: ignore
    _GEMINI_OK = False

CATEGORIES = [
    "Food & Groceries", "Restaurants & Delivery", "Transport",
    "Gym & Sports", "Clothing & Shopping", "Entertainment",
    "Skincare & Personal Care", "Utilities", "Healthcare", "Education",
    "Software & Subscriptions", "Other",
]

PROMPT_TEMPLATE = """You are an expense extraction assistant. Read the following invoice text and extract key expense details.
Return ONLY a valid JSON object — no markdown, no explanation, no code fences.

{{
  "vendor": "company or vendor name",
  "description": "brief description of what was purchased",
  "total": <total amount as a number>,
  "currency": "<3-letter currency code, e.g. USD, QAR, GBP>",
  "category": "<best matching category>",
  "date": "<invoice date as YYYY-MM-DD if found, else null>",
  "invoice_number": "<invoice number if found, else null>",
  "line_items": [{{"name": "<item>", "amount": <amount as number>}}],
  "confidence": "<high|medium|low>"
}}

Category must be one of: {categories}

If the text is not an invoice or cannot be parsed, return:
{{"error": "Cannot parse invoice", "confidence": "low"}}

IMPORTANT: Return ONLY the JSON. No other text.

INVOICE TEXT:
{text}"""


def _parse_json(raw: str) -> dict:
    raw = re.sub(r"^```[a-z]*\n?", "", raw.strip())
    raw = re.sub(r"\n?```$", "", raw)
    match = re.search(r"\{[\s\S]*\}", raw)
    if match:
        return json.loads(match.group())
    raise ValueError("No JSON found")


def _is_credits_error(err: str) -> bool:
    return any(x in err.lower() for x in [
        "credit balance is too low", "insufficient_quota", "billing", "payment", "quota exceeded"
    ])


def _parse_claude(api_key: str, prompt: str) -> dict:
    client = anthropic.Anthropic(api_key=api_key)
    response = client.messages.create(
        model="claude-3-5-haiku-20241022",
        max_tokens=1024,
        messages=[{"role": "user", "content": prompt}],
    )
    return _parse_json(response.content[0].text)


def _parse_gemini(api_key: str, prompt: str) -> dict:
    client = genai.Client(api_key=api_key)
    response = client.models.generate_content(model="gemini-2.5-flash", contents=[prompt])
    return _parse_json(response.text)


def parse(pdf_bytes: bytes) -> dict:
    claude_key = os.environ.get("ANTHROPIC_API_KEY", "")
    gemini_key = os.environ.get("GEMINI_API_KEY", "")

    if not claude_key and not gemini_key:
        return {"error": "No AI key configured.", "confidence": "low"}

    # Extract text from PDF
    try:
        text = ""
        with pdfplumber.open(io.BytesIO(pdf_bytes)) as pdf:
            for page in pdf.pages:
                t = page.extract_text()
                if t:
                    text += t + "\n"
        text = text.strip()
        if not text:
            return {"error": "Could not extract text from PDF — it may be a scanned image PDF.", "confidence": "low"}
    except Exception as e:
        return {"error": f"PDF read error: {str(e)[:200]}", "confidence": "low"}

    prompt = PROMPT_TEMPLATE.format(categories=", ".join(CATEGORIES), text=text[:4000])

    # Try Claude first
    if claude_key:
        try:
            result = _parse_claude(claude_key, prompt)
            result["raw_text_preview"] = text[:300]
            return result
        except json.JSONDecodeError:
            return {"error": "Could not parse response", "confidence": "low"}
        except Exception as e:
            if not _is_credits_error(str(e)):
                return {"error": str(e)[:200], "confidence": "low"}

    # Fall back to Gemini
    if gemini_key:
        try:
            result = _parse_gemini(gemini_key, prompt)
            result["raw_text_preview"] = text[:300]
            return result
        except json.JSONDecodeError:
            return {"error": "Could not parse response", "confidence": "low"}
        except Exception as e:
            return {"error": str(e)[:200], "confidence": "low"}

    return {"error": "AI unavailable — add credits at console.anthropic.com", "confidence": "low"}
