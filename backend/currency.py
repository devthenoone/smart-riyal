"""Multi-currency conversion for Qatar Riyal (QAR as base)."""
from datetime import datetime

# 1 QAR = these amounts (rates as of mid-2025, display purposes)
RATES = {
    "QAR": {"rate": 1.0,      "symbol": "QAR", "flag": "🇶🇦", "name": "Qatari Riyal"},
    "USD": {"rate": 0.2747,   "symbol": "$",   "flag": "🇺🇸", "name": "US Dollar"},
    "EUR": {"rate": 0.2520,   "symbol": "€",   "flag": "🇪🇺", "name": "Euro"},
    "GBP": {"rate": 0.2165,   "symbol": "£",   "flag": "🇬🇧", "name": "British Pound"},
    "AED": {"rate": 1.0091,   "symbol": "AED", "flag": "🇦🇪", "name": "UAE Dirham"},
    "SAR": {"rate": 1.0305,   "symbol": "SAR", "flag": "🇸🇦", "name": "Saudi Riyal"},
    "KWD": {"rate": 0.0844,   "symbol": "KWD", "flag": "🇰🇼", "name": "Kuwaiti Dinar"},
    "BHD": {"rate": 0.1034,   "symbol": "BHD", "flag": "🇧🇭", "name": "Bahraini Dinar"},
    "OMR": {"rate": 0.1056,   "symbol": "OMR", "flag": "🇴🇲", "name": "Omani Rial"},
    "INR": {"rate": 22.85,    "symbol": "₹",   "flag": "🇮🇳", "name": "Indian Rupee"},
    "PKR": {"rate": 76.50,    "symbol": "₨",   "flag": "🇵🇰", "name": "Pakistani Rupee"},
    "PHP": {"rate": 15.60,    "symbol": "₱",   "flag": "🇵🇭", "name": "Philippine Peso"},
    "BDT": {"rate": 30.20,    "symbol": "৳",   "flag": "🇧🇩", "name": "Bangladeshi Taka"},
    "NPR": {"rate": 36.50,    "symbol": "₨",   "flag": "🇳🇵", "name": "Nepali Rupee"},
    "EGP": {"rate": 13.25,    "symbol": "£",   "flag": "🇪🇬", "name": "Egyptian Pound"},
    "JOD": {"rate": 0.1947,   "symbol": "JD",  "flag": "🇯🇴", "name": "Jordanian Dinar"},
    "LKR": {"rate": 82.50,    "symbol": "Rs",  "flag": "🇱🇰", "name": "Sri Lankan Rupee"},
    "GHS": {"rate": 3.35,     "symbol": "₵",   "flag": "🇬🇭", "name": "Ghanaian Cedi"},
}


def get_all_currencies():
    return [
        {"code": code, "symbol": data["symbol"], "flag": data["flag"], "name": data["name"]}
        for code, data in RATES.items()
    ]


def convert(amount_qar: float, to_currency: str) -> dict:
    code = to_currency.upper()
    data = RATES.get(code, RATES["QAR"])
    converted = round(amount_qar * data["rate"], 2)
    return {
        "from_qar": amount_qar,
        "to_currency": code,
        "amount": converted,
        "symbol": data["symbol"],
        "flag": data["flag"],
        "rate": data["rate"],
    }
