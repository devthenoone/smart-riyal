"""
Qatar Bank SMS Parser
Parses transaction SMS from all major Qatar banks and auto-categorises the expense.
"""
from __future__ import annotations
import re
from datetime import datetime


# ── Qatar Bank Fingerprints ───────────────────────────────────────────────────
# Each entry: (display_name, list_of_regex_patterns_to_detect_bank)
QATAR_BANKS = [
    ("QNB",           [r"\bQNB\b", r"Qatar National Bank"]),
    ("CBQ",           [r"\bCBQ\b", r"Commercial Bank"]),
    ("Masraf Al Rayan", [r"Masraf Al Rayan", r"\bMAR\b"]),
    ("QIB",           [r"\bQIB\b", r"Qatar Islamic Bank"]),
    ("QIIB",          [r"\bQIIB\b", r"Qatar International"]),
    ("Doha Bank",     [r"Doha Bank"]),
    ("Ahli Bank",     [r"Ahli Bank", r"\bABQ\b"]),
    ("Arab Bank",     [r"Arab Bank"]),
    ("IBQ",           [r"\bIBQ\b", r"International Bank of Qatar"]),
    ("Dukhan Bank",   [r"Dukhan Bank"]),
    ("HSBC Qatar",    [r"HSBC"]),
    ("Standard Chartered", [r"Standard Chartered", r"\bSCB\b"]),
]


# ── Merchant → Expense Category Map ──────────────────────────────────────────
# Keywords in the merchant name → category slug
MERCHANT_CATEGORY = {
    # Food delivery
    "talabat":     "food",  "snoonu":    "food",  "carriage":  "food",
    "uber eats":   "food",  "deliveroo": "food",  "hunger station": "food",

    # Restaurants / cafes
    "kfc":         "food",  "mcdonalds":  "food", "mcdonald":  "food",
    "burger king": "food",  "hardees":    "food", "pizza hut": "food",
    "dominos":     "food",  "subway":     "food", "shake shack":"food",
    "starbucks":   "food",  "costa":      "food", "tim hortons":"food",
    "dunkin":      "food",  "paul cafe":  "food", "caribou":   "food",
    "nandos":      "food",  "chilis":     "food", "applebee":  "food",
    "ihop":        "food",  "hardrock":   "food", "wagamama":  "food",
    "biryani":     "food",  "shawarma":   "food", "restaurant": "food",
    "cafe":        "food",  "bakery":     "food", "kitchen":   "food",
    "food":        "food",

    # Groceries / supermarkets
    "lulu":         "groceries", "carrefour": "groceries",
    "al meera":     "groceries", "safari":    "groceries",
    "family food":  "groceries", "spinneys":  "groceries",
    "waitrose":     "groceries", "monoprix":  "groceries",
    "ansar":        "groceries", "panda":     "groceries",
    "hypermarket":  "groceries", "supermarket":"groceries",
    "grocery":      "groceries",

    # Transport
    "uber":    "transport", "careem": "transport", "taxi":    "transport",
    "karwa":   "transport", "metro":  "transport", "mowasalat":"transport",
    "bus":     "transport", "petrol": "transport", "woqod":   "transport",
    "fuel":    "transport", "parking":"transport", "q-park":  "transport",
    "filling station": "transport",

    # Shopping / clothing
    "h&m":     "clothing",  "zara":    "clothing", "marks":   "clothing",
    "gap":     "clothing",  "next":    "clothing", "forever": "clothing",
    "centrepoint":"clothing","splash":  "clothing", "max":     "clothing",
    "aldo":    "clothing",  "nike":    "clothing", "adidas":  "clothing",
    "puma":    "clothing",  "under armour":"clothing",

    # Electronics / shopping
    "sharaf":     "shopping", "croma":    "shopping", "istore":  "shopping",
    "apple":      "shopping", "samsung":  "shopping", "sony":    "shopping",
    "ikea":       "shopping", "home centre":"shopping","pan emirates":"shopping",
    "jarir":      "shopping", "virgin":   "shopping",
    "amazon":     "shopping", "noon":     "shopping",

    # Health / gym
    "aspire":    "gym",      "gold gym":  "gym",     "golds gym": "gym",
    "oxygen gym":"gym",      "nrg gym":   "gym",     "fitness":   "gym",
    "gym":       "gym",      "yoga":      "gym",

    # Health / medical
    "hospital":  "health",   "clinic":    "health",  "pharmacy":  "health",
    "medical":   "health",   "doctor":    "health",  "dental":    "health",
    "hamad":     "health",   "sidra":     "health",  "aster":     "health",
    "medicare":  "health",

    # Entertainment
    "vox cinema":"entertainment", "cineco":    "entertainment",
    "cinema":    "entertainment", "imax":      "entertainment",
    "bowling":   "entertainment", "trampoline":"entertainment",
    "sky view":  "entertainment", "karting":   "entertainment",

    # Utilities / bills
    "ooredoo":   "utilities", "vodafone":  "utilities", "kahramaa": "utilities",
    "baladiya":  "utilities", "ashghal":   "utilities",
    "electricity":"utilities", "water":     "utilities", "internet": "utilities",

    # Education
    "school":    "education", "university":"education", "college": "education",
    "tuition":   "education", "book":      "education", "stationery":"education",
}


