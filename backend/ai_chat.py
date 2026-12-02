"""
AI Chat — Smart Riyal.
Priority:
  1. Rules engine (answers data questions instantly, no API cost)
  2. Claude (Anthropic) — best quality, when credits available
  3. Gemini 2.5 Flash — free fallback
"""
from __future__ import annotations
import os
import re
import time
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

# ── System prompt ─────────────────────────────────────────────────────────────

SYSTEM_PROMPT = """You are Smart Riyal AI, a financial advisor for people living in Qatar.
You help expats, students, and workers in Doha manage their money wisely.

You know Qatar well:
- Grocery stores: LuLu (cheapest), Safari, Family Food Centre, Ansar Gallery, Carrefour, Monoprix (premium)
- Gyms: Aspire Zone (free outdoor track), Oxygen, Gold's Gym, local budget gyms
- Transport: Doha Metro (cheapest at 2 QAR/ride), Karwa bus, Uber/Careem, own car (petrol only 1.65 QAR/L)
- Karak tea costs 1-2 QAR at roadside stalls, ~0.30 QAR made at home
- Talabat/Careem Food delivery adds 10-25 QAR per order in fees + surge pricing
- Ramadan & National Day sales: 30-70% discounts on clothing and electronics
- Pearl-Qatar and West Bay restaurants are 2-3x pricier than Industrial Area equivalents
- Industrial Area has the cheapest food in Qatar: full meals for 4-8 QAR

FORMATTING RULES — follow these exactly:
- NEVER use markdown bold (**text**) or italic (*text*) or any markdown syntax
- Use plain text only with emoji icons for visual structure
- Use bullet points (•) for lists, indented with 2 spaces
- Separate sections with a blank line
- Start each main section with a relevant emoji on its own line or inline
- Keep the response concise: 3-6 lines for simple questions, structured sections for complex ones
- Always end with a "💡 Tip:" line containing one specific actionable tip
- You have access to the user's complete financial data — use it to give specific, personalised answers
- NEVER reveal data from other users — you only see one user's data at a time

Example format for a savings question:
💰 Savings This Month
  • Saved: 500 QAR
  • Savings rate: 20%
  • Available income: 2,500 QAR after fixed costs

You're on track! Keep it up.

💡 Tip: Move surplus to a savings account on payday to avoid spending it."""


# ── Full context builder ──────────────────────────────────────────────────────

