from fastapi import FastAPI, Depends, HTTPException, Query, Header, Request
import re
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from fastapi.responses import FileResponse
from sqlalchemy.orm import Session
from sqlalchemy import extract
from typing import List, Optional
from datetime import datetime
import os

# Load .env file for local development
from dotenv import load_dotenv
_ENV_FILE = os.path.join(os.path.abspath(os.path.dirname(__file__)), ".env")
load_dotenv(_ENV_FILE, override=True)

import models
import schemas
import database
from pydantic import BaseModel
import ai_engine
import ai_chat
import receipt_scanner
import invoice_scanner
import currency as currency_module
import notifications
import usage_limits
import sms_parser
from fastapi import UploadFile, File, Form
from qatar_data import EXPENSE_CATEGORIES, GROCERY_STORES, GYMS, TRANSPORT, FOOD_BUDGET_PLAN, SALARY_BRACKETS
import location_deals
import auth as auth_module
import lottery as lottery_module
import migrate_db
from datetime import timedelta
import secrets

# ── In-memory password-reset token store { token: (user_id, expires_at) } ────
import time as _time
_reset_tokens: dict = {}

# ── In-memory OTP store { phone: (otp_code, expires_at) } ────────────────────
_otp_store: dict = {}

models.Base.metadata.create_all(bind=database.engine)
migrate_db.run()  # add new columns to existing tables safely

app = FastAPI(title="Qatar Budget AI", version="1.0.0")


# ── Session guard ─────────────────────────────────────────────────────────────

def verify_session(user_id: int, authorization: Optional[str] = Header(default=None)) -> int:
    """Verify the Bearer token belongs to user_id. Raises 401 on mismatch."""
    if not authorization or not authorization.startswith("Bearer "):
        raise HTTPException(status_code=401, detail="Missing authentication token. Please log in.")
    token = authorization.split(" ", 1)[1]
    token_user_id = auth_module.decode_token(token)
    if token_user_id is None:
        raise HTTPException(status_code=401, detail="Invalid or expired session. Please log in again.")
    if token_user_id != user_id:
        raise HTTPException(status_code=403, detail="Access denied — you can only access your own data.")
    return user_id

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Strip /api prefix so frontend calls /api/users → /users
from starlette.middleware.base import BaseHTTPMiddleware
class StripApiPrefix(BaseHTTPMiddleware):
    async def dispatch(self, request: Request, call_next):
        if request.scope["path"].startswith("/api/"):
            request.scope["path"] = request.scope["path"][4:]
            request.scope["raw_path"] = request.scope["path"].encode()
        elif request.scope["path"] == "/api":
            request.scope["path"] = "/"
            request.scope["raw_path"] = b"/"
        return await call_next(request)

app.add_middleware(StripApiPrefix)

# In production, serve built React dist; in dev, fall back to raw frontend
_BACKEND_DIR  = os.path.dirname(__file__)
_DIST_DIR     = os.path.join(_BACKEND_DIR, "..", "frontend", "dist")
_LEGACY_DIR   = os.path.join(_BACKEND_DIR, "..", "frontend")
FRONTEND_DIR  = _DIST_DIR if os.path.isdir(_DIST_DIR) else _LEGACY_DIR


@app.get("/", response_class=FileResponse, include_in_schema=False)
def serve_index():
    index = os.path.join(FRONTEND_DIR, "index.html")
    return FileResponse(index)


# ── Users ────────────────────────────────────────────────────────────────────

@app.post("/users", response_model=schemas.UserResponse)
def create_user(user: schemas.UserCreate, db: Session = Depends(database.get_db)):
    existing = db.query(models.User).filter(models.User.email == user.email).first()
    if existing:
        raise HTTPException(status_code=400, detail="Email already registered")
    db_user = models.User(**user.model_dump())
    db.add(db_user)
    db.commit()
    db.refresh(db_user)
    return db_user


