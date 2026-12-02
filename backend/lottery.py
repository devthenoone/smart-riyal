"""Prize Draw / Lottery system.

Legal note: In Qatar, operating a lottery for monetary gain requires a licence
from the Ministry of Commerce. This system is implemented as a promotional
prize draw — consult a legal advisor before going live with real money.
"""
import random
from datetime import datetime, timedelta
from sqlalchemy.orm import Session
from sqlalchemy import func
import models


# ── Seed default draw if none exists ─────────────────────────────────────────

def ensure_active_draw(db: Session) -> models.LotteryDraw:
    draw = db.query(models.LotteryDraw).filter(
        models.LotteryDraw.status == "open"
    ).first()
    if not draw:
        draw = models.LotteryDraw(
            prize_name="iPhone 17 Pro Max 512GB",
            prize_description="The latest iPhone — 512 GB, Natural Titanium. Delivered to your door in Qatar.",
            prize_value_qar=6500,
            ticket_price_qar=1.0,
            max_tickets=50000,
            total_tickets=0,
            draw_date=datetime.utcnow() + timedelta(days=30),
            status="open",
        )
        db.add(draw)
        db.commit()
        db.refresh(draw)
    return draw


def buy_tickets(db: Session, user_id: int, draw_id: int, quantity: int) -> dict:
    draw = db.query(models.LotteryDraw).filter(
        models.LotteryDraw.id == draw_id,
        models.LotteryDraw.status == "open",
    ).first()
    if not draw:
        return {"error": "Draw not found or already closed"}

    remaining = draw.max_tickets - draw.total_tickets
    if quantity > remaining:
        return {"error": f"Only {remaining} tickets left in this draw"}

    tickets = []
    for _ in range(quantity):
        draw.total_tickets += 1
        t = models.LotteryTicket(
            draw_id=draw_id,
            user_id=user_id,
            ticket_number=draw.total_tickets,
        )
        db.add(t)
        tickets.append(draw.total_tickets)

    db.commit()
    return {
        "success": True,
        "tickets": tickets,
        "total_cost_qar": quantity * draw.ticket_price_qar,
        "your_tickets_in_draw": get_user_tickets_count(db, user_id, draw_id),
    }


def get_user_tickets_count(db: Session, user_id: int, draw_id: int) -> int:
    return db.query(func.count(models.LotteryTicket.id)).filter(
        models.LotteryTicket.user_id == user_id,
        models.LotteryTicket.draw_id == draw_id,
    ).scalar()


def get_draw_info(db: Session) -> dict:
    draw = ensure_active_draw(db)
    days_left = max(0, (draw.draw_date - datetime.utcnow()).days)
    fill_pct = round((draw.total_tickets / max(draw.max_tickets, 1)) * 100, 1)
    return {
        "id": draw.id,
        "prize_name": draw.prize_name,
        "prize_description": draw.prize_description,
        "prize_value_qar": draw.prize_value_qar,
        "ticket_price_qar": draw.ticket_price_qar,
        "total_tickets_sold": draw.total_tickets,
        "max_tickets": draw.max_tickets,
        "tickets_remaining": draw.max_tickets - draw.total_tickets,
        "fill_percent": fill_pct,
        "draw_date": draw.draw_date.isoformat(),
        "days_until_draw": days_left,
        "status": draw.status,
        "winner_name": draw.winner_name,
        "winner_ticket": draw.winner_ticket,
    }


def run_draw(db: Session, draw_id: int) -> dict:
    """Admin action: pick a random winner."""
    draw = db.query(models.LotteryDraw).filter(models.LotteryDraw.id == draw_id).first()
    if not draw or draw.status != "open":
        return {"error": "Draw not available for selection"}
    if draw.total_tickets == 0:
        return {"error": "No tickets sold yet"}

    winning_ticket = random.randint(1, draw.total_tickets)
    winner_entry = db.query(models.LotteryTicket).filter(
        models.LotteryTicket.draw_id == draw_id,
        models.LotteryTicket.ticket_number == winning_ticket,
    ).first()

    if not winner_entry:
        return {"error": "Could not find winning ticket"}

    winner = db.query(models.User).filter(models.User.id == winner_entry.user_id).first()
    winner_entry.is_winner = True
    draw.status = "drawn"
    draw.winner_id = winner.id
    draw.winner_ticket = winning_ticket
    draw.winner_name = winner.name
    db.commit()

    return {
        "winner_name": winner.name,
        "winner_email": winner.email,
        "winning_ticket": winning_ticket,
        "prize": draw.prize_name,
    }