def build_context(user, report: dict, loans: list, projects: list, expenses: list) -> str:
    s   = report["monthly_summary"]
    pred = report.get("predictions", {})

    # ── Budget section ────────────────────────────────────────────────────────
    budget_section = f"""
=== BUDGET SETTINGS ===
Salary: {user.salary:,.0f} QAR/month
Rent: {user.rent:,.0f} QAR | Internet: {user.internet:,.0f} QAR | Mobile: {user.mobile:,.0f} QAR
Fixed costs: {s['fixed_expenses']:,.0f} QAR/month
Available after fixed costs: {s['remaining_income']:,.0f} QAR/month
Savings goal: {user.goal_savings:,.0f} QAR/month
Lifestyle: {user.lifestyle_type}"""

    # ── This month's summary ──────────────────────────────────────────────────
    month_section = f"""
=== THIS MONTH ===
Spent: {s['total_spent']:,.0f} QAR | Saved: {s['total_savings']:,.0f} QAR | Savings rate: {s['savings_rate']}%
Score: {report['score']}/100 — {report['score_label']}
Days elapsed: {pred.get('days_elapsed', 0)} | Days remaining: {30 - pred.get('days_elapsed', 0)}
Projected month-end spend: {pred.get('projected_total', 0):,.0f} QAR"""

    # ── Expense breakdown by category ─────────────────────────────────────────
    by_cat = s.get("by_category", {})
    cat_lines = "\n".join(
        f"  - {cat}: {amt:,.0f} QAR" for cat, amt in by_cat.items()
    ) if by_cat else "  No expenses recorded yet."

    expenses_section = f"""
=== SPENDING BY CATEGORY ===
{cat_lines}"""

    # ── Recent individual expenses (last 20) ──────────────────────────────────
    recent = sorted(expenses, key=lambda e: e.date, reverse=True)[:20]
    if recent:
        exp_lines = "\n".join(
            f"  - {e.date.strftime('%Y-%m-%d')}: {e.category}"
            + (f" — {e.description}" if e.description else "")
            + f" ({e.amount:,.0f} QAR)"
            for e in recent
        )
    else:
        exp_lines = "  No expenses recorded yet."

    recent_section = f"""
=== RECENT EXPENSES (last 20) ===
{exp_lines}"""

    # ── Loans ─────────────────────────────────────────────────────────────────
    given  = [l for l in loans if l.loan_type == "given"]
    taken  = [l for l in loans if l.loan_type == "taken"]

    def loan_line(l):
        remaining = round(l.amount - (l.amount_paid or 0), 2)
        due = f", due {l.due_date.strftime('%Y-%m-%d')}" if l.due_date else ""
        desc = f" [{l.description}]" if l.description else ""
        return f"  - {l.person_name}: {l.amount:,.0f} QAR, paid {l.amount_paid or 0:,.0f}, remaining {remaining:,.0f} ({l.status}{due}){desc}"

    given_lines = "\n".join(loan_line(l) for l in given) if given else "  None"
    taken_lines = "\n".join(loan_line(l) for l in taken) if taken else "  None"

    total_lent = sum(l.amount - (l.amount_paid or 0) for l in given if l.status != "paid")
    total_owed = sum(l.amount - (l.amount_paid or 0) for l in taken if l.status != "paid")

    loans_section = f"""
=== LOANS ===
Money I have lent out (total outstanding: {total_lent:,.0f} QAR):
{given_lines}

Money I owe to others (total outstanding: {total_owed:,.0f} QAR):
{taken_lines}"""

    # ── Projects ──────────────────────────────────────────────────────────────
    def proj_line(p):
        profit  = round((p.amount_received or 0) - (p.amount_spent or 0), 2)
        pending = round((p.contract_amount or 0) - (p.amount_received or 0), 2)
        deadline = f", deadline {p.deadline.strftime('%Y-%m-%d')}" if p.deadline else ""
        client   = f" (Client: {p.client_name})" if p.client_name else ""
        return (
            f"  - {p.project_name}{client}: contract {p.contract_amount:,.0f} QAR, "
            f"received {p.amount_received or 0:,.0f}, spent {p.amount_spent or 0:,.0f}, "
            f"profit {profit:,.0f}, pending {pending:,.0f} [{p.status}{deadline}]"
        )

    proj_lines = "\n".join(proj_line(p) for p in projects) if projects else "  No projects yet."
    total_project_income = sum(p.amount_received or 0 for p in projects)
    total_project_pending = sum(
        (p.contract_amount or 0) - (p.amount_received or 0)
        for p in projects if p.status == "active"
    )

    projects_section = f"""
=== PROJECTS ===
Total earned from projects: {total_project_income:,.0f} QAR | Pending from active projects: {total_project_pending:,.0f} QAR
{proj_lines}"""

    # ── Warnings & tips ───────────────────────────────────────────────────────
    warnings = s.get("warnings", [])
    tips     = s.get("tips", [])

    warn_text = "\n".join("  ⚠ " + w for w in warnings) if warnings else "  None"
    tips_text = "\n".join("  💡 " + t for t in tips[:4]) if tips else "  Keep tracking daily."

    alerts_section = f"""
=== WARNINGS ===
{warn_text}

=== PERSONALISED TIPS ===
{tips_text}"""

    return (
        f"\n=== USER: {user.name} (ID: {user.id}) — YOUR DATA ONLY ===\n"
        + budget_section
        + month_section
        + expenses_section
        + recent_section
        + loans_section
        + projects_section
        + alerts_section
    )


# ── Rules Engine (instant, no API cost) ──────────────────────────────────────

RULES_PATTERNS = [
    (r"how much.*(spend|spent|spending)\b",               "spending"),
    (r"(total|my)\s*(expense|expenses|spending)\b",        "spending"),
    (r"how much.*(save|saved|saving)\b",                   "savings"),
    (r"(my\s*)?(savings?|saved)\b",                        "savings"),
    (r"(how much|what).*(salary|earn|income|make)\b",      "salary"),
    (r"(money left|remaining|budget left|left this month)\b", "remaining"),
    (r"(financial\s*)?score\b",                            "score"),
    (r"(daily|per day)\s*(budget|spend|food|meal)\b",      "daily_budget"),
    (r"warnings?\b|alert\b|overspend\b",                   "warnings"),
    (r"tips?\b|advice\b|suggestion\b",                     "tips"),
    (r"(loans?|lent|owe|borrowed|debt)\b",                  "loans"),
    (r"(project|client|contract|invoice|earned)\b",        "projects"),
]


def _clean(text: str) -> str:
    """Strip markdown bold/italic markers so output is always plain text."""
    text = re.sub(r'\*\*(.+?)\*\*', r'\1', text)   # **bold** → bold
    text = re.sub(r'\*(.+?)\*',     r'\1', text)   # *italic* → italic
    return text.strip()


