from pydantic import BaseModel, EmailStr
from typing import Optional, List
from datetime import datetime


class UserCreate(BaseModel):
    name: str
    email: str
    salary: float
    rent: float = 0.0
    internet: float = 100.0
    mobile: float = 50.0
    lifestyle_type: str = "middle"
    goal_savings: float = 0.0


class UserUpdate(BaseModel):
    name: Optional[str] = None
    salary: Optional[float] = None
    rent: Optional[float] = None
    internet: Optional[float] = None
    mobile: Optional[float] = None
    lifestyle_type: Optional[str] = None
    goal_savings: Optional[float] = None
    currency_display: Optional[str] = None
    notification_email: Optional[str] = None
    email_alerts: Optional[str] = None
    phone: Optional[str] = None


class UserResponse(BaseModel):
    id: int
    name: str
    email: str
    salary: float
    rent: float
    internet: float
    mobile: float
    lifestyle_type: str
    goal_savings: float
    currency_display: str
    notification_email: str
    email_alerts: str
    phone: Optional[str] = None
    sms_key: Optional[str] = None
    created_at: datetime

    class Config:
        from_attributes = True


class ExpenseCreate(BaseModel):
    category: str
    description: str = ""
    amount: float
    date: Optional[datetime] = None


class ExpenseResponse(BaseModel):
    id: int
    user_id: int
    category: str
    description: str
    amount: float
    date: datetime
    source: Optional[str] = "manual"

    class Config:
        from_attributes = True


class BudgetSummary(BaseModel):
    salary: float
    fixed_expenses: float
    remaining: float
    total_spent: float
    total_savings: float
    savings_rate: float
    by_category: dict
    budget_plan: dict
    warnings: List[str]
    tips: List[str]


class AIReport(BaseModel):
    monthly_summary: dict
    predictions: dict
    recommendations: List[dict]
    score: int
    score_label: str