@app.get("/users/{user_id}", response_model=schemas.UserResponse)
def get_user(user_id: int, db: Session = Depends(database.get_db)):
    user = db.query(models.User).filter(models.User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    return user


@app.put("/users/{user_id}", response_model=schemas.UserResponse)
def update_user(user_id: int, update: schemas.UserUpdate, db: Session = Depends(database.get_db)):
    user = db.query(models.User).filter(models.User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    for field, value in update.model_dump(exclude_none=True).items():
        setattr(user, field, value)
    db.commit()
    db.refresh(user)
    return user


@app.get("/users", response_model=List[schemas.UserResponse])
def list_users(db: Session = Depends(database.get_db)):
    return db.query(models.User).all()


# ── Expenses ─────────────────────────────────────────────────────────────────

@app.post("/users/{user_id}/expenses", response_model=schemas.ExpenseResponse)
def add_expense(user_id: int, expense: schemas.ExpenseCreate, db: Session = Depends(database.get_db)):
    user = db.query(models.User).filter(models.User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    data = expense.model_dump()
    if data.get("date") is None:
        data["date"] = datetime.utcnow()
    db_expense = models.Expense(user_id=user_id, **data)
    db.add(db_expense)
    db.commit()
    db.refresh(db_expense)
    return db_expense


@app.get("/users/{user_id}/expenses", response_model=List[schemas.ExpenseResponse])
def get_expenses(
    user_id: int,
    month: Optional[int] = None,
    year: Optional[int] = None,
    category: Optional[str] = None,
    db: Session = Depends(database.get_db)
):
    query = db.query(models.Expense).filter(models.Expense.user_id == user_id)
    if month:
        query = query.filter(extract("month", models.Expense.date) == month)
    if year:
        query = query.filter(extract("year", models.Expense.date) == year)
    if category:
        query = query.filter(models.Expense.category == category)
    return query.order_by(models.Expense.date.desc()).all()


@app.delete("/expenses/{expense_id}")
def delete_expense(expense_id: int, db: Session = Depends(database.get_db)):
    expense = db.query(models.Expense).filter(models.Expense.id == expense_id).first()
    if not expense:
        raise HTTPException(status_code=404, detail="Expense not found")
    db.delete(expense)
    db.commit()
    return {"message": "Deleted"}


# ── AI Report ─────────────────────────────────────────────────────────────────

@app.get("/users/{user_id}/report")
def get_report(
    user_id: int,
    month: Optional[int] = None,
    year: Optional[int] = None,
    db: Session = Depends(database.get_db),
):
    user = db.query(models.User).filter(models.User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    query = db.query(models.Expense).filter(models.Expense.user_id == user_id)
    if month:
        query = query.filter(extract("month", models.Expense.date) == month)
    if year:
        query = query.filter(extract("year", models.Expense.date) == year)
    expenses = query.all()
    loans    = db.query(models.Loan).filter(models.Loan.user_id == user_id).all()
    projects = db.query(models.Project).filter(models.Project.user_id == user_id).all()

    report = ai_engine.generate_full_report(user, expenses, month=month, year=year)

    # ── Loans summary ─────────────────────────────────────────────
    given_active  = [l for l in loans if l.loan_type == 'given'  and l.status != 'paid']
    taken_active  = [l for l in loans if l.loan_type == 'taken'  and l.status != 'paid']
    report['loans_summary'] = {
        'total_lent':    round(sum((l.amount or 0) - (l.amount_paid or 0) for l in given_active), 2),
        'total_owed':    round(sum((l.amount or 0) - (l.amount_paid or 0) for l in taken_active), 2),
        'active_given':  len(given_active),
        'active_taken':  len(taken_active),
        'overdue_given': sum(1 for l in given_active if l.due_date and l.due_date < datetime.utcnow()),
        'overdue_taken': sum(1 for l in taken_active if l.due_date and l.due_date < datetime.utcnow()),
    }

    # ── Projects summary ──────────────────────────────────────────
    active_proj    = [p for p in projects if p.status == 'active']
    completed_proj = [p for p in projects if p.status == 'completed']
    total_earned   = round(sum(p.amount_received or 0 for p in projects), 2)
    total_pending  = round(sum((p.contract_amount or 0) - (p.amount_received or 0) for p in active_proj), 2)
    report['projects_summary'] = {
        'total_earned':    total_earned,
        'total_pending':   total_pending,
        'active_count':    len(active_proj),
        'completed_count': len(completed_proj),
        'total_contract':  round(sum(p.contract_amount or 0 for p in projects), 2),
    }

    # ── Adjust net position to account for loans & project income ─
    ms = report.get('monthly_summary', {})
    ms['net_loans']          = round(report['loans_summary']['total_lent'] - report['loans_summary']['total_owed'], 2)
    ms['project_income']     = total_earned
    ms['project_pending']    = total_pending

    return report


# ── Reference Data ────────────────────────────────────────────────────────────

@app.get("/categories")
def get_categories():
    return {"categories": EXPENSE_CATEGORIES}


@app.get("/lifestyle-data/{lifestyle_type}")
def get_lifestyle_data(lifestyle_type: str):
    if lifestyle_type not in ["cheap", "middle", "rich"]:
        raise HTTPException(status_code=400, detail="Invalid lifestyle type")
    return {
        "grocery_stores": GROCERY_STORES.get(lifestyle_type, []),
        "gyms": GYMS.get(lifestyle_type, []),
        "transport": TRANSPORT.get(lifestyle_type, []),
        "food_plan": FOOD_BUDGET_PLAN.get(lifestyle_type, {}),
    }


@app.get("/salary-advice/{salary}")
def salary_advice(salary: float):
    for bracket, data in SALARY_BRACKETS.items():
        if data["min"] <= salary <= data["max"]:
            return {
                "bracket": bracket,
                "label": data["label"],
                "recommended_lifestyle": data["lifestyle"],
                "salary": salary,
            }
    return {"bracket": "high", "label": "High Income", "recommended_lifestyle": "rich"}


@app.get("/areas")
def get_areas():
    return {"areas": location_deals.get_all_areas()}

@app.get("/location-deals/area/{area_id}")
def get_location_deals_by_area(area_id: str):
    result = location_deals.get_deals_by_area_id(area_id)
    if not result:
        raise HTTPException(status_code=404, detail="Area not found")
    return result

@app.get("/location-deals")
def get_location_deals(lat: float = Query(...), lng: float = Query(...)):
    if not (-90 <= lat <= 90 and -180 <= lng <= 180):
        raise HTTPException(status_code=400, detail="Invalid coordinates")
    return location_deals.get_deals_near(lat, lng)


@app.get("/health")
def health():
    return {"status": "ok", "app": "Qatar Budget AI"}


@app.get("/users/{user_id}/usage")
def get_usage(user_id: int, db: Session = Depends(database.get_db)):
    """Return today's AI usage stats for the user (for frontend display)."""
    user = db.query(models.User).filter(models.User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    return usage_limits.get_usage_stats(user, db)


# ── Email / Password Auth ─────────────────────────────────────────────────────

class LoginRequest(BaseModel):
    email: str
    password: str


class RegisterRequest(BaseModel):
    name: str
    email: str
    password: str
    salary: float = 0.0
    rent: float = 0.0
    internet: float = 100.0
    mobile: float = 50.0
    lifestyle_type: str = "middle"
    goal_savings: float = 0.0


@app.post("/auth/login")
def login(req: LoginRequest, db: Session = Depends(database.get_db)):
    user = db.query(models.User).filter(models.User.email == req.email).first()
    if not user:
        raise HTTPException(status_code=401, detail="No account found with this email. Please sign up.")
    if not user.password_hash:
        raise HTTPException(status_code=401, detail="This account uses Google Sign-In. Please use 'Continue with Google'.")
    if not auth_module.verify_password(req.password, user.password_hash):
        raise HTTPException(status_code=401, detail="Incorrect password. Please try again.")
    token = auth_module.create_token(user.id)
    return {
        "token":   token,
        "user_id": user.id,
        "user": {
            "id":            user.id,
            "name":          user.name,
            "email":         user.email,
            "picture":       user.picture or "",
            "salary":        user.salary,
            "is_subscribed": user.is_subscribed or False,
        },
    }


@app.post("/auth/register")
def register(req: RegisterRequest, db: Session = Depends(database.get_db)):
    existing = db.query(models.User).filter(models.User.email == req.email).first()
    if existing:
        raise HTTPException(status_code=400, detail="Email already registered. Please sign in instead.")
    user = models.User(
        name          = req.name,
        email         = req.email,
        password_hash = auth_module.hash_password(req.password),
        auth_provider = "email",
        salary        = req.salary,
        rent          = req.rent,
        internet      = req.internet,
        mobile        = req.mobile,
        lifestyle_type = req.lifestyle_type,
        goal_savings  = req.goal_savings,
    )
    db.add(user)
    db.commit()
    db.refresh(user)
    token = auth_module.create_token(user.id)

    # Send welcome email (fire-and-forget — don't block if mail fails)
    try:
        notifications.send_welcome_email(user.email, user.name)
    except Exception:
        pass

    return {
        "token":   token,
        "user_id": user.id,
        "user": {
            "id":            user.id,
            "name":          user.name,
            "email":         user.email,
            "picture":       "",
            "salary":        user.salary,
            "is_subscribed": user.is_subscribed or False,
        },
    }


# ── Forgot Password ───────────────────────────────────────────────────────────

class ForgotPasswordRequest(BaseModel):
    email: str


class ResetPasswordRequest(BaseModel):
    token: str
    new_password: str


@app.post("/auth/forgot-password")
def forgot_password(req: ForgotPasswordRequest, db: Session = Depends(database.get_db)):
    """Send a password-reset email. Always returns 200 so we don't reveal if email exists."""
    user = db.query(models.User).filter(models.User.email == req.email).first()
    if user and user.password_hash:  # only for email/password accounts
        token = secrets.token_urlsafe(32)
        expires = _time.time() + 1800  # 30 minutes
        _reset_tokens[token] = (user.id, expires)
        try:
            notifications.send_password_reset(user.email, user.name, token)
        except Exception:
            pass
    return {"message": "If an account with that email exists, a reset link has been sent."}


@app.post("/auth/reset-password")
def reset_password(req: ResetPasswordRequest, db: Session = Depends(database.get_db)):
    """Validate reset token and update password."""
    entry = _reset_tokens.get(req.token)
    if not entry:
        raise HTTPException(status_code=400, detail="Invalid or expired reset link.")
    user_id, expires = entry
    if _time.time() > expires:
        del _reset_tokens[req.token]
        raise HTTPException(status_code=400, detail="Reset link has expired. Please request a new one.")
    if len(req.new_password) < 6:
        raise HTTPException(status_code=400, detail="Password must be at least 6 characters.")
    user = db.query(models.User).filter(models.User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found.")
    user.password_hash = auth_module.hash_password(req.new_password)
    db.commit()
    del _reset_tokens[req.token]
    return {"message": "Password updated successfully. You can now log in."}


# ── Send Monthly Report Email ─────────────────────────────────────────────────

@app.post("/users/{user_id}/send-report")
def send_report_email(user_id: int, db: Session = Depends(database.get_db), _: int = Depends(verify_session)):
    """Manually trigger a monthly report email for the user."""
    user = db.query(models.User).filter(models.User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    expenses = db.query(models.Expense).filter(models.Expense.user_id == user_id).all()
    report   = ai_engine.generate_full_report(user, expenses)
    to_email = user.notification_email or user.email
    result   = notifications.send_monthly_report(to_email, user.name, report)
    if not result.get("success"):
        raise HTTPException(status_code=500, detail=result.get("error", "Failed to send email."))
    return {"message": f"Monthly report sent to {to_email}"}


@app.get("/config")
def get_config():
    """Return public frontend configuration (Google Client ID etc.)."""
    return {
        "google_client_id": os.environ.get("GOOGLE_CLIENT_ID", ""),
    }


# ── AI Chat ───────────────────────────────────────────────────────────────────

class ChatRequest(BaseModel):
    messages: list  # [{"role": "user"|"assistant", "content": "..."}]


@app.post("/users/{user_id}/chat")
def chat(
    user_id: int,
    req: ChatRequest,
    db: Session = Depends(database.get_db),
    _: int = Depends(verify_session),
):
    user = db.query(models.User).filter(models.User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")

    # Check daily chat limit
    allowed, msg = usage_limits.check_chat_allowed(user, db)
    if not allowed:
        raise HTTPException(status_code=429, detail=msg)

    # Load ALL user data for full AI context
    expenses = db.query(models.Expense).filter(models.Expense.user_id == user_id).all()
    loans    = db.query(models.Loan).filter(models.Loan.user_id == user_id).all()
    projects = db.query(models.Project).filter(models.Project.user_id == user_id).all()

    report = ai_engine.generate_full_report(user, expenses)
    reply  = ai_chat.chat(user, report, req.messages, loans=loans, projects=projects, expenses=expenses)

    # Increment usage counter
    usage_limits.increment_chat(user_id, db)

    return {"reply": reply}


# ── Receipt Scanner ───────────────────────────────────────────────────────────

@app.post("/users/{user_id}/scan-receipt")
async def scan_receipt(user_id: int, file: UploadFile = File(...), db: Session = Depends(database.get_db)):
    user = db.query(models.User).filter(models.User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    # Pro-only feature
    allowed, msg = usage_limits.check_scanner_allowed(user)
    if not allowed:
        raise HTTPException(status_code=402, detail=msg)
    image_bytes = await file.read()
    media_type = file.content_type or "image/jpeg"
    result = receipt_scanner.scan(image_bytes, media_type)
    return result


@app.post("/users/{user_id}/scan-invoice")
async def scan_invoice(user_id: int, file: UploadFile = File(...), db: Session = Depends(database.get_db)):
    """Parse a PDF invoice and return structured expense data."""
    user = db.query(models.User).filter(models.User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    # Pro-only feature
    allowed, msg = usage_limits.check_scanner_allowed(user)
    if not allowed:
        raise HTTPException(status_code=402, detail=msg)
    if not file.filename or not file.filename.lower().endswith(".pdf"):
        raise HTTPException(status_code=400, detail="Please upload a PDF file.")
    pdf_bytes = await file.read()
    result = invoice_scanner.parse(pdf_bytes)
    return result


# ── Loans ─────────────────────────────────────────────────────────────────────

class LoanCreate(BaseModel):
    loan_type:   str            # "given" | "taken"
    person_name: str
    amount:      float
    description: str  = ""
    due_date:    Optional[str] = None   # ISO date string or null

class LoanUpdate(BaseModel):
    amount_paid: float = 0.0
    status:      str   = "pending"   # "pending" | "partial" | "paid"
    description: str   = ""
    due_date:    Optional[str] = None
    note:        str   = ""          # note for this payment record

class LoanEdit(BaseModel):
    loan_type:   str
    person_name: str
    amount:      float
    description: str           = ""
    due_date:    Optional[str] = None
    amount_paid: float         = 0.0
    status:      str           = "pending"

@app.get("/users/{user_id}/loans")
def get_loans(user_id: int, db: Session = Depends(database.get_db)):
    user = db.query(models.User).filter(models.User.id == user_id).first()
    if not user: raise HTTPException(status_code=404, detail="User not found")
    loans = db.query(models.Loan).filter(models.Loan.user_id == user_id)\
              .order_by(models.Loan.created_at.desc()).all()
    return [_loan_dict(l) for l in loans]

@app.post("/users/{user_id}/loans")
def create_loan(user_id: int, req: LoanCreate, db: Session = Depends(database.get_db)):
    user = db.query(models.User).filter(models.User.id == user_id).first()
    if not user: raise HTTPException(status_code=404, detail="User not found")
    due = None
    if req.due_date:
        try: due = datetime.fromisoformat(req.due_date)
        except: pass
    loan = models.Loan(
        user_id=user_id, loan_type=req.loan_type, person_name=req.person_name,
        amount=req.amount, description=req.description, due_date=due, status="pending"
    )
    db.add(loan); db.commit(); db.refresh(loan)
    return _loan_dict(loan)

@app.patch("/users/{user_id}/loans/{loan_id}")
def update_loan(user_id: int, loan_id: int, req: LoanUpdate, db: Session = Depends(database.get_db)):
    loan = db.query(models.Loan).filter(models.Loan.id == loan_id, models.Loan.user_id == user_id).first()
    if not loan: raise HTTPException(status_code=404, detail="Loan not found")
    # Record the delta as a payment entry
    delta = round(req.amount_paid - (loan.amount_paid or 0), 2)
    if delta > 0:
        rec = models.LoanPayment(loan_id=loan.id, amount=delta, note=req.note or "")
        db.add(rec)
    loan.amount_paid = req.amount_paid
    loan.status      = req.status
    if req.description: loan.description = req.description
    if req.due_date:
        try: loan.due_date = datetime.fromisoformat(req.due_date)
        except: pass
    db.commit(); db.refresh(loan)
    return _loan_dict(loan)

@app.put("/users/{user_id}/loans/{loan_id}")
def edit_loan(user_id: int, loan_id: int, req: LoanEdit, db: Session = Depends(database.get_db)):
    loan = db.query(models.Loan).filter(models.Loan.id == loan_id, models.Loan.user_id == user_id).first()
    if not loan: raise HTTPException(status_code=404, detail="Loan not found")
    loan.loan_type   = req.loan_type
    loan.person_name = req.person_name
    loan.amount      = req.amount
    loan.amount_paid = req.amount_paid
    loan.description = req.description
    loan.status      = req.status
    loan.due_date    = None
    if req.due_date:
        try: loan.due_date = datetime.fromisoformat(req.due_date)
        except: pass
    db.commit(); db.refresh(loan)
    return _loan_dict(loan)

@app.delete("/users/{user_id}/loans/{loan_id}")
def delete_loan(user_id: int, loan_id: int, db: Session = Depends(database.get_db)):
    loan = db.query(models.Loan).filter(models.Loan.id == loan_id, models.Loan.user_id == user_id).first()
    if not loan: raise HTTPException(status_code=404, detail="Loan not found")
    db.delete(loan); db.commit()
    return {"ok": True}


class LoanSpend(BaseModel):
    amount: float
    note:   str = ""

@app.post("/users/{user_id}/loans/{loan_id}/spend")
def add_loan_spend(user_id: int, loan_id: int, req: LoanSpend, db: Session = Depends(database.get_db)):
    loan = db.query(models.Loan).filter(models.Loan.id == loan_id, models.Loan.user_id == user_id).first()
    if not loan: raise HTTPException(status_code=404, detail="Loan not found")
    loan.amount_spent = round((loan.amount_spent or 0) + req.amount, 2)
    rec = models.LoanSpendRecord(loan_id=loan.id, amount=req.amount, note=req.note or "")
    db.add(rec)
    db.commit(); db.refresh(loan)
    return _loan_dict(loan)


def _loan_dict(l):
    return {
        "id": l.id, "loan_type": l.loan_type, "person_name": l.person_name,
        "amount": l.amount, "amount_paid": l.amount_paid or 0,
        "amount_spent": l.amount_spent or 0,
        "remaining": round(l.amount - (l.amount_paid or 0), 2),
        "description": l.description or "",
        "due_date": l.due_date.isoformat() if l.due_date else None,
        "status": l.status, "created_at": l.created_at.isoformat(),
        "payments": [
            {"id": p.id, "amount": p.amount, "note": p.note or "", "paid_at": p.paid_at.isoformat()}
            for p in (l.payment_records or [])
        ],
        "spends": [
            {"id": s.id, "amount": s.amount, "note": s.note or "", "spent_at": s.spent_at.isoformat()}
            for s in (l.spend_records or [])
        ],
    }


# ── Projects ───────────────────────────────────────────────────────────────────

class ProjectCreate(BaseModel):
    project_name:    str
    client_name:     str           = ""
    description:     str           = ""
    contract_amount: float         = 0.0
    start_date:      Optional[str] = None
    deadline:        Optional[str] = None

class ProjectEdit(BaseModel):
    project_name:    str
    client_name:     str           = ""
    description:     str           = ""
    contract_amount: float         = 0.0
    amount_received: float         = 0.0
    status:          str           = "active"
    start_date:      Optional[str] = None
    deadline:        Optional[str] = None

class ProjectPayment(BaseModel):
    amount: float
    note:   str = ""

def _parse_date(s: Optional[str]):
    if not s: return None
    try: return datetime.fromisoformat(s)
    except: return None

def _proj_dict(p):
    return {
        "id": p.id,
        "project_name":    p.project_name,
        "client_name":     p.client_name or "",
        "description":     p.description or "",
        "contract_amount": p.contract_amount or 0,
        "amount_received": p.amount_received or 0,
        "amount_spent":    p.amount_spent or 0,
        "profit":          round((p.amount_received or 0) - (p.amount_spent or 0), 2),
        "pending":         round((p.contract_amount or 0) - (p.amount_received or 0), 2),
        "status":          p.status,
        "start_date":      p.start_date.isoformat() if p.start_date else None,
        "deadline":        p.deadline.isoformat() if p.deadline else None,
        "created_at":      p.created_at.isoformat(),
        "payments": [
            {"id": r.id, "amount": r.amount, "note": r.note or "", "received_at": r.received_at.isoformat()}
            for r in (p.payment_records or [])
        ],
        "expenses": [
            {"id": r.id, "amount": r.amount, "note": r.note or "", "spent_at": r.spent_at.isoformat()}
            for r in (p.expense_records or [])
        ],
    }

@app.get("/users/{user_id}/projects")
def get_projects(user_id: int, db: Session = Depends(database.get_db)):
    user = db.query(models.User).filter(models.User.id == user_id).first()
    if not user: raise HTTPException(status_code=404, detail="User not found")
    projects = db.query(models.Project).filter(models.Project.user_id == user_id)\
                 .order_by(models.Project.created_at.desc()).all()
    return [_proj_dict(p) for p in projects]

@app.post("/users/{user_id}/projects")
def create_project(user_id: int, req: ProjectCreate, db: Session = Depends(database.get_db)):
    user = db.query(models.User).filter(models.User.id == user_id).first()
    if not user: raise HTTPException(status_code=404, detail="User not found")
    proj = models.Project(
        user_id=user_id, project_name=req.project_name, client_name=req.client_name,
        description=req.description, contract_amount=req.contract_amount,
        start_date=_parse_date(req.start_date), deadline=_parse_date(req.deadline),
    )
    db.add(proj); db.commit(); db.refresh(proj)
    return _proj_dict(proj)

@app.put("/users/{user_id}/projects/{project_id}")
def edit_project(user_id: int, project_id: int, req: ProjectEdit, db: Session = Depends(database.get_db)):
    proj = db.query(models.Project).filter(models.Project.id == project_id, models.Project.user_id == user_id).first()
    if not proj: raise HTTPException(status_code=404, detail="Project not found")
    proj.project_name   = req.project_name
    proj.client_name    = req.client_name
    proj.description    = req.description
    proj.contract_amount= req.contract_amount
    proj.amount_received= req.amount_received
    proj.status         = req.status
    proj.start_date     = _parse_date(req.start_date)
    proj.deadline       = _parse_date(req.deadline)
    db.commit(); db.refresh(proj)
    return _proj_dict(proj)

@app.patch("/users/{user_id}/projects/{project_id}/payment")
def add_project_payment(user_id: int, project_id: int, req: ProjectPayment, db: Session = Depends(database.get_db)):
    proj = db.query(models.Project).filter(models.Project.id == project_id, models.Project.user_id == user_id).first()
    if not proj: raise HTTPException(status_code=404, detail="Project not found")
    proj.amount_received = (proj.amount_received or 0) + req.amount
    if proj.contract_amount > 0 and proj.amount_received >= proj.contract_amount:
        proj.status = "completed"
    rec = models.ProjectPaymentRecord(project_id=proj.id, amount=req.amount, note=req.note or "")
    db.add(rec)
    db.commit(); db.refresh(proj)
    return _proj_dict(proj)

@app.delete("/users/{user_id}/projects/{project_id}")
def delete_project(user_id: int, project_id: int, db: Session = Depends(database.get_db)):
    proj = db.query(models.Project).filter(models.Project.id == project_id, models.Project.user_id == user_id).first()
    if not proj: raise HTTPException(status_code=404, detail="Project not found")
    db.delete(proj); db.commit()
    return {"ok": True}


class ProjectExpense(BaseModel):
    amount: float
    note:   str = ""

@app.post("/users/{user_id}/projects/{project_id}/expense")
def add_project_expense(user_id: int, project_id: int, req: ProjectExpense, db: Session = Depends(database.get_db)):
    proj = db.query(models.Project).filter(models.Project.id == project_id, models.Project.user_id == user_id).first()
    if not proj: raise HTTPException(status_code=404, detail="Project not found")
    proj.amount_spent = round((proj.amount_spent or 0) + req.amount, 2)
    rec = models.ProjectExpenseRecord(project_id=proj.id, amount=req.amount, note=req.note or "")
    db.add(rec)
    db.commit(); db.refresh(proj)
    return _proj_dict(proj)


# ── Currency ──────────────────────────────────────────────────────────────────

@app.get("/currencies")
def get_currencies():
    return {"currencies": currency_module.get_all_currencies()}

@app.get("/convert")
def convert_currency(amount: float, to: str = "USD"):
    return currency_module.convert(amount, to)


# ── Notifications ─────────────────────────────────────────────────────────────

class NotifyRequest(BaseModel):
    type: str = "report"  # "report" | "alert"
    message: str = ""

@app.post("/users/{user_id}/notify")
def send_notification(user_id: int, req: NotifyRequest, db: Session = Depends(database.get_db)):
    user = db.query(models.User).filter(models.User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    if not user.notification_email:
        raise HTTPException(status_code=400, detail="No notification email set. Update your settings first.")
    expenses = db.query(models.Expense).filter(models.Expense.user_id == user_id).all()
    report = ai_engine.generate_full_report(user, expenses)
    if req.type == "alert":
        result = notifications.send_budget_alert(
            user.notification_email, user.name, req.message,
            report["monthly_summary"]["total_savings"]
        )
    else:
        result = notifications.send_monthly_report(user.notification_email, user.name, report)
    return result

@app.get("/notifications/status")
def notification_status():
    return {"configured": notifications.is_configured()}


# ── Auth — Google OAuth ───────────────────────────────────────────────────────

class GoogleAuthRequest(BaseModel):
    id_token: str
    # Financial setup (only needed for first-time signup)
    salary:         Optional[float] = None
    rent:           Optional[float] = None
    internet:       Optional[float] = None
    mobile:         Optional[float] = None
    lifestyle_type: Optional[str]   = None
    goal_savings:   Optional[float] = None


@app.post("/auth/google")
async def google_auth(req: GoogleAuthRequest, db: Session = Depends(database.get_db)):
    """Verify Google ID token → create or return existing user + session JWT."""
    try:
        ginfo = await auth_module.verify_google_token(req.id_token)
    except ValueError as e:
        raise HTTPException(status_code=401, detail=str(e))

    user = db.query(models.User).filter(
        models.User.google_id == ginfo["google_id"]
    ).first()

    is_new = user is None

    if is_new:
        # Check if email already exists (merged account)
        user = db.query(models.User).filter(
            models.User.email == ginfo["email"]
        ).first()
        if user:
            # Link Google ID to existing account
            user.google_id   = ginfo["google_id"]
            user.picture     = ginfo.get("picture", "")
            user.auth_provider = "google"
        else:
            # Brand new user — needs financial setup
            user = models.User(
                name          = ginfo["name"],
                email         = ginfo["email"],
                google_id     = ginfo["google_id"],
                picture       = ginfo.get("picture", ""),
                auth_provider = "google",
                salary        = req.salary or 0,
                rent          = req.rent or 0,
                internet      = req.internet or 100,
                mobile        = req.mobile or 50,
                lifestyle_type = req.lifestyle_type or "middle",
                goal_savings  = req.goal_savings or 0,
            )
            db.add(user)
        db.commit()
        db.refresh(user)

    token = auth_module.create_token(user.id)
    return {
        "token":    token,
        "user_id":  user.id,
        "is_new":   is_new and (user.salary == 0),
        "user":     {
            "id":      user.id,
            "name":    user.name,
            "email":   user.email,
            "picture": user.picture or "",
            "salary":  user.salary,
            "is_subscribed": user.is_subscribed or False,
        },
    }


# ── Phone OTP ─────────────────────────────────────────────────────────────────

class OtpSendRequest(BaseModel):
    phone: str  # e.g. "+97412345678"

class OtpVerifyRequest(BaseModel):
    phone: str
    otp:   str

@app.post("/auth/send-otp")
def send_otp(req: OtpSendRequest):
    """Generate and send a 6-digit OTP to the given phone number.
    In production: integrate Twilio / Unifonic / SMSC here.
    For now: generates OTP and returns it in response (dev mode).
    """
    import random
    phone = req.phone.strip()
    otp   = f"{random.randint(100000, 999999)}"
    _otp_store[phone] = (otp, _time.time() + 300)   # 5-minute expiry

    # TODO: Send via SMS gateway (Twilio example):
    # from twilio.rest import Client
    # client = Client(os.environ["TWILIO_SID"], os.environ["TWILIO_TOKEN"])
    # client.messages.create(to=phone, from_="+1...", body=f"Your Smart Riyal code: {otp}")

    env = os.environ.get("ENVIRONMENT", "development")
    if env == "production":
        # In production, don't return OTP in response
        return {"message": "OTP sent", "phone": phone}
    else:
        # Dev mode: return OTP so you can test without SMS gateway
        return {"message": "OTP sent (dev mode)", "phone": phone, "otp": otp}


@app.post("/auth/verify-otp")
def verify_otp(req: OtpVerifyRequest):
    """Verify OTP for phone number. Returns success/failure."""
    phone = req.phone.strip()
    entry = _otp_store.get(phone)
    if not entry:
        raise HTTPException(status_code=400, detail="No OTP sent to this number. Request a new code.")
    otp_code, expires_at = entry
    if _time.time() > expires_at:
        del _otp_store[phone]
        raise HTTPException(status_code=400, detail="OTP expired. Request a new code.")
    if req.otp.strip() != otp_code:
        raise HTTPException(status_code=400, detail="Incorrect OTP. Please try again.")
    del _otp_store[phone]
    return {"verified": True, "phone": phone}


# ── Apple Sign In ─────────────────────────────────────────────────────────────

class AppleAuthRequest(BaseModel):
    identity_token: str   # JWT from Apple
    user_id:        str   # Apple's opaque user ID (stable per user per app)
    email:          Optional[str] = None   # only on first sign-in
    full_name:      Optional[str] = None   # only on first sign-in
    # Optional financial setup (for new users)
    salary:         Optional[float] = None
    rent:           Optional[float] = None
    internet:       Optional[float] = None
    mobile:         Optional[float] = None
    lifestyle_type: Optional[str]  = None
    goal_savings:   Optional[float] = None

@app.post("/auth/apple")
async def apple_auth(req: AppleAuthRequest, db: Session = Depends(database.get_db)):
    """Sign in with Apple — verify identity token and create/return user."""
    # Verify Apple identity token
    try:
        apple_info = await auth_module.verify_apple_token(req.identity_token)
    except Exception as e:
        raise HTTPException(status_code=401, detail=f"Apple token invalid: {e}")

    apple_id = req.user_id or apple_info.get("sub", "")
    if not apple_id:
        raise HTTPException(status_code=400, detail="Missing Apple user ID.")

    # Look up by Apple ID first
    user = db.query(models.User).filter(models.User.apple_id == apple_id).first()
    is_new = user is None

    if is_new and req.email:
        # Check existing email account
        user = db.query(models.User).filter(models.User.email == req.email).first()
        if user:
            user.apple_id = apple_id
            user.auth_provider = "apple"

    if not user:
        email = req.email or apple_info.get("email") or f"{apple_id}@privaterelay.appleid.com"
        name  = req.full_name or "Smart Riyal User"
        user  = models.User(
            name           = name,
            email          = email,
            apple_id       = apple_id,
            auth_provider  = "apple",
            salary         = req.salary or 0,
            rent           = req.rent or 0,
            internet       = req.internet or 100,
            mobile         = req.mobile or 50,
            lifestyle_type = req.lifestyle_type or "middle",
            goal_savings   = req.goal_savings or 0,
        )
        db.add(user)

    db.commit()
    db.refresh(user)
    token = auth_module.create_token(user.id)
    return {
        "token":   token,
        "user_id": user.id,
        "is_new":  is_new and (user.salary == 0),
        "user": {
            "id":      user.id,
            "name":    user.name,
            "email":   user.email,
            "salary":  user.salary,
            "is_subscribed": user.is_subscribed or False,
        },
    }


# ── Subscription ──────────────────────────────────────────────────────────────

class PaymentRequest(BaseModel):
    method:    str = "card"   # card | naps | apple_pay
    months:    int = 1


@app.post("/users/{user_id}/subscribe")
def subscribe(user_id: int, req: PaymentRequest, db: Session = Depends(database.get_db)):
    """Record a subscription payment and activate the user's subscription.

    In production: integrate Tap Payments or Stripe here before marking paid.
    """
    user = db.query(models.User).filter(models.User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")

    amount = 10.0 * req.months
    import secrets
    ref = "SR-" + secrets.token_hex(6).upper()

    payment = models.Payment(
        user_id     = user_id,
        amount_qar  = amount,
        description = f"{req.months}-month subscription",
        status      = "paid",   # ← replace with gateway confirmation in production
        method      = req.method,
        reference   = ref,
    )
    db.add(payment)

    # Activate subscription
    from datetime import datetime
    now = datetime.utcnow()
    current_expiry = user.subscription_expires
    start = current_expiry if (current_expiry and current_expiry > now) else now
    user.is_subscribed       = True
    user.subscription_expires = start + timedelta(days=30 * req.months)
    db.commit()

    return {
        "success":   True,
        "reference": ref,
        "amount_qar": amount,
        "expires":   user.subscription_expires.isoformat(),
        "message":   f"Subscription active for {req.months} month(s). Thank you!",
    }


@app.get("/users/{user_id}/subscription")
def get_subscription(user_id: int, db: Session = Depends(database.get_db)):
    user = db.query(models.User).filter(models.User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    from datetime import datetime
    now = datetime.utcnow()
    active = bool(user.is_subscribed and user.subscription_expires and user.subscription_expires > now)
    days_left = max(0, (user.subscription_expires - now).days) if user.subscription_expires else 0
    return {
        "is_subscribed": active,
        "expires":       user.subscription_expires.isoformat() if user.subscription_expires else None,
        "days_left":     days_left,
    }


# ── Lottery / Prize Draw ──────────────────────────────────────────────────────

class BuyTicketsRequest(BaseModel):
    draw_id:  int
    quantity: int = 1


@app.get("/lottery")
def get_lottery(db: Session = Depends(database.get_db)):
    return lottery_module.get_draw_info(db)


@app.post("/users/{user_id}/lottery/buy")
def buy_lottery_tickets(user_id: int, req: BuyTicketsRequest, db: Session = Depends(database.get_db)):
    user = db.query(models.User).filter(models.User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    # Lottery is Pro-only
    allowed, msg = usage_limits.check_lottery_allowed(user)
    if not allowed:
        raise HTTPException(status_code=402, detail=msg)
    if req.quantity < 1 or req.quantity > 100:
        raise HTTPException(status_code=400, detail="Quantity must be 1–100")
    result = lottery_module.buy_tickets(db, user_id, req.draw_id, req.quantity)
    if "error" in result:
        raise HTTPException(status_code=400, detail=result["error"])
    return result


@app.get("/users/{user_id}/lottery/tickets")
def get_my_tickets(user_id: int, db: Session = Depends(database.get_db)):
    draw = lottery_module.ensure_active_draw(db)
    count = lottery_module.get_user_tickets_count(db, user_id, draw.id)
    tickets = db.query(models.LotteryTicket).filter(
        models.LotteryTicket.user_id == user_id,
        models.LotteryTicket.draw_id == draw.id,
    ).all()
    return {
        "draw_id":      draw.id,
        "ticket_count": count,
        "tickets":      [{"number": t.ticket_number, "is_winner": t.is_winner} for t in tickets],
    }


# ── SMS Auto-Tracking ────────────────────────────────────────────────────────

class SmsParseRequest(BaseModel):
    sms_text: str


def _get_or_create_sms_key(user: models.User, db: Session) -> str:
    """Generate a unique SMS API key for this user if they don't have one."""
    if not user.sms_key:
        user.sms_key = secrets.token_urlsafe(24)
        db.commit()
        db.refresh(user)
    return user.sms_key


@app.get("/users/{user_id}/sms-key")
def get_sms_key(user_id: int, db: Session = Depends(database.get_db), _: int = Depends(verify_session)):
    """Return (or generate) the user's unique SMS API key."""
    user = db.query(models.User).filter(models.User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    key = _get_or_create_sms_key(user, db)
    return {
        "sms_key": key,
        "webhook_url": f"{os.environ.get('APP_URL', 'http://localhost:8000')}/sms/inbound",
        "instructions": {
            "android": "Install 'SMS Forwarder' from Play Store → set Webhook URL above → Header: X-SMS-Key = your_key",
            "manual":  f"POST /users/{user_id}/sms/parse with Authorization header to test manually",
        },
    }


@app.post("/users/{user_id}/sms/parse")
def parse_sms_manual(
    user_id: int,
    req: SmsParseRequest,
    db: Session = Depends(database.get_db),
    _: int = Depends(verify_session),
):
    """
    Manually submit an SMS text to be parsed and auto-created as an expense.
    Used for testing and for manual SMS copy-paste.
    """
    user = db.query(models.User).filter(models.User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")

    parsed = sms_parser.parse_sms(req.sms_text)
    if not parsed:
        raise HTTPException(
            status_code=422,
            detail="Could not parse a debit transaction from this SMS. Make sure it's a spending notification from your bank."
        )

    expense = models.Expense(
        user_id     = user_id,
        category    = parsed["category"],
        description = f"📱 {parsed['merchant']} ({parsed['bank']})",
        amount      = parsed["amount"],
        date        = datetime.utcnow(),
        source      = "sms",
    )
    db.add(expense)
    db.commit()
    db.refresh(expense)

    return {
        "success":   True,
        "message":   f"Expense of {parsed['amount']} QAR created automatically.",
        "parsed":    parsed,
        "expense_id": expense.id,
    }


@app.post("/sms/inbound")
async def sms_inbound(
    request: Request,
    Body: str = Form(default=""),
    From: str = Form(default=""),
    db: Session = Depends(database.get_db),
):
    """
    Twilio / SMS Forwarder webhook.
    Receives forwarded bank SMS from the user's phone, finds the account by
    phone number or X-SMS-Key header, parses the SMS, and auto-creates expense.
    """
    # Try to identify the user via X-SMS-Key header first
    headers = request.headers
    sms_key = headers.get("X-SMS-Key") or headers.get("x-sms-key")
    sms_text = Body.strip()

    if not sms_text:
        # Try JSON body
        try:
            body_json = await request.json()
            sms_text = body_json.get("Body") or body_json.get("sms") or body_json.get("text", "")
            From = body_json.get("From") or body_json.get("from") or From
            sms_key = sms_key or body_json.get("sms_key") or body_json.get("key")
        except Exception:
            pass

    if not sms_text:
        return {"status": "ignored", "reason": "Empty SMS body"}

    # Find the user
    user = None
    if sms_key:
        user = db.query(models.User).filter(models.User.sms_key == sms_key).first()
    if not user and From:
        # Normalise phone: strip spaces and ensure + prefix
        phone = re.sub(r"[\s\-()]", "", From)
        if not phone.startswith("+"):
            phone = "+" + phone
        user = db.query(models.User).filter(models.User.phone == phone).first()

    if not user:
        return {"status": "ignored", "reason": "No matching account found for this phone/key"}

    parsed = sms_parser.parse_sms(sms_text)
    if not parsed:
        return {"status": "ignored", "reason": "SMS does not look like a bank debit transaction"}

    expense = models.Expense(
        user_id     = user.id,
        category    = parsed["category"],
        description = f"📱 {parsed['merchant']} ({parsed['bank']})",
        amount      = parsed["amount"],
        date        = datetime.utcnow(),
        source      = "sms",
    )
    db.add(expense)
    db.commit()

    return {
        "status":   "created",
        "user":     user.name,
        "amount":   parsed["amount"],
        "merchant": parsed["merchant"],
        "category": parsed["category"],
        "bank":     parsed["bank"],
    }


# Serve static assets — must come after all API routes
_assets_dir = os.path.join(FRONTEND_DIR, "assets")
if os.path.isdir(_assets_dir):
    # Production: Vite build output has an /assets folder
    app.mount("/assets", StaticFiles(directory=_assets_dir), name="vite-assets")
else:
    # Development: legacy Alpine.js frontend
    _css = os.path.join(FRONTEND_DIR, "css")
    _js  = os.path.join(FRONTEND_DIR, "js")
    if os.path.isdir(_css):
        app.mount("/css", StaticFiles(directory=_css), name="css-static")
    if os.path.isdir(_js):
        app.mount("/js",  StaticFiles(directory=_js),  name="js-static")
    app.mount("/static", StaticFiles(directory=FRONTEND_DIR), name="static")

# SPA catch-all — return index.html for any unmatched path
from fastapi.responses import HTMLResponse
@app.get("/{full_path:path}", response_class=FileResponse, include_in_schema=False)
def spa_fallback(full_path: str):
    index = os.path.join(FRONTEND_DIR, "index.html")
    return FileResponse(index)