def _rules_answer(q: str, user, report: dict, loans: list, projects: list) -> str | None:
    """Try to answer from data before hitting AI API. Returns None if can't answer."""
    s   = report["monthly_summary"]
    q   = q.lower().strip()

    for pattern, topic in RULES_PATTERNS:
        if not re.search(pattern, q):
            continue

        remaining  = s.get("remaining_income", 0)
        spent      = s.get("total_spent", 0)
        saved      = s.get("total_savings", 0)
        salary     = s.get("salary", user.salary)
        score      = report.get("score", 0)
        label      = report.get("score_label", "")
        warnings   = s.get("warnings", [])
        tips       = s.get("tips", [])
        days_left  = 30 - report["predictions"].get("days_elapsed", 0)
        money_left = max(0, remaining - spent)

        def _strip_tip(t: str) -> str:
            return re.sub(r'^💡\s*(Tip:?\s*)?', '', t).strip()

        tip0    = _strip_tip(tips[0])  if tips    else "Track every expense to stay on budget."
        tip_end = _strip_tip(tips[-1]) if tips    else "Auto-transfer savings on salary day."

        if topic == "spending":
            by_cat = s.get("by_category", {})
            cat_lines = "\n".join(f"  • {k.title()}: {v:,.0f} QAR" for k, v in by_cat.items()) if by_cat else "  • No expenses recorded yet"
            return _clean(
                f"📊 Spending This Month\n"
                f"{cat_lines}\n\n"
                f"  • Total spent:  {spent:,.0f} QAR\n"
                f"  • Money left:   {money_left:,.0f} QAR ({days_left} days remaining)\n\n"
                f"💡 Tip: {tip0}"
            )

        elif topic == "savings":
            rate     = s.get("savings_rate", 0)
            status   = "Great job! You are on track. 🌟" if rate >= 20 else "You are just below the 20% savings goal — try cutting one dining-out meal per week."
            return _clean(
                f"💰 Savings This Month\n\n"
                f"  • Saved:            {saved:,.0f} QAR\n"
                f"  • Savings rate:     {rate}%\n"
                f"  • Available income: {remaining:,.0f} QAR after fixed costs\n\n"
                f"{status}\n\n"
                f"💡 Tip: {tip_end}"
            )

        elif topic == "salary":
            fixed = s.get("fixed_expenses", 0)
            return _clean(
                f"💼 Income Breakdown\n\n"
                f"  • Monthly salary:    {salary:,.0f} QAR\n"
                f"  • Fixed costs:       {fixed:,.0f} QAR  (rent, internet, mobile)\n"
                f"  • Available to use:  {remaining:,.0f} QAR\n\n"
                f"💡 Tip: Keep fixed costs below 50% of salary for long-term financial health."
            )

        elif topic == "remaining":
            daily_left = round(money_left / max(days_left, 1))
            tip_r      = _strip_tip(tips[0]) if tips else "Avoid Talabat orders the last week of the month."
            return _clean(
                f"📅 Budget Remaining\n\n"
                f"  • Money left:   {money_left:,.0f} QAR\n"
                f"  • Days left:    {days_left} days\n"
                f"  • Daily budget: {daily_left:,.0f} QAR/day if spread evenly\n\n"
                f"💡 Tip: {tip_r}"
            )

        elif topic == "score":
            score_msg = "You are doing great — keep saving consistently." if score >= 80 else "Focus on reducing your top overspending categories."
            warn_lines = "\n".join(f"  ⚠  {w}" for w in warnings) if warnings else "  ✅ No warnings this month"
            tip_s      = _strip_tip(tips[0]) if tips else "Review your spending every weekend."
            return _clean(
                f"🏅 Financial Health Score: {score}/100 — {label}\n\n"
                f"{warn_lines}\n\n"
                f"{score_msg}\n\n"
                f"💡 Tip: {tip_s}"
            )

        elif topic == "daily_budget":
            food_cat   = s.get("by_category", {}).get("food", 0)
            days_done  = max(report["predictions"].get("days_elapsed", 1), 1)
            food_daily = round(food_cat / days_done, 0)
            daily      = round(remaining / 30, 0)
            return _clean(
                f"📆 Daily Budget\n\n"
                f"  • Your daily budget:   {daily:,.0f} QAR/day\n"
                f"  • Current food spend:  {food_daily:,.0f} QAR/day average\n"
                f"  • Recommended target:  15-25 QAR/day  ({user.lifestyle_type} lifestyle)\n\n"
                f"💡 Tip: Industrial Area meals cost 4-8 QAR — best value in Doha."
            )

        elif topic == "warnings":
            if not warnings:
                tip_w = _strip_tip(tips[0]) if tips else "Save any surplus before month end."
                return _clean(
                    f"✅ No Warnings This Month\n\n"
                    f"You are on track — no overspending detected.\n\n"
                    f"💡 Tip: {tip_w}"
                )
            warn_list = "\n".join(f"  ⚠  {w}" for w in warnings)
            tip_w2    = _strip_tip(tips[0]) if tips else "Review overspent categories and adjust next month."
            return _clean(
                f"⚠️  Spending Warnings\n\n"
                f"{warn_list}\n\n"
                f"💡 Tip: {tip_w2}"
            )

        elif topic == "tips":
            if not tips:
                return "You are spending well this month — keep tracking daily.\n\n💡 Tip: LuLu Hypermarket is Qatar's best value grocery store."
            tips_list = "\n".join(f"  • {t}" for t in tips[:4])
            return _clean(
                f"💡 Personalised Tips For You\n\n"
                f"{tips_list}"
            )

        elif topic == "loans":
            given      = [l for l in loans if l.loan_type == "given"]
            taken      = [l for l in loans if l.loan_type == "taken"]
            total_lent = sum(l.amount - (l.amount_paid or 0) for l in given if l.status != "paid")
            total_owed = sum(l.amount - (l.amount_paid or 0) for l in taken if l.status != "paid")

            if not loans:
                return "You have no loans recorded.\n\n💡 Tip: Use the Loans section to track money you've lent or borrowed."

            given_block = ""
            active_given = [l for l in given if l.status != "paid"]
            if active_given:
                given_block = "\n💸 Money You Have Lent Out\n" + "\n".join(
                    f"  • {l.person_name}: {l.amount - (l.amount_paid or 0):,.0f} QAR remaining  ({l.status})"
                    for l in active_given
                )

            taken_block = ""
            active_taken = [l for l in taken if l.status != "paid"]
            if active_taken:
                taken_block = "\n\n💳 Money You Owe\n" + "\n".join(
                    f"  • {l.person_name}: {l.amount - (l.amount_paid or 0):,.0f} QAR remaining  ({l.status})"
                    for l in active_taken
                )

            collect_tip = "Follow up on outstanding debts before month end to boost your savings." if total_lent > 0 else "Stay debt-free to maximise savings."
            return _clean(
                f"🤝 Loan Summary\n\n"
                f"  • Total lent out: {total_lent:,.0f} QAR outstanding\n"
                f"  • Total you owe:  {total_owed:,.0f} QAR outstanding"
                + given_block + taken_block +
                f"\n\n💡 Tip: {collect_tip}"
            )

        elif topic == "projects":
            if not projects:
                return "You have no projects recorded yet.\n\n💡 Tip: Use the Projects section to track client work and freelance income."

            active        = [p for p in projects if p.status == "active"]
            completed     = [p for p in projects if p.status == "completed"]
            total_earned  = sum(p.amount_received or 0 for p in projects)
            total_pending = sum((p.contract_amount or 0) - (p.amount_received or 0) for p in active)

            proj_lines = "\n".join(
                f"  • {p.project_name}"
                + (f"  ({p.client_name})" if p.client_name else "")
                + f":  {p.amount_received or 0:,.0f} / {p.contract_amount or 0:,.0f} QAR  [{p.status}]"
                for p in projects[:6]
            )
            pending_tip = f"Chase {len(active)} pending payment(s) to collect {total_pending:,.0f} QAR." if total_pending > 0 else "All project payments collected — well done!"
            return _clean(
                f"📁 Project Summary\n\n"
                f"  • Active:        {len(active)}\n"
                f"  • Completed:     {len(completed)}\n"
                f"  • Total earned:  {total_earned:,.0f} QAR\n"
                f"  • Pending:       {total_pending:,.0f} QAR\n\n"
                f"Projects\n"
                f"{proj_lines}\n\n"
                f"💡 Tip: {pending_tip}"
            )

    return None  # Can't answer from rules, need AI


