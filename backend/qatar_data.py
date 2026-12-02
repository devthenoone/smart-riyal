"""Qatar-specific stores, gyms, restaurants, and lifestyle data."""

GROCERY_STORES = {
    "cheap": [
        {"name": "LuLu Hypermarket", "avg_monthly": 300, "note": "Best value bulk buys, Qatar's largest hypermarket"},
        {"name": "Safari Hypermarket", "avg_monthly": 280, "note": "Affordable Indian/Asian brands, great for meal prep"},
        {"name": "Family Food Centre", "avg_monthly": 290, "note": "Wide local selection, often has deals"},
        {"name": "Ansar Gallery", "avg_monthly": 270, "note": "Budget-friendly, good for household basics"},
        {"name": "Al Meera", "avg_monthly": 320, "note": "Community supermarket, local staples"},
    ],
    "middle": [
        {"name": "Carrefour", "avg_monthly": 450, "note": "International brands, good quality/price balance"},
        {"name": "Giant Stores", "avg_monthly": 420, "note": "Wide variety, good fresh produce"},
        {"name": "Al Meera Express", "avg_monthly": 400, "note": "Convenient locations across Doha"},
    ],
    "rich": [
        {"name": "Monoprix", "avg_monthly": 700, "note": "Premium French supermarket, high quality"},
        {"name": "Waitrose", "avg_monthly": 800, "note": "UK premium supermarket in City Centre"},
        {"name": "Spinneys", "avg_monthly": 750, "note": "Premium selection, expat favourites"},
    ]
}

GYMS = {
    "cheap": [
        {"name": "Local Community Gym", "monthly": 80, "note": "Basic equipment, no frills"},
        {"name": "Aspire Zone (public areas)", "monthly": 0, "note": "Free outdoor running/cycling tracks"},
        {"name": "Home Workout", "monthly": 0, "note": "YouTube/app-based, zero cost"},
        {"name": "Budget Gym (Industrial Area)", "monthly": 100, "note": "No-frills, basic weights"},
    ],
    "middle": [
        {"name": "Oxygen Gym", "monthly": 180, "note": "Popular chain, good equipment"},
        {"name": "Gold's Gym", "monthly": 220, "note": "Well-equipped, multiple locations"},
        {"name": "Curves", "monthly": 160, "note": "Circuit training, women-friendly"},
        {"name": "NRG Gym", "monthly": 200, "note": "Clean, good trainers available"},
    ],
    "rich": [
        {"name": "Aspire Zone Fitness", "monthly": 400, "note": "World-class Olympic facility"},
        {"name": "Four Seasons Hotel Gym", "monthly": 600, "note": "Luxury fitness, spa access"},
        {"name": "W Hotel Gym", "monthly": 550, "note": "Premium pool + gym"},
        {"name": "The Pearl Fitness", "monthly": 450, "note": "Premium location, modern equipment"},
    ]
}

TRANSPORT = {
    "cheap": [
        {"name": "Doha Metro", "monthly": 100, "note": "Cheapest option, Gold/Silver/Red lines"},
        {"name": "Qatar Bus (Mowasalat)", "monthly": 80, "note": "Very affordable, covers most areas"},
        {"name": "Shared Carpool", "monthly": 120, "note": "Split costs with colleagues"},
        {"name": "Walking/Cycling", "monthly": 0, "note": "Free, good for nearby areas"},
    ],
    "middle": [
        {"name": "Metro + Uber combo", "monthly": 200, "note": "Metro for long routes, Uber for last mile"},
        {"name": "Uber/Careem", "monthly": 250, "note": "Convenient, predictable pricing"},
        {"name": "Own Car (fuel)", "monthly": 300, "note": "Petrol is cheap in Qatar (~1.65 QAR/L)"},
    ],
    "rich": [
        {"name": "Own Car + Parking", "monthly": 500, "note": "Car loan + fuel + parking"},
        {"name": "Uber Black", "monthly": 800, "note": "Premium rides"},
    ]
}

