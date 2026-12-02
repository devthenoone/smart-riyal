"""AI engine for spending analysis, predictions, and recommendations."""

from datetime import datetime, timedelta
from collections import defaultdict
from qatar_data import (
    LIFESTYLE_BUDGET_PERCENTAGES, CATEGORY_MAP, DOHA_QUICK_TIPS,
    GROCERY_STORES, GYMS, TRANSPORT, FOOD_BUDGET_PLAN
)
import random


def get_fixed_expenses(user) -> float:
    return (user.rent or 0) + (user.internet or 0) + (user.mobile or 0)


def get_remaining_income(user) -> float:
    return user.salary - get_fixed_expenses(user)


def categorize_expenses(expenses) -> dict:
    totals = defaultdict(float)
    for exp in expenses:
        key = CATEGORY_MAP.get(exp.category, "other")
        totals[key] += exp.amount
    totals["food"] = totals.get("food", 0)
    return dict(totals)


def get_budget_plan(user) -> dict:
    remaining = get_remaining_income(user)
    pct = LIFESTYLE_BUDGET_PERCENTAGES.get(user.lifestyle_type, LIFESTYLE_BUDGET_PERCENTAGES["middle"])
    return {
        cat: round(remaining * pct_val, 2)
        for cat, pct_val in pct.items()
    }


def filter_current_month(expenses, month: int = None, year: int = None):
    if month and year:
        return [e for e in expenses if e.date.month == month and e.date.year == year]
    now = datetime.utcnow()
    return [e for e in expenses if e.date.month == now.month and e.date.year == now.year]


def generate_warnings(by_category: dict, budget_plan: dict, user) -> list:
    warnings = []
    remaining = get_remaining_income(user)

    for cat, spent in by_category.items():
        planned = budget_plan.get(cat, 0)
        if planned > 0 and spent > planned * 1.2:
            over = spent - planned
            warnings.append(
                f"⚠️ You overspent on {cat.replace('_', ' ').title()} by {over:.0f} QAR this month."
            )

    food_total = by_category.get("food", 0)
    if food_total > 0:
        delivery_pct = food_total / max(remaining, 1) * 100
        if delivery_pct > 35:
            warnings.append("🍔 Food spending exceeds 35% of your available income. Cook at home more often.")

    total_spent = sum(by_category.values())
    if total_spent > remaining * 0.90:
        warnings.append("🚨 You've spent over 90% of your available income this month — savings are at risk.")

    savings = by_category.get("savings", 0)
    goal = user.goal_savings
    if goal > 0 and savings < goal * 0.5:
        warnings.append(f"💰 You've saved {savings:.0f} QAR but your goal is {goal:.0f} QAR. Increase savings now.")

    return warnings


def generate_tips(by_category: dict, budget_plan: dict, user, expenses) -> list:
    tips = []
    remaining = get_remaining_income(user)
    lifestyle = user.lifestyle_type

    food_spent = by_category.get("food", 0)
    food_budget = budget_plan.get("food", 0)
    if food_spent > food_budget * 0.8:
        tip = FOOD_BUDGET_PLAN.get(lifestyle, FOOD_BUDGET_PLAN["middle"])
        tips.append(f"🥗 {tip['meal_plan']}")
        tips.append(f"☕ {tip['karak_tip']}")

    transport_spent = by_category.get("transport", 0)
    transport_budget = budget_plan.get("transport", 0)
    if transport_spent > transport_budget and lifestyle in ["cheap", "middle"]:
        tips.append("🚇 Use Doha Metro for long routes and walk short distances. Can save 100–150 QAR/month.")

    gym_spent = by_category.get("gym", 0)
    if lifestyle == "cheap" and gym_spent > 150:
        tips.append("🏋️ Aspire Zone outdoor track is FREE. Consider home workouts to cut gym costs.")

    clothing_spent = by_category.get("clothing", 0)
    clothing_budget = budget_plan.get("clothing", 0)
    if clothing_spent > clothing_budget:
        tips.append("👕 Wait for Qatar Ramadan/National Day sales for 30–70% clothing discounts.")

    total_spent = sum(by_category.values())
    potential_savings = remaining - total_spent
    if potential_savings > 200:
        tips.append(f"💡 You have {potential_savings:.0f} QAR unaccounted for — move it to savings before month end.")

    tips += random.sample(DOHA_QUICK_TIPS, min(2, len(DOHA_QUICK_TIPS)))
    return list(dict.fromkeys(tips))[:8]


def predict_end_of_month(expenses, current_month_expenses) -> dict:
    now = datetime.utcnow()
    day_of_month = now.day
    days_in_month = 30

    if not current_month_expenses or day_of_month == 0:
        return {"projected_total": 0, "days_elapsed": day_of_month}

    total_so_far = sum(e.amount for e in current_month_expenses)
    daily_rate = total_so_far / max(day_of_month, 1)
    projected = daily_rate * days_in_month

    return {
        "projected_total": round(projected, 2),
        "daily_rate": round(daily_rate, 2),
        "days_elapsed": day_of_month,
        "days_remaining": days_in_month - day_of_month,
        "spent_so_far": round(total_so_far, 2),
    }