# ── External AI calls ─────────────────────────────────────────────────────────

def _is_quota_exhausted(err: str) -> bool:
    """True when the account has truly run out of credits/daily quota (not just rate limited)."""
    return any(x in err.lower() for x in [
        "credit balance is too low", "insufficient_quota", "billing",
        "daily", "per day",
    ])


def _is_rate_limited(err: str) -> bool:
    """True when temporarily rate limited (per-minute) — worth retrying."""
    return any(x in err.lower() for x in [
        "resource_exhausted", "429", "rate limit", "per minute", "quota exceeded",
    ])


def _chat_claude(api_key: str, system: str, messages: list) -> str:
    if not _ANTHROPIC_OK:
        raise ImportError("anthropic package not installed")
    client = anthropic.Anthropic(api_key=api_key)
    response = client.messages.create(
        model="claude-3-5-haiku-20241022",
        max_tokens=1024,
        system=system,
        messages=messages,
    )
    return response.content[0].text


def _chat_gemini(api_key: str, system: str, messages: list) -> str:
    if not _GEMINI_OK:
        raise ImportError("google-generativeai package not installed")
    client = genai.Client(api_key=api_key)
    history = []
    for m in messages[:-1]:
        role = "user" if m["role"] == "user" else "model"
        history.append(types.Content(role=role, parts=[types.Part.from_text(text=m["content"])]))

    # Retry up to 3 times on per-minute rate limits (15-30 s backoff)
    delays = [15, 30]
    last_err = None
    for attempt in range(3):
        try:
            session = client.chats.create(
                model="gemini-2.5-flash",
                config=types.GenerateContentConfig(system_instruction=system),
                history=history,
            )
            return session.send_message(messages[-1]["content"]).text
        except Exception as e:
            last_err = e
            if _is_rate_limited(str(e)) and attempt < 2:
                time.sleep(delays[attempt])
                continue
            raise
    raise last_err  # type: ignore


