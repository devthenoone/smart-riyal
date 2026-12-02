from sqlalchemy import (
    Column, Integer, String, Float, DateTime, ForeignKey, Boolean, Text
)
from sqlalchemy.orm import relationship
from sqlalchemy.sql import func
from database import Base


class User(Base):
    __tablename__ = "users"

    id               = Column(Integer, primary_key=True, index=True)
    name             = Column(String, nullable=False)
    email            = Column(String, unique=True, index=True, nullable=False)
    salary           = Column(Float, nullable=False)
    rent             = Column(Float, default=0.0)
    internet         = Column(Float, default=100.0)
    mobile           = Column(Float, default=50.0)
    lifestyle_type   = Column(String, default="middle")
    goal_savings     = Column(Float, default=0.0)
    currency_display = Column(String, default="QAR")
    notification_email = Column(String, default="")
    email_alerts     = Column(String, default="false")
    created_at       = Column(DateTime(timezone=True), server_default=func.now())

    # Auth (added via migrate_db on startup)
    google_id        = Column(String, unique=True, nullable=True)
    picture          = Column(String, default="")
    auth_provider    = Column(String, default="email")   # "email" | "google"
    password_hash    = Column(String, nullable=True)

    # Phone / SMS auto-tracking
    phone               = Column(String, nullable=True)     # e.g. "+97412345678"
    sms_key             = Column(String, nullable=True)     # unique API key for SMS relay

    # Subscription
    is_subscribed       = Column(Boolean, default=False)
    subscription_expires = Column(DateTime, nullable=True)

    expenses    = relationship("Expense",      back_populates="user", cascade="all, delete-orphan")
    tickets     = relationship("LotteryTicket", back_populates="user")
    payments    = relationship("Payment",       back_populates="user")
    loans       = relationship("Loan",          back_populates="user", cascade="all, delete-orphan")
    projects    = relationship("Project",       back_populates="user", cascade="all, delete-orphan")


class Expense(Base):
    __tablename__ = "expenses"

    id          = Column(Integer, primary_key=True, index=True)
    user_id     = Column(Integer, ForeignKey("users.id"), nullable=False)
    category    = Column(String, nullable=False)
    description = Column(String, default="")
    amount      = Column(Float, nullable=False)
    date        = Column(DateTime(timezone=True), server_default=func.now())
    source      = Column(String, default="manual")   # "manual"|"sms"|"receipt"|"invoice"

    user = relationship("User", back_populates="expenses")


class Payment(Base):
    __tablename__ = "payments"

    id          = Column(Integer, primary_key=True, index=True)
    user_id     = Column(Integer, ForeignKey("users.id"), nullable=False)
    amount_qar  = Column(Float, default=10.0)
    description = Column(String, default="Monthly subscription")
    status      = Column(String, default="pending")   # pending | paid | failed
    method      = Column(String, default="card")      # card | naps | apple_pay
    reference   = Column(String, default="")
    created_at  = Column(DateTime(timezone=True), server_default=func.now())

    user = relationship("User", back_populates="payments")


class Loan(Base):
    __tablename__ = "loans"

    id           = Column(Integer, primary_key=True, index=True)
    user_id      = Column(Integer, ForeignKey("users.id"), nullable=False)
    loan_type    = Column(String, nullable=False)   # "given" | "taken"
    person_name  = Column(String, nullable=False)   # who gave/received the loan
    amount       = Column(Float, nullable=False)    # original amount in QAR
    amount_paid  = Column(Float, default=0.0)       # how much has been paid back
    description  = Column(String, default="")
    due_date     = Column(DateTime, nullable=True)  # optional repayment date
    status       = Column(String, default="pending") # "pending" | "partial" | "paid"
    created_at   = Column(DateTime(timezone=True), server_default=func.now())

    amount_spent = Column(Float, default=0.0)   # how much of the borrowed money was spent (for taken loans)

    user            = relationship("User", back_populates="loans")
    payment_records = relationship("LoanPayment",      back_populates="loan", cascade="all, delete-orphan", order_by="LoanPayment.paid_at")
    spend_records   = relationship("LoanSpendRecord",  back_populates="loan", cascade="all, delete-orphan", order_by="LoanSpendRecord.spent_at")


class LoanPayment(Base):
    __tablename__ = "loan_payments"

    id      = Column(Integer, primary_key=True, index=True)
    loan_id = Column(Integer, ForeignKey("loans.id"), nullable=False)
    amount  = Column(Float, nullable=False)
    note    = Column(String, default="")
    paid_at = Column(DateTime(timezone=True), server_default=func.now())

    loan = relationship("Loan", back_populates="payment_records")