def detect_bank(sms_text: str) -> str:
    """Return the display name of the bank that sent this SMS, or 'Unknown Bank'."""
    for bank_name, patterns in QATAR_BANKS:
        for pat in patterns:
            if re.search(pat, sms_text, re.IGNORECASE):
                return bank_name
    return "Unknown Bank"


def extract_amount(sms_text: str) -> float | None:
    """Extract the QAR transaction amount from an SMS string."""
    # Patterns: "QAR 150.00" / "QAR150.00" / "QAR 1,500.00"
    patterns = [
        r"QAR\s*([\d,]+\.?\d*)",
        r"([\d,]+\.?\d*)\s*QAR",
        r"amount[:\s]+([\d,]+\.?\d*)",
        r"debited[:\s]+([\d,]+\.?\d*)",
        r"deducted[:\s]+([\d,]+\.?\d*)",
    ]
    for pat in patterns:
        m = re.search(pat, sms_text, re.IGNORECASE)
        if m:
            raw = m.group(1).replace(",", "")
            try:
                return float(raw)
            except ValueError:
                pass
    return None


def extract_merchant(sms_text: str) -> str:
    """Extract the merchant/vendor name from the SMS."""
    # Common patterns: "at MERCHANT NAME", "at merchant MERCHANT", "from MERCHANT"
    patterns = [
        r"\bat\s+([A-Z][A-Z0-9 &'\-\/\.]{2,40}?)(?:\s+on|\s+for|\s+dated|\s+Avail|\s+\.|$)",
        r"merchant[:\s]+([A-Z][A-Z0-9 &'\-\/\.]{2,40}?)(?:\s+on|\s+Avail|\s+\.|,|$)",
        r"purchase at\s+([A-Z0-9][A-Z0-9 &'\-\/\.]{2,40}?)(?:\s+on|,|\.|$)",
        r"spent at\s+([A-Z0-9][A-Z0-9 &'\-\/\.]{2,40}?)(?:\s+on|,|\.|$)",
    ]
    for pat in patterns:
        m = re.search(pat, sms_text, re.IGNORECASE)
        if m:
            merchant = m.group(1).strip().rstrip(".,;:")
            # Filter out noise words
            noise = {"your", "account", "card", "balance", "available", "the", "a"}
            if merchant.lower() not in noise and len(merchant) > 2:
                return merchant.title()
    return "Unknown Merchant"


def is_debit(sms_text: str) -> bool:
    """Return True if this SMS is a debit/spend transaction (not a credit/deposit)."""
    credit_signals = [
        r"\bcredit(ed)?\b", r"\bdeposit(ed)?\b", r"\breceived\b",
        r"\bsalary\b", r"\brefund\b", r"\bcashback\b", r"\btransfer received\b",
    ]
    debit_signals = [
        r"\bdebit(ed)?\b", r"\bpurchase\b", r"\bspent\b", r"\bdeducted\b",
        r"\bwithdraw(n|al)?\b", r"\bpayment made\b", r"\bpos\b",
    ]
    text = sms_text.lower()

    # If clear credit signal with no debit context → skip
    credit_found = any(re.search(p, text) for p in credit_signals)
    debit_found  = any(re.search(p, text) for p in debit_signals)

    if credit_found and not debit_found:
        return False
    return True  # default: treat as debit


def guess_category(merchant: str, sms_text: str) -> str:
    """Map merchant name → expense category slug using keyword matching."""
    combined = (merchant + " " + sms_text).lower()
    for keyword, cat in MERCHANT_CATEGORY.items():
        if keyword in combined:
            return cat
    return "other"


def parse_sms(sms_text: str) -> dict | None:
    """
    Main entry point. Parse a bank SMS and return structured expense data,
    or None if the SMS does not look like a debit transaction.

    Returns:
        {
            "amount":   float,
            "merchant": str,
            "category": str,
            "bank":     str,
            "is_debit": bool,
            "raw_sms":  str,
            "parsed_at": str (ISO datetime),
        }
    """
    if not sms_text or len(sms_text.strip()) < 10:
        return None

    if not is_debit(sms_text):
        return None

    amount = extract_amount(sms_text)
    if not amount or amount <= 0:
        return None

    merchant = extract_merchant(sms_text)
    bank     = detect_bank(sms_text)
    category = guess_category(merchant, sms_text)

    return {
        "amount":    round(amount, 2),
        "merchant":  merchant,
        "category":  category,
        "bank":      bank,
        "is_debit":  True,
        "raw_sms":   sms_text[:500],
        "parsed_at": datetime.utcnow().isoformat(),
    }