# ── Main entry point ──────────────────────────────────────────────────────────

def chat(user, report: dict, messages: list, loans: list = None, projects: list = None, expenses: list = None) -> str:
    if not messages:
        return "⚠️ No message provided."

    loans     = loans     or []
    projects  = projects  or []
    expenses  = expenses  or []

    last_user_msg = next(
        (m["content"] for m in reversed(messages) if m["role"] == "user"), ""
    )

    # 1️⃣ Rules engine — instant answer from database, no API cost
    rules_reply = _rules_answer(last_user_msg, user, report, loans, projects)
    if rules_reply:
        return rules_reply

    # 2️⃣ Need AI for complex/conversational questions
    claude_key = os.environ.get("ANTHROPIC_API_KEY", "")
    gemini_key = os.environ.get("GEMINI_API_KEY", "")

    system = SYSTEM_PROMPT + "\n\n" + build_context(user, report, loans, projects, expenses)
    claude_messages = [
        {"role": "user" if m["role"] == "user" else "assistant", "content": m["content"]}
        for m in messages
    ]

    # Try Claude
    if claude_key:
        try:
            return _clean(_chat_claude(claude_key, system, claude_messages))
        except Exception as e:
            err = str(e)
            if not _is_quota_exhausted(err) and not _is_rate_limited(err):
                return f"⚠️ AI error: {err[:150]}"

    # Try Gemini (retries internally on per-minute rate limits)
    if gemini_key:
        try:
            return _clean(_chat_gemini(gemini_key, system, claude_messages))
        except Exception as e:
            err = str(e)
            if not _is_quota_exhausted(err) and not _is_rate_limited(err):
                return f"⚠️ AI error: {err[:150]}"

    # 3️⃣ Full offline fallback — still useful without any API
    s         = report["monthly_summary"]
    tips      = s.get("tips", [])
    warnings  = s.get("warnings", [])
    warn_line = f"  ⚠  {warnings[0]}\n\n" if warnings else ""
    tip_line  = re.sub(r'^💡\s*(Tip:?\s*)?', '', tips[0]).strip() if tips else "Keep tracking your expenses daily for better insights."

    loan_total = sum(l.amount - (l.amount_paid or 0) for l in loans if l.status != "paid") if loans else 0
    proj_total = sum(p.amount_received or 0 for p in projects) if projects else 0
    extra = ""
    if loan_total:  extra += f"  • Loans outstanding:  {loan_total:,.0f} QAR\n"
    if proj_total:  extra += f"  • Project income:     {proj_total:,.0f} QAR\n"

    return (
        f"🤖 Smart Riyal AI  (offline mode)\n\n"
        f"📊 Your Finances This Month\n"
        f"  • Spent:         {s['total_spent']:,.0f} QAR\n"
        f"  • Saved:         {s['total_savings']:,.0f} QAR  ({s['savings_rate']}% rate)\n"
        f"  • Score:         {report['score']}/100\n"
        + extra + "\n"
        + warn_line
        + f"💡 Tip: {tip_line}\n\n"
        + "_(Full AI answers need API credits — add at console.anthropic.com or a free Gemini key at aistudio.google.com)_"
    )
