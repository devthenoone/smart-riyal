"""Location-aware cheap deals for Qatar areas."""
import math
from typing import Optional

# ── Haversine distance (km) ───────────────────────────────────────────────────

def _dist(lat1, lon1, lat2, lon2):
    R = 6371
    dlat = math.radians(lat2 - lat1)
    dlon = math.radians(lon2 - lon1)
    a = (math.sin(dlat / 2) ** 2
         + math.cos(math.radians(lat1)) * math.cos(math.radians(lat2))
         * math.sin(dlon / 2) ** 2)
    return R * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a))


# ── Qatar area database ───────────────────────────────────────────────────────
# Each area has: lat, lng, name, and lists of cheap options nearby

QATAR_AREAS = [
    {
        "id": "industrial",
        "name": "Industrial Area",
        "lat": 25.2433, "lng": 51.4978,
        "description": "Cheapest food zone in Qatar — workers' cafeterias, Indian groceries",
        "grocery": [
            {"name": "Safari Hypermarket", "walk_min": 5,  "avg_monthly": 280, "note": "Cheapest Indian/Asian brands in Doha"},
            {"name": "Al Madina Supermarket", "walk_min": 8, "avg_monthly": 250, "note": "Bulk staples, cheapest flour/rice/oil"},
            {"name": "LuLu Industrial Area", "walk_min": 12, "avg_monthly": 300, "note": "Huge range, great bulk discounts"},
        ],
        "food": [
            {"name": "Indian Workers' Cafeterias", "avg_meal": 4,  "note": "Biryani, roti, curry — authentic and very cheap"},
            {"name": "Pakistani Dhabas",          "avg_meal": 5,  "note": "Chapati + daal combos from 4 QAR"},
            {"name": "Sri Lankan Canteens",       "avg_meal": 5,  "note": "Rice & curry plates, generous portions"},
            {"name": "Filipino Eateries",         "avg_meal": 6,  "note": "Adobo, sinigang, rice — filling and cheap"},
            {"name": "Shawarma Stands",           "avg_meal": 8,  "note": "Chicken shawarma wrap from 6–8 QAR"},
        ],
        "transport": "Qatar Bus Route 33/34 runs through Industrial Area — cheapest option (1–2 QAR/ride). Metro West Bay station ~15 min by bus.",
        "markets": [
            {"name": "Wholesale Vegetable Market", "note": "Open 6 AM – 12 PM, buy crates at wholesale prices"},
            {"name": "Fish Market (Old Port)",     "note": "15 min away — fresh hammour, safi from 20 QAR/kg"},
        ],
        "tip": "Best area in Qatar to eat out cheaply. A full meal costs 4–8 QAR. Buy groceries in bulk here and save 30–40% vs. Carrefour.",
    },
    {
        "id": "souq_waqif",
        "name": "Souq Waqif / Old Doha",
        "lat": 25.2867, "lng": 51.5395,
        "description": "Historic market area — local spices, cheap street food, dates",
        "grocery": [
            {"name": "Souq Waqif Spice Market", "walk_min": 2,  "avg_monthly": 60,  "note": "Bulk spices 50–70% cheaper than supermarkets"},
            {"name": "Al Asmakh Fresh Market",   "walk_min": 5,  "avg_monthly": 200, "note": "Local vegetables, fresh herbs at market prices"},
            {"name": "Family Food Centre Najma",  "walk_min": 15, "avg_monthly": 290, "note": "Budget supermarket nearby"},
        ],
        "food": [
            {"name": "Souq Waqif Food Stalls",  "avg_meal": 10, "note": "Machboos, harees, local Qatari dishes"},
            {"name": "Al Aker Sweets",           "avg_meal": 8,  "note": "Baklava, kunafa, Arabic sweets — share a box"},
            {"name": "Parisa Iranian Canteen",   "avg_meal": 12, "note": "Iranian rice dishes, very generous portions"},
            {"name": "Karak & Samboosa Stalls",  "avg_meal": 3,  "note": "Karak tea 1 QAR, samboosa 2 QAR — best snack deal"},
        ],
        "transport": "Near Gold Line Metro (Souq Waqif station). Bus routes 31/35 connect to Industrial Area and Al Sadd.",
        "markets": [
            {"name": "Dates & Honey Souq",    "note": "Buy Medjool dates in bulk — much cheaper than supermarkets"},
            {"name": "Animal & Pets Souq",    "note": "Fridays only — cheap local produce and curiosities"},
        ],
        "tip": "Buy spices and dry goods here — bulk spice mixes at 5 QAR beat supermarket prices by far. Karak tea is only 1 QAR.",
    },
    {
        "id": "al_sadd",
        "name": "Al Sadd",
        "lat": 25.2698, "lng": 51.5177,
        "description": "Central residential hub — mix of budget and mid-range options",
        "grocery": [
            {"name": "Al Meera Al Sadd",     "walk_min": 5,  "avg_monthly": 320, "note": "Local community supermarket, good deals on fresh produce"},
            {"name": "Carrefour Al Sadd",    "walk_min": 10, "avg_monthly": 450, "note": "Big range, check weekly promotions"},
            {"name": "Ansar Gallery",        "walk_min": 7,  "avg_monthly": 270, "note": "Cheap household goods and basic groceries"},
        ],
        "food": [
            {"name": "Al Sadd Street Cafeterias", "avg_meal": 8,  "note": "Mixed Asian-Arab canteens, set meals from 8 QAR"},
            {"name": "Hardee's / McDonald's",    "avg_meal": 18, "note": "Budget fast food, value meals under 20 QAR"},
            {"name": "Local Biryani Shops",      "avg_meal": 10, "note": "Chicken biryani + raita for 10–12 QAR"},
            {"name": "Shawarma Al Bawadi",       "avg_meal": 8,  "note": "Popular shawarma spot, 6–8 QAR each"},
        ],
        "transport": "Gold Line Metro (Al Sadd station) is walking distance. Connects to all major areas in 15–20 min.",
        "markets": [
            {"name": "Al Sadd Night Market (Fri–Sat)", "note": "Street vendors, cheap clothes and accessories"},
        ],
        "tip": "Al Meera is the best value supermarket in this area. Metro access makes it easy to reach Industrial Area for cheaper food runs.",
    },
    {
        "id": "al_rayyan",
        "name": "Al Rayyan",
        "lat": 25.2872, "lng": 51.4245,
        "description": "Western Doha — large hypermarkets with best bulk pricing",
        "grocery": [
            {"name": "LuLu Al Rayyan",       "walk_min": 8,  "avg_monthly": 300, "note": "One of the largest LuLu stores — best for bulk"},
            {"name": "Mega Mart",            "walk_min": 5,  "avg_monthly": 260, "note": "Consistently cheapest prices in Qatar for staples"},
            {"name": "Al Meera Muraikh",     "walk_min": 10, "avg_monthly": 310, "note": "Community prices, good local produce section"},
        ],
        "food": [
            {"name": "Al Rayyan Market Food Court", "avg_meal": 10, "note": "Mix of Asian and Arab canteens, daily specials"},
            {"name": "Cafeteria Row (Al Aziziya)",  "avg_meal": 7,  "note": "Pakistani/Indian workers canteens, very cheap"},
            {"name": "KFC / Pizza Hut (Al Rayyan)", "avg_meal": 20, "note": "Budget fast food option for a treat"},
        ],
        "transport": "Red Line Metro (Al Qassar station nearby). Own car is common here — fuel is cheap (1.65 QAR/L).",
        "markets": [
            {"name": "Al Rayyan Traditional Market", "note": "Fridays — fresh produce, eggs, cheese at farm prices"},
        ],
        "tip": "Mega Mart here has the cheapest bulk staples in Doha. If you have a car, do one big monthly shop here and save 25% vs. City Centre supermarkets.",
    },
    {
        "id": "al_wakra",
        "name": "Al Wakra",
        "lat": 25.1661, "lng": 51.6012,
        "description": "Coastal town south of Doha — fresh seafood, local market prices",
        "grocery": [
            {"name": "LuLu Al Wakra",           "walk_min": 10, "avg_monthly": 300, "note": "Full range, similar pricing to Doha LuLu stores"},
            {"name": "Al Wakra Co-op",           "walk_min": 5,  "avg_monthly": 270, "note": "Local cooperative — subsidised prices on some items"},
            {"name": "Al Wakra Vegetable Market","walk_min": 8,  "avg_monthly": 150, "note": "Open market, fresh local produce at wholesale prices"},
        ],
        "food": [
            {"name": "Al Wakra Corniche Cafes",  "avg_meal": 10, "note": "Fresh fish grills, machboos, cheaper than Doha restaurants"},
            {"name": "Al Wakra Fish Market Stalls","avg_meal": 20,"note": "Buy & grill fresh fish — hammour 25–35 QAR/kg"},
            {"name": "Local Biryani Houses",     "avg_meal": 8,  "note": "Cheap biryani in the old town area"},
        ],
        "transport": "Drive or Qatar Bus Route 105 from Al Wakra to Doha (30–40 min, ~2 QAR). No metro yet.",
        "markets": [
            {"name": "Al Wakra Fish Market",   "note": "Best fresh fish prices in Qatar — mornings only"},
            {"name": "Al Wakra Old Souq",      "note": "Traditional market, cheap spices, dates, household items"},
        ],
        "tip": "Buy your fish and seafood here — 30–40% cheaper than Doha supermarkets. The co-op has subsidised prices on staple goods.",
    },
    {
        "id": "lusail",
        "name": "Lusail City",
        "lat": 25.4237, "lng": 51.4897,
        "description": "New smart city north of Doha — modern but pricier; use nearby options",
        "grocery": [
            {"name": "Carrefour Lusail",     "walk_min": 10, "avg_monthly": 450, "note": "Fully stocked, international brands"},
            {"name": "Monoprix Marina",      "walk_min": 5,  "avg_monthly": 650, "note": "Premium — avoid unless needed"},
            {"name": "Al Meera Lusail",      "walk_min": 15, "avg_monthly": 320, "note": "Best value option in Lusail"},
        ],
        "food": [
            {"name": "Lusail Marina Food Court", "avg_meal": 25, "note": "Trendy spots — budget option is the food court"},
            {"name": "Filipino Canteens (workers area)", "avg_meal": 8, "note": "Construction area nearby has cheap canteens"},
            {"name": "Shawarma Spots on Lusail Blvd", "avg_meal": 10, "note": "Wrap meals from 8–12 QAR"},
        ],
        "transport": "Red Line Metro (Lusail QNB station). Best transport option — avoids traffic and parking costs.",
        "markets": [
            {"name": "Lusail Farmers Market (Thu–Fri)", "note": "Pop-up market, organic produce but pricier"},
        ],
        "tip": "Lusail is more expensive — use Al Meera for groceries and take the metro to Industrial Area for cheap meals (20 min ride, save 60% on food).",
    },
    {
        "id": "al_khor",
        "name": "Al Khor",
        "lat": 25.6807, "lng": 51.4980,
        "description": "Northern Qatar — very fresh seafood, dates, and lower living costs",
        "grocery": [
            {"name": "Al Khor Co-op",            "walk_min": 5,  "avg_monthly": 260, "note": "Cooperative prices — some of the cheapest in Qatar"},
            {"name": "Al Khor Hypermarket",      "walk_min": 8,  "avg_monthly": 290, "note": "Full grocery range at lower prices than Doha"},
            {"name": "Local Farms Direct",       "walk_min": 20, "avg_monthly": 120, "note": "Buy direct from farms — eggs, vegetables, herbs"},
        ],
        "food": [
            {"name": "Al Khor Corniche Grills",  "avg_meal": 15, "note": "Grilled fresh fish at low prices — local favourite"},
            {"name": "South Asian Cafeterias",   "avg_meal": 5,  "note": "Rice, curry, chapati — very cheap"},
            {"name": "Local Karak Shops",        "avg_meal": 2,  "note": "Karak 1–1.5 QAR, cheapest in Qatar"},
        ],
        "transport": "Qatar Bus Route 113 to Doha (1 hr, ~4 QAR). Own car strongly recommended — petrol is cheap.",
        "markets": [
            {"name": "Al Khor Fish Market",   "note": "Cheapest fresh fish in Qatar — open 5–10 AM"},
            {"name": "Al Khor Date Market",   "note": "Local Qatari dates at harvest prices (Sep–Nov)"},
            {"name": "Al Khor Goat Market",   "note": "Live animals — Eid/seasonal, very local"},
        ],
        "tip": "Al Khor has the lowest cost of living in Qatar. Fish here is the cheapest in the country. Co-op prices beat Doha by 15–20%.",
    },
    {
        "id": "the_pearl",
        "name": "The Pearl / Porto Arabia",
        "lat": 25.3705, "lng": 51.5522,
        "description": "Luxury island — expensive area; use nearby alternatives to save money",
        "grocery": [
            {"name": "Monoprix The Pearl",   "walk_min": 2,  "avg_monthly": 700, "note": "Very expensive — only for emergencies"},
            {"name": "Spinneys The Pearl",   "walk_min": 5,  "avg_monthly": 750, "note": "Premium pricing, great quality"},
            {"name": "Carrefour (West Bay)", "walk_min": 25, "avg_monthly": 450, "note": "Drive to West Bay Carrefour to save ~35%"},
        ],
        "food": [
            {"name": "Porto Arabia Cafes",       "avg_meal": 50,  "note": "Budget option here is the coffee shop chains"},
            {"name": "Food Court (The Pearl)",   "avg_meal": 30,  "note": "Cheaper than sit-down restaurants"},
            {"name": "Shawarma (Palm Tower area)","avg_meal": 12, "note": "Look for workers' stalls near construction zones"},
        ],
        "transport": "No metro on The Pearl — Uber/Careem from ~12 QAR to West Bay. Bus route 777 connects to Doha center.",
        "markets": [],
        "tip": "The Pearl is expensive to shop in. Drive or Uber to West Bay Carrefour for groceries — you will save 250–400 QAR/month on food alone.",
    },
    {
        "id": "west_bay",
        "name": "West Bay / Diplomatic Area",
        "lat": 25.3303, "lng": 51.5278,
        "description": "Business district — mix of pricey and affordable cafeteria options",
        "grocery": [
            {"name": "Carrefour City Centre",  "walk_min": 10, "avg_monthly": 450, "note": "Largest Carrefour in Qatar, good promotions"},
            {"name": "Ansar Gallery (nearby)", "walk_min": 15, "avg_monthly": 270, "note": "Basic household goods very cheaply"},
            {"name": "Al Meera West Bay",      "walk_min": 8,  "avg_monthly": 320, "note": "Community pricing, good for quick shops"},
        ],
        "food": [
            {"name": "Basement Cafeterias (Office Towers)", "avg_meal": 10, "note": "Office workers' canteens — set lunch for 8–12 QAR"},
            {"name": "Al Forno (Lunch Deals)",              "avg_meal": 25, "note": "Business lunch deals 12–3 PM"},
            {"name": "Shawarma & Juice Stands",             "avg_meal": 10, "note": "Quick lunch, 8–10 QAR for wrap + juice"},
            {"name": "Food Court (City Centre Mall)",       "avg_meal": 20, "note": "Budget fast food options"},
        ],
        "transport": "Red Line Metro (Corniche / West Bay stations). Best for getting to anywhere in Doha cheaply.",
        "markets": [
            {"name": "City Centre Weekend Market", "note": "Occasional craft/food markets in the mall atrium"},
        ],
        "tip": "Eat lunch in office tower basement cafeterias (open to public) for 8–10 QAR. Take the metro — parking costs 5–20 QAR/day in West Bay.",
    },
    {
        "id": "muaither",
        "name": "Muaither / Abu Hamour",
        "lat": 25.2270, "lng": 51.4684,
        "description": "South-west Doha residential area — good access to hypermarkets",
        "grocery": [
            {"name": "LuLu Abu Hamour",      "walk_min": 8,  "avg_monthly": 300, "note": "One of the best-stocked LuLu stores"},
            {"name": "Mega Mart (nearby)",   "walk_min": 15, "avg_monthly": 260, "note": "Drive 10 min for Qatar's cheapest staples"},
            {"name": "Al Meera Muaither",    "walk_min": 5,  "avg_monthly": 310, "note": "Convenient local option"},
        ],
        "food": [
            {"name": "Muaither Cafeteria Strip",  "avg_meal": 8,  "note": "Multiple South Asian canteens, rice + curry from 7 QAR"},
            {"name": "Al Adde Restaurant",        "avg_meal": 12, "note": "Cheap local Qatari food, machboos from 12 QAR"},
            {"name": "Shawarma & Falafel Shops",  "avg_meal": 7,  "note": "Falafel wrap 4 QAR, best budget snack"},
        ],
        "transport": "Qatar Bus Route 38/39 connects to Doha center (~40 min). Metro Red Line (Al Qassar) is 15 min drive/bus.",
        "markets": [
            {"name": "Muaither Friday Market", "note": "Secondhand goods, cheap produce, houseplants — Friday mornings"},
        ],
        "tip": "The Friday market here has incredibly cheap household items and fresh produce. Mega Mart is a short drive — combine trips to minimize fuel costs.",
    },
    {
        "id": "al_gharrafa",
        "name": "Al Gharrafa / Al Daayen",
        "lat": 25.3463, "lng": 51.4452,
        "description": "Growing northern suburb — mostly residential with local markets",
        "grocery": [
            {"name": "Al Meera Al Gharrafa",     "walk_min": 5,  "avg_monthly": 310, "note": "Well-stocked community supermarket"},
            {"name": "LuLu Al Gharrafa",         "walk_min": 10, "avg_monthly": 300, "note": "Good bulk buying options"},
            {"name": "Small Indian Groceries",   "walk_min": 8,  "avg_monthly": 200, "note": "Cheap spices, lentils, rice in bulk"},
        ],
        "food": [
            {"name": "Al Gharrafa Workers Cafeterias", "avg_meal": 7,  "note": "Construction-area canteens open to anyone"},
            {"name": "Local Karak Shops",              "avg_meal": 2,  "note": "Karak + bun for 3 QAR — morning staple"},
            {"name": "Biryani & Shawarma Row",         "avg_meal": 10, "note": "Multiple cheap eateries on main road"},
        ],
        "transport": "Red Line Metro (Al Gharrafa station). Great metro access — 15 min to West Bay, 25 min to Doha centre.",
        "markets": [
            {"name": "Al Gharrafa Weekend Vegetable Market", "note": "Thursday–Friday, fresh local produce at market prices"},
        ],
        "tip": "Metro access is excellent here. Skip driving to save parking + fuel. Local Indian grocery shops sell spices and lentils 40% cheaper than supermarkets.",
    },
    {
        "id": "madinat_khalifa",
        "name": "Madinat Khalifa",
        "lat": 25.2781, "lng": 51.4802,
        "description": "Established residential area — good local supermarkets, Aspire Zone nearby",
        "grocery": [
            {"name": "Carrefour Ezdan Mall",  "walk_min": 10, "avg_monthly": 450, "note": "Nearby full-size Carrefour"},
            {"name": "Al Meera Express",      "walk_min": 5,  "avg_monthly": 320, "note": "Quick daily shop, decent prices"},
            {"name": "Family Food Centre",    "walk_min": 8,  "avg_monthly": 290, "note": "Budget-friendly local chain"},
        ],
        "food": [
            {"name": "Aspire Park Cafeteria",          "avg_meal": 12, "note": "Cheap snacks near the free park — great for families"},
            {"name": "Ezdan Mall Food Court",          "avg_meal": 18, "note": "Mix of fast food, budget combos available"},
            {"name": "Street Cafeterias (C-Ring Road)","avg_meal": 8,  "note": "A row of cheap canteens just off C-Ring"},
        ],
        "transport": "Near Aspire Zone. Gold Line Metro (Bin Mahmoud station) ~10 min drive. Qatar Bus Route 47.",
        "markets": [
            {"name": "Aspire Zone Weekend Events", "note": "Occasional free outdoor events with food stalls"},
        ],
        "tip": "Aspire Zone is free — pack lunch and exercise there to save on gym fees. Family Food Centre is the cheapest supermarket in this area.",
    },
]