def calculate_financial_score(user, by_category: dict, budget_plan: dict) -> tuple:
    score = 100
    remaining = get_remaining_income(user)
    total_spent = sum(by_category.values())

    savings_rate = (remaining - total_spent) / max(remaining, 1)
    if savings_rate < 0:
        score -= 40
    elif savings_rate < 0.10:
        score -= 20
    elif savings_rate < 0.20:
        score -= 10
    elif savings_rate >= 0.30:
        score += 5

    for cat, spent in by_category.items():
        planned = budget_plan.get(cat, 0)
        if planned > 0 and spent > planned * 1.3:
            score -= 10

    score = max(0, min(100, score))

    if score >= 80:
        label = "Excellent 🌟"
    elif score >= 65:
        label = "Good 👍"
    elif score >= 50:
        label = "Fair ⚠️"
    elif score >= 35:
        label = "Poor 📉"
    else:
        label = "Critical 🚨"

    return score, label


def build_recommendations(user, by_category: dict) -> list:
    """
    Build smart, budget-aware recommendations.
    Each section picks stores/gyms/transport based on the user's ACTUAL
    spending vs their budget — not just their lifestyle setting.
    """
    recommendations = []
    lifestyle      = user.lifestyle_type
    remaining      = get_remaining_income(user)
    pct            = LIFESTYLE_BUDGET_PERCENTAGES.get(lifestyle, LIFESTYLE_BUDGET_PERCENTAGES["middle"])

    food_spent      = by_category.get("food", 0)
    gym_spent       = by_category.get("gym", 0)
    transport_spent = by_category.get("transport", 0)
    total_spent     = sum(by_category.values())
    money_left      = max(0, remaining - total_spent)

    food_budget      = round(remaining * pct.get("food", 0.25))
    gym_budget       = round(remaining * pct.get("gym", 0.08))
    transport_budget = round(remaining * pct.get("transport", 0.10))

    # ── 1. Groceries ──────────────────────────────────────────────────────────
    if food_spent > food_budget * 1.15:
        # Overspending on food — push one tier cheaper for savings
        store_tier  = "cheap" if lifestyle != "cheap" else "cheap"
        over_by     = round(food_spent - food_budget)
        status      = "over_budget"
        ai_note     = (f"You're {over_by} QAR over your food budget this month. "
                       f"These affordable stores can help you save 150–300 QAR/month.")
    elif food_spent < food_budget * 0.60 and lifestyle == "cheap":
        # Under-spending — could upgrade slightly
        store_tier = "middle"
        status     = "saving"
        ai_note    = (f"You still have {round(food_budget - food_spent)} QAR of food budget left. "
                      f"You can afford better quality options this month.")
    else:
        store_tier = lifestyle
        status     = "on_track"
        ai_note    = (f"Your food spend ({round(food_spent)} QAR) is within your "
                      f"{food_budget} QAR budget. These stores match your lifestyle.")

    stores = GROCERY_STORES.get(store_tier, GROCERY_STORES["middle"])
    # Show cheapest alternative as a "switch & save" item if over budget
    switch_item = []
    if status == "over_budget" and lifestyle != "cheap":
        cheap_store = GROCERY_STORES["cheap"][0]
        current_avg = GROCERY_STORES.get(lifestyle, GROCERY_STORES["middle"])[0]["avg_monthly"]
        saving      = current_avg - cheap_store["avg_monthly"]
        switch_item = [{"name": f"💡 Switch to {cheap_store['name']}",
                        "detail": cheap_store["note"],
                        "cost": f"Save ~{saving} QAR/month"}]

    recommendations.append({
        "type":    "grocery",
        "title":   "Best Grocery Stores For You",
        "icon":    "🛒",
        "status":  status,
        "ai_note": ai_note,
        "items":   [{"name": s["name"], "detail": s["note"],
                     "cost": f"~{s['avg_monthly']} QAR/month"} for s in stores[:3]]
                   + switch_item,
    })

    # ── 2. Gym ────────────────────────────────────────────────────────────────
    if gym_spent > gym_budget * 1.20:
        gym_tier   = "cheap"
        over_by    = round(gym_spent - gym_budget)
        status     = "over_budget"
        ai_note    = (f"Gym costs are {over_by} QAR over budget. "
                      f"Try these free or low-cost options to save {over_by}+ QAR/month.")
    elif gym_spent == 0:
        gym_tier   = lifestyle
        status     = "on_track"
        ai_note    = (f"You haven't logged any gym expenses yet. "
                      f"Here are options that fit your {lifestyle} lifestyle and budget.")
    else:
        gym_tier   = lifestyle
        status     = "on_track"
        ai_note    = (f"Your gym spend ({round(gym_spent)} QAR) is within your "
                      f"{gym_budget} QAR budget. Keep it up!")

    gyms_list = GYMS.get(gym_tier, GYMS["middle"])
    # Always show Aspire Zone free option if tight on budget
    aspire = {"name": "Aspire Zone (free tracks)", "detail": "Free outdoor running & cycling — world-class facility", "cost": "0 QAR/month"}
    gym_items = [{"name": g["name"], "detail": g["note"], "cost": f"{g['monthly']} QAR/month"} for g in gyms_list[:3]]
    if money_left < 300 and not any(i["cost"] == "0 QAR/month" for i in gym_items):
        gym_items.append(aspire)

    recommendations.append({
        "type":    "gym",
        "title":   "Recommended Gyms",
        "icon":    "🏋️",
        "status":  status,
        "ai_note": ai_note,
        "items":   gym_items,
    })

    # ── 3. Transport ──────────────────────────────────────────────────────────
    if transport_spent > transport_budget * 1.20:
        transport_tier = "cheap"
        over_by        = round(transport_spent - transport_budget)
        status         = "over_budget"
        ai_note        = (f"Transport is {over_by} QAR over budget this month. "
                          f"Switching to metro/bus could save you {over_by}–{over_by + 100} QAR/month.")
    elif transport_spent == 0:
        transport_tier = lifestyle
        status         = "on_track"
        ai_note        = ("No transport expenses logged yet. "
                          "Here are the best options for your lifestyle in Doha.")
    else:
        transport_tier = lifestyle
        status         = "on_track"
        ai_note        = (f"Your transport spend ({round(transport_spent)} QAR) looks good. "
                          f"Your budget allows {transport_budget} QAR — you're on track.")

    transport_list = TRANSPORT.get(transport_tier, TRANSPORT["middle"])
    recommendations.append({
        "type":    "transport",
        "title":   "Smart Transport Options",
        "icon":    "🚇",
        "status":  status,
        "ai_note": ai_note,
        "items":   [{"name": t["name"], "detail": t["note"],
                     "cost": f"~{t['monthly']} QAR/month"} for t in transport_list[:3]],
    })

    # ── 4. Food / Meal Plan ───────────────────────────────────────────────────
    # Adjust meal plan tier based on remaining money left this month
    if money_left < 200:
        meal_tier  = "cheap"
        status     = "over_budget"
        ai_note    = (f"You only have {round(money_left)} QAR left this month. "
                      f"This budget meal plan will help you get through the rest of the month.")
    elif money_left > food_budget * 0.5 and lifestyle != "cheap":
        meal_tier  = lifestyle
        status     = "on_track"
        ai_note    = (f"You have {round(money_left)} QAR remaining — your meal plan is comfortably within reach.")
    else:
        meal_tier  = lifestyle
        status     = "on_track"
        ai_note    = (f"Meal plan tailored for your {lifestyle} lifestyle "
                      f"and {food_budget} QAR monthly food budget.")

    food_plan = FOOD_BUDGET_PLAN.get(meal_tier, FOOD_BUDGET_PLAN["middle"])
    recommendations.append({
        "type":    "food",
        "title":   "Meal Plan Strategy",
        "icon":    "🥗",
        "status":  status,
        "ai_note": ai_note,
        "items":   [
            {"name": "Meal Strategy",
             "detail": food_plan["meal_plan"],
             "cost": f"~{food_plan['budget']} QAR/month"},
            {"name": "Money-saving tip",
             "detail": food_plan["karak_tip"],
             "cost": "Save 100–200 QAR"},
            {"name": "Avoid",
             "detail": ", ".join(food_plan["avoid"][:2]),
             "cost": "Save 200–400 QAR"},
        ],
    })

    return recommendations