FOOD_BUDGET_PLAN = {
    "cheap": {
        "budget": 400,
        "meals": [
            "Eggs (full tray ~15 QAR) - daily protein",
            "Rice (5kg ~12 QAR) - weekly staple",
            "Chicken (frozen bulk ~25 QAR/kg) - protein",
            "Oats (1kg ~8 QAR) - breakfast",
            "Bananas (1kg ~5 QAR) - snacks",
            "Tuna cans (~4 QAR each) - quick protein",
            "Yogurt (1L ~8 QAR) - dairy",
            "Bread (4 QAR) - daily",
        ],
        "meal_plan": "Cook at home 6/7 days. Meal prep on weekends.",
        "avoid": ["Talabat/Careem Food daily", "Cafeteria lunch daily", "Fancy karak > 3 QAR"],
        "karak_tip": "Make karak at home (10 cups for price of 2 outside)",
    },
    "middle": {
        "budget": 600,
        "meals": [
            "Fresh vegetables weekly ~80 QAR",
            "Quality meat/chicken ~150 QAR",
            "Dairy & eggs ~60 QAR",
            "Snacks & beverages ~80 QAR",
            "1-2 restaurant meals/week ~150 QAR",
        ],
        "meal_plan": "Cook 5 days, eat out 2 days on weekends.",
        "avoid": ["Daily Talabat orders", "Premium imported brands for basics"],
        "karak_tip": "Max 1 outside karak/day (save 120 QAR/month vs 3/day)",
    },
    "rich": {
        "budget": 1200,
        "meals": [
            "Premium supermarket shopping ~400 QAR",
            "Restaurant dining 4-5x/week ~600 QAR",
            "Fine dining monthly ~200 QAR",
        ],
        "meal_plan": "Mix of quality home cooking and restaurants.",
        "avoid": ["Overspending on unnecessary imports"],
        "karak_tip": "Premium cafe visits budgeted",
    }
}

LIFESTYLE_BUDGET_PERCENTAGES = {
    "cheap": {
        "food": 0.32,
        "transport": 0.12,
        "gym": 0.05,
        "clothing": 0.08,
        "entertainment": 0.05,
        "skincare": 0.03,
        "savings": 0.25,
        "emergency": 0.10,
    },
    "middle": {
        "food": 0.25,
        "transport": 0.10,
        "gym": 0.08,
        "clothing": 0.10,
        "entertainment": 0.08,
        "skincare": 0.04,
        "savings": 0.20,
        "emergency": 0.15,
    },
    "rich": {
        "food": 0.20,
        "transport": 0.08,
        "gym": 0.08,
        "clothing": 0.15,
        "entertainment": 0.12,
        "skincare": 0.05,
        "savings": 0.15,
        "emergency": 0.17,
    }
}

EXPENSE_CATEGORIES = [
    "Breakfast",
    "Lunch",
    "Dinner",
    "Food & Groceries",
    "Restaurants & Delivery",
    "Transport",
    "Gym & Sports",
    "Clothing & Shopping",
    "Entertainment",
    "Skincare & Personal Care",
    "Utilities",
    "Healthcare",
    "Education",
    "Savings",
    "Other",
]

CATEGORY_MAP = {
    "Food & Groceries": "food",
    "Restaurants & Delivery": "food",
    "Transport": "transport",
    "Gym & Sports": "gym",
    "Clothing & Shopping": "clothing",
    "Entertainment": "entertainment",
    "Skincare & Personal Care": "skincare",
    "Utilities": "other",
    "Healthcare": "other",
    "Education": "other",
    "Savings": "savings",
    "Other": "other",
}

DOHA_QUICK_TIPS = [
    "Karak tea outside costs 2-3 QAR. Making it home costs 0.30 QAR. Save 240+ QAR/month.",
    "Talabat/Careem Food delivery adds 10-25 QAR service fees per order. Cook 3 more days = 300 QAR saved.",
    "Qatar Metro Gold Class is same as Standard but 2x the price. Use Standard.",
    "LuLu Hypermarket Tuesday sales often have 10-30% off groceries.",
    "Aspire Zone outdoor track is completely free — better than paying 200 QAR/month for gym.",
    "Buying water in bulk (LuLu 6L x 6 = 14 QAR) vs individual 1.5L bottles saves 60 QAR/month.",
    "Ramadan sales in Qatar malls offer 30-70% discounts — stock up on clothes then.",
    "Petrol in Qatar is among cheapest in world (~1.65 QAR/L) — owning a car is viable for mid salaries.",
    "Pearl-Qatar restaurants are 2-3x more expensive than equivalent places in Wakrah or Bin Omran.",
    "Second-hand markets (Facebook Marketplace Qatar) can save 50-70% on furniture and appliances.",
    "Doha Festival City and Mall of Qatar have better deals than Villaggio and City Centre Doha.",
    "Qatar eSIM data plans (Ooredoo/Vodafone) — compare monthly packages, prepaid often beats postpaid.",
    "Power and water in Qatar is subsidized — electricity bills are much lower than Western countries.",
    "Many gyms offer free first-week trials — use these before committing to membership.",
    "Carpooling with colleagues can cut monthly transport costs by 40-60%.",
]

SALARY_BRACKETS = {
    "low": {"min": 0, "max": 3000, "label": "Low Income", "lifestyle": "cheap"},
    "lower_mid": {"min": 3001, "max": 6000, "label": "Lower Middle", "lifestyle": "cheap"},
    "middle": {"min": 6001, "max": 12000, "label": "Middle Income", "lifestyle": "middle"},
    "upper_mid": {"min": 12001, "max": 20000, "label": "Upper Middle", "lifestyle": "middle"},
    "high": {"min": 20001, "max": 999999, "label": "High Income", "lifestyle": "rich"},
}