class LoanSpendRecord(Base):
    __tablename__ = "loan_spend_records"

    id      = Column(Integer, primary_key=True, index=True)
    loan_id = Column(Integer, ForeignKey("loans.id"), nullable=False)
    amount  = Column(Float, nullable=False)
    note    = Column(String, default="")
    spent_at = Column(DateTime(timezone=True), server_default=func.now())

    loan = relationship("Loan", back_populates="spend_records")


class Project(Base):
    __tablename__ = "projects"

    id               = Column(Integer, primary_key=True, index=True)
    user_id          = Column(Integer, ForeignKey("users.id"), nullable=False)
    project_name     = Column(String, nullable=False)
    client_name      = Column(String, default="")
    description      = Column(String, default="")
    contract_amount  = Column(Float, default=0.0)   # total agreed / quoted
    amount_received  = Column(Float, default=0.0)   # payments collected so far
    amount_spent     = Column(Float, default=0.0)   # expenses incurred while doing the project
    status           = Column(String, default="active")  # active | completed | cancelled
    start_date       = Column(DateTime, nullable=True)
    deadline         = Column(DateTime, nullable=True)
    created_at       = Column(DateTime(timezone=True), server_default=func.now())

    user             = relationship("User", back_populates="projects")
    payment_records  = relationship("ProjectPaymentRecord", back_populates="project", cascade="all, delete-orphan", order_by="ProjectPaymentRecord.received_at")
    expense_records  = relationship("ProjectExpenseRecord", back_populates="project", cascade="all, delete-orphan", order_by="ProjectExpenseRecord.spent_at")


class ProjectPaymentRecord(Base):
    __tablename__ = "project_payment_records"

    id         = Column(Integer, primary_key=True, index=True)
    project_id = Column(Integer, ForeignKey("projects.id"), nullable=False)
    amount     = Column(Float, nullable=False)
    note       = Column(String, default="")
    received_at = Column(DateTime(timezone=True), server_default=func.now())

    project = relationship("Project", back_populates="payment_records")


class ProjectExpenseRecord(Base):
    __tablename__ = "project_expense_records"

    id         = Column(Integer, primary_key=True, index=True)
    project_id = Column(Integer, ForeignKey("projects.id"), nullable=False)
    amount     = Column(Float, nullable=False)
    note       = Column(String, default="")
    spent_at   = Column(DateTime(timezone=True), server_default=func.now())

    project = relationship("Project", back_populates="expense_records")


class LotteryDraw(Base):
    __tablename__ = "lottery_draws"

    id                 = Column(Integer, primary_key=True, index=True)
    prize_name         = Column(String, nullable=False)
    prize_description  = Column(Text, default="")
    prize_value_qar    = Column(Float, default=0.0)
    ticket_price_qar   = Column(Float, default=1.0)
    max_tickets        = Column(Integer, default=50000)
    total_tickets      = Column(Integer, default=0)
    draw_date          = Column(DateTime, nullable=False)
    status             = Column(String, default="open")  # open | drawn
    winner_id          = Column(Integer, ForeignKey("users.id"), nullable=True)
    winner_ticket      = Column(Integer, nullable=True)
    winner_name        = Column(String, nullable=True)
    created_at         = Column(DateTime(timezone=True), server_default=func.now())

    tickets = relationship("LotteryTicket", back_populates="draw")


class LotteryTicket(Base):
    __tablename__ = "lottery_tickets"

    id            = Column(Integer, primary_key=True, index=True)
    draw_id       = Column(Integer, ForeignKey("lottery_draws.id"), nullable=False)
    user_id       = Column(Integer, ForeignKey("users.id"), nullable=False)
    ticket_number = Column(Integer, nullable=False)
    is_winner     = Column(Boolean, default=False)
    purchased_at  = Column(DateTime(timezone=True), server_default=func.now())

    draw = relationship("LotteryDraw", back_populates="tickets")
    user = relationship("User", back_populates="tickets")


class UsageLog(Base):
    """Daily usage tracking per user (resets each day)."""
    __tablename__ = "usage_logs"

    id            = Column(Integer, primary_key=True, index=True)
    user_id       = Column(Integer, ForeignKey("users.id"), nullable=False)
    date          = Column(String, nullable=False)   # YYYY-MM-DD
    chat_count    = Column(Integer, default=0)
    ai_recs_count = Column(Integer, default=0)


class UsageMonthLog(Base):
    """Monthly usage tracking per user."""
    __tablename__ = "usage_month_logs"

    id                    = Column(Integer, primary_key=True, index=True)
    user_id               = Column(Integer, ForeignKey("users.id"), nullable=False)
    month                 = Column(String, nullable=False)  # YYYY-MM
    expense_analysis_count = Column(Integer, default=0)
