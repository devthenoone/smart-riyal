"""Usage tracking and enforcement for Smart Riyal free vs pro limits."""
from __future__ import annotations
from datetime import datetime, date
from sqlalchemy.orm import Session
import models

# ── Plan Definitions ──────────────────────────────────────────────────────────

FREE_LIMITS = {
    "chat_per_day":           30,
    "ai_recs_per_day":        10,
    "expense_analysis_month":  5,
    "saved_budgets":           5,
}

PRO_LIMITS = {
    "chat_per_day":          300,
    "ai_recs_per_day":       100,
    "expense_analysis_month": -1,   # -1 = unlimited
    "saved_budgets":          -1,
}


def _today_str() -> str:
    return date.today().isoformat()


def _this_month_str() -> str:
    today = date.today()
    return f"{today.year}-{today.month:02d}"


def get_or_create_log(user_id: int, db: Session) -> models.UsageLog:
    today = _today_str()
    log = db.query(models.UsageLog).filter(
        models.UsageLog.user_id == user_id,
        models.UsageLog.date == today
    ).first()
    if not log:
        log = models.UsageLog(user_id=user_id, date=today)
        db.add(log)
        db.commit()
        db.refresh(log)
    return log


def get_month_log(user_id: int, db: Session) -> models.UsageMonthLog:
    month = _this_month_str()
    log = db.query(models.UsageMonthLog).filter(
        models.UsageMonthLog.user_id == user_id,
        models.UsageMonthLog.month == month
    ).first()
    if not log:
        log = models.UsageMonthLog(user_id=user_id, month=month)
        db.add(log)
        db.commit()
        db.refresh(log)
    return log


def get_limits(user) -> dict:
    """Return the applicable limits for this user."""
    subscribed = getattr(user, "is_subscribed", False) or False
    # Check subscription hasn't expired
    if subscribed:
        exp = getattr(user, "subscription_expires", None)
        if exp and datetime.utcnow() > exp:
            subscribed = False
    return PRO_LIMITS if subscribed else FREE_LIMITS


def is_pro(user) -> bool:
    subscribed = getattr(user, "is_subscribed", False) or False
    if subscribed:
        exp = getattr(user, "subscription_expires", None)
        if exp and datetime.utcnow() > exp:
            return False
    return subscribed


# ── Chat Limits ───────────────────────────────────────────────────────────────

def check_chat_allowed(user, db: Session) -> tuple[bool, str]:
    """Returns (allowed: bool, message: str)."""
    limits = get_limits(user)
    max_chat = limits["chat_per_day"]
    if max_chat == -1:
        return True, ""
    log = get_or_create_log(user.id, db)
    if log.chat_count >= max_chat:
        return False, f"Daily AI chat limit reached ({max_chat} messages/day). Upgrade to Pro for 300 messages/day."
    return True, ""


def increment_chat(user_id: int, db: Session):
    log = get_or_create_log(user_id, db)
    log.chat_count = (log.chat_count or 0) + 1
    db.commit()


# ── AI Recommendation Limits ──────────────────────────────────────────────────

def check_ai_recs_allowed(user, db: Session) -> tuple[bool, str]:
    limits = get_limits(user)
    max_recs = limits["ai_recs_per_day"]
    if max_recs == -1:
        return True, ""
    log = get_or_create_log(user.id, db)
    if log.ai_recs_count >= max_recs:
        return False, f"Daily AI recommendation limit reached ({max_recs}/day). Upgrade to Pro for unlimited."
    return True, ""


def increment_ai_recs(user_id: int, db: Session):
    log = get_or_create_log(user_id, db)
    log.ai_recs_count = (log.ai_recs_count or 0) + 1
    db.commit()


# ── Receipt Scanner (Pro only) ────────────────────────────────────────────────

def check_scanner_allowed(user) -> tuple[bool, str]:
    if not is_pro(user):
        return False, "Receipt Scanner is a Pro feature. Upgrade to Smart Riyal Pro to scan receipts."
    return True, ""


# ── Lottery (Pro only) ────────────────────────────────────────────────────────

def check_lottery_allowed(user) -> tuple[bool, str]:
    if not is_pro(user):
        return False, "Lottery is a Pro feature. Upgrade to Smart Riyal Pro to participate."
    return True, ""


# ── Usage Stats (for frontend display) ───────────────────────────────────────

def get_usage_stats(user, db: Session) -> dict:
    limits = get_limits(user)
    log = get_or_create_log(user.id, db)
    return {
        "is_pro": is_pro(user),
        "chat": {
            "used":  log.chat_count or 0,
            "limit": limits["chat_per_day"],
            "reset": "daily",
        },
        "ai_recs": {
            "used":  log.ai_recs_count or 0,
            "limit": limits["ai_recs_per_day"],
            "reset": "daily",
        },
    }