def generate_full_report(user, all_expenses: list, month: int = None, year: int = None) -> dict:
    current = filter_current_month(all_expenses, month=month, year=year)
    fixed = get_fixed_expenses(user)
    remaining = get_remaining_income(user)
    budget_plan = get_budget_plan(user)
    by_category = categorize_expenses(current)
    total_spent = sum(by_category.values())
    total_savings = max(0, remaining - total_spent)
    savings_rate = (total_savings / max(remaining, 1)) * 100

    warnings = generate_warnings(by_category, budget_plan, user)
    tips = generate_tips(by_category, budget_plan, user, current)
    score, score_label = calculate_financial_score(user, by_category, budget_plan)
    predictions = predict_end_of_month(all_expenses, current)
    recommendations = build_recommendations(user, by_category)

    return {
        "monthly_summary": {
            "salary": user.salary,
            "fixed_expenses": round(fixed, 2),
            "remaining_income": round(remaining, 2),
            "total_spent": round(total_spent, 2),
            "total_savings": round(total_savings, 2),
            "savings_rate": round(savings_rate, 1),
            "by_category": {k: round(v, 2) for k, v in by_category.items()},
            "budget_plan": budget_plan,
            "warnings": warnings,
            "tips": tips,
        },
        "predictions": predictions,
        "recommendations": recommendations,
        "score": score,
        "score_label": score_label,
    }