# ── Main lookup function ──────────────────────────────────────────────────────

def get_nearest_area(lat: float, lng: float, top_n: int = 1) -> list:
    """Return the nearest Qatar area(s) with cheap deal recommendations."""
    scored = []
    for area in QATAR_AREAS:
        d = _dist(lat, lng, area["lat"], area["lng"])
        scored.append({**area, "distance_km": round(d, 1)})
    scored.sort(key=lambda x: x["distance_km"])
    return scored[:top_n]


def get_all_areas() -> list:
    return [{"id": a["id"], "name": a["name"], "description": a["description"]} for a in QATAR_AREAS]


def get_deals_by_area_id(area_id: str) -> Optional[dict]:
    area = next((a for a in QATAR_AREAS if a["id"] == area_id), None)
    if not area:
        return None
    return get_deals_near(area["lat"], area["lng"])


def get_deals_near(lat: float, lng: float) -> dict:
    """Return cheap deals for the nearest area, plus context."""
    nearest = get_nearest_area(lat, lng, top_n=3)
    primary = nearest[0]
    also_nearby = [
        {"name": a["name"], "distance_km": a["distance_km"], "description": a["description"]}
        for a in nearest[1:]
    ]

    return {
        "area": primary["name"],
        "distance_km": primary["distance_km"],
        "description": primary["description"],
        "tip": primary["tip"],
        "grocery": primary["grocery"],
        "food": primary["food"],
        "transport": primary["transport"],
        "markets": primary["markets"],
        "also_nearby": also_nearby,
        "coordinates": {"lat": lat, "lng": lng},
    }
