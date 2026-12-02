"""Email notifications — welcome, budget alerts, monthly reports, password reset."""
from __future__ import annotations

import smtplib
import ssl
import os
from email.mime.text import MIMEText
from email.mime.multipart import MIMEMultipart
from datetime import datetime

# ── Config (loaded from .env via main.py's load_dotenv) ──────────────────────
SMTP_HOST = os.environ.get("SMTP_HOST", "aizensol.com")
SMTP_PORT = int(os.environ.get("SMTP_PORT", "465"))
SMTP_USER = os.environ.get("SMTP_USER", "smartriyal@aizensol.com")
SMTP_PASS = os.environ.get("SMTP_PASS", "")
APP_URL   = os.environ.get("APP_URL", "http://localhost:8000")

FROM_NAME = "Smart Riyal"
FROM_ADDR = SMTP_USER


def _is_configured() -> bool:
    return bool(SMTP_USER and SMTP_PASS)


def _send(to: str, subject: str, html: str) -> dict:
    """Send an HTML email using SMTP SSL (port 465)."""
    if not _is_configured():
        return {
            "success": False,
            "error": "Email not configured. Set SMTP_USER and SMTP_PASS in .env",
        }
    try:
        msg = MIMEMultipart("alternative")
        msg["Subject"] = subject
        msg["From"]    = f"{FROM_NAME} <{FROM_ADDR}>"
        msg["To"]      = to
        msg.attach(MIMEText(html, "html"))

        ctx = ssl.create_default_context()
        with smtplib.SMTP_SSL(SMTP_HOST, SMTP_PORT, context=ctx, timeout=15) as server:
            server.login(SMTP_USER, SMTP_PASS)
            server.send_message(msg)

        return {"success": True, "message": f"Sent to {to}"}
    except Exception as e:
        return {"success": False, "error": str(e)}


# ── Shared HTML helpers ───────────────────────────────────────────────────────

def _header(title: str = "Smart Riyal", subtitle: str = "") -> str:
    return f"""
    <div style="background:linear-gradient(135deg,#8D1B3D,#5C0F27);color:white;
                padding:28px 24px;text-align:center;">
      <div style="font-size:32px;margin-bottom:6px;">🇶🇦</div>
      <h1 style="margin:0;font-size:22px;font-weight:800;">{title}</h1>
      {"" if not subtitle else f'<p style="margin:6px 0 0;opacity:0.75;font-size:13px;">{subtitle}</p>'}
    </div>"""


def _footer() -> str:
    return f"""
    <div style="background:#f3f4f6;padding:16px 24px;text-align:center;
                font-size:12px;color:#9ca3af;">
      Smart Riyal &nbsp;|&nbsp; Qatar Budget AI &nbsp;|&nbsp;
      <a href="{APP_URL}" style="color:#8D1B3D;text-decoration:none;">Open App</a>
    </div>"""


def _card(label: str, value: str, color: str = "#8D1B3D") -> str:
    return f"""
    <div style="background:white;padding:16px;border-radius:10px;text-align:center;
                border:1px solid #eee;flex:1;min-width:120px;">
      <div style="font-size:22px;font-weight:800;color:{color};">{value}</div>
      <div style="color:#777;font-size:12px;margin-top:4px;">{label}</div>
    </div>"""


def _wrap(body: str) -> str:
    return f"""<!DOCTYPE html><html><body style="margin:0;padding:0;background:#f4f4f4;
font-family:Arial,sans-serif;">
<div style="max-width:600px;margin:24px auto;background:white;border-radius:16px;
            overflow:hidden;box-shadow:0 2px 12px rgba(0,0,0,0.08);">
  {body}
</div></body></html>"""


# ── Welcome Email ─────────────────────────────────────────────────────────────

def send_welcome_email(to_email: str, user_name: str) -> dict:
    """Sent immediately after a new user registers."""
    body = f"""
    {_header("Welcome to Smart Riyal! 🎉", "Your AI-powered budget assistant for Qatar")}
    <div style="padding:28px 24px;">
      <p style="font-size:16px;color:#374151;">Hi <strong>{user_name}</strong> 👋</p>
      <p style="font-size:14px;color:#6b7280;line-height:1.7;">
        Welcome to <strong>Smart Riyal</strong> — your personal AI budget manager
        built specifically for life in Qatar. Here's what you can do:
      </p>
      <div style="margin:20px 0;">
        {"".join(f'''
        <div style="display:flex;align-items:flex-start;gap:12px;margin:12px 0;">
          <div style="font-size:22px;">{icon}</div>
          <div>
            <div style="font-weight:700;color:#374151;font-size:14px;">{title}</div>
            <div style="color:#6b7280;font-size:13px;">{desc}</div>
          </div>
        </div>''' for icon, title, desc in [
          ("📊", "Track Spending", "Log expenses by category and see exactly where your money goes."),
          ("🤖", "AI Advisor", "Ask Smart Riyal anything about your budget — it knows your full financial picture."),
          ("🏦", "Loan Tracker", "Track who owes you money and what you owe others."),
          ("💼", "Project Income", "Manage freelance/project payments and track pending earnings."),
          ("📧", "Monthly Reports", "Get a personalised budget report emailed to you every month."),
        ])}
      </div>
      <div style="text-align:center;margin:28px 0;">
        <a href="{APP_URL}" style="background:#8D1B3D;color:white;padding:14px 32px;
           border-radius:10px;text-decoration:none;font-size:15px;font-weight:700;
           display:inline-block;">Go to My Dashboard →</a>
      </div>
      <p style="font-size:12px;color:#9ca3af;text-align:center;">
        If you didn't sign up for Smart Riyal, you can ignore this email.
      </p>
    </div>
    {_footer()}"""
    return _send(to_email, "Welcome to Smart Riyal 🇶🇦 — Your Qatar Budget AI", _wrap(body))


# ── Password Reset Email ───────────────────────────────────────────────────────

def send_password_reset(to_email: str, user_name: str, reset_token: str) -> dict:
    """Send a password reset link with a 30-minute expiry token."""
    reset_url = f"{APP_URL}?reset_token={reset_token}"
    body = f"""
    {_header("Reset Your Password", "Smart Riyal — Qatar Budget AI")}
    <div style="padding:28px 24px;">
      <p style="font-size:16px;color:#374151;">Hi <strong>{user_name}</strong>,</p>
      <p style="font-size:14px;color:#6b7280;line-height:1.6;">
        We received a request to reset your Smart Riyal password.
        Click the button below to set a new password. This link is valid for
        <strong>30 minutes</strong>.
      </p>
      <div style="text-align:center;margin:28px 0;">
        <a href="{reset_url}"
           style="background:#8D1B3D;color:white;padding:14px 32px;border-radius:10px;
                  text-decoration:none;font-size:15px;font-weight:700;display:inline-block;">
          Reset Password →
        </a>
      </div>
      <div style="background:#fef2f2;border:1px solid #fecaca;border-radius:8px;
                  padding:14px 16px;font-size:13px;color:#991b1b;margin:16px 0;">
        ⚠️ If you did NOT request a password reset, please ignore this email.
        Your account is safe — no changes have been made.
      </div>
      <p style="font-size:12px;color:#9ca3af;">
        Or copy this link into your browser:<br/>
        <a href="{reset_url}" style="color:#8D1B3D;word-break:break-all;">{reset_url}</a>
      </p>
    </div>
    {_footer()}"""
    return _send(to_email, "🔑 Reset Your Smart Riyal Password", _wrap(body))


# ── Monthly Report Email ───────────────────────────────────────────────────────

def send_monthly_report(to_email: str, user_name: str, report: dict) -> dict:
    s = report["monthly_summary"]
    score = report["score"]
    warnings = s.get("warnings", [])
    tips = s.get("tips", [])[:4]
    month = datetime.now().strftime("%B %Y")
    savings_color = "#16a34a" if s["total_savings"] >= 0 else "#dc2626"
    score_color = (
        "#16a34a" if score >= 80 else
        "#2563eb" if score >= 65 else
        "#ca8a04" if score >= 50 else
        "#dc2626"
    )

    warning_html = "".join(
        f'<div style="background:#fef2f2;border-left:4px solid #ef4444;padding:12px;'
        f'border-radius:4px;margin:8px 0;font-size:13px;">{w}</div>'
        for w in warnings
    )
    tips_html = "".join(
        f'<li style="font-size:13px;margin:6px 0;color:#374151;">{t}</li>'
        for t in tips
    )

    body = f"""
    {_header("Qatar Budget AI", f"Monthly Report — {month}")}
    <div style="padding:24px;">
      <p style="font-size:16px;color:#374151;">Hello <strong>{user_name}</strong> 👋</p>
      <p style="font-size:13px;color:#6b7280;">Here's your financial summary for {month}.</p>

      <div style="display:flex;gap:12px;flex-wrap:wrap;margin:20px 0;">
        {_card("Salary", f"{s['salary']:,.0f} QAR")}
        {_card("Spent", f"{s['total_spent']:,.0f} QAR", "#ea580c")}
        {_card("Saved", f"{s['total_savings']:,.0f} QAR", savings_color)}
        {_card("Score", f"{score}/100", score_color)}
      </div>

      <div style="background:#f9f9f9;border-radius:10px;padding:16px;margin:16px 0;">
        <div style="font-size:13px;color:#6b7280;margin-bottom:4px;">Savings Rate</div>
        <div style="background:#e5e7eb;border-radius:999px;height:10px;overflow:hidden;">
          <div style="background:{score_color};height:100%;
                      width:{min(s['savings_rate'], 100)}%;border-radius:999px;"></div>
        </div>
        <div style="font-size:13px;color:#374151;margin-top:6px;font-weight:700;">
          {s['savings_rate']}% of available income saved
        </div>
      </div>

      {'<h3 style="color:#dc2626;font-size:15px;margin:20px 0 8px;">⚠️ Spending Alerts</h3>' + warning_html if warnings else ''}
      {'<h3 style="color:#374151;font-size:15px;margin:20px 0 8px;">💡 Tips For Next Month</h3><ul style="padding-left:20px;margin:0;">' + tips_html + '</ul>' if tips else ''}

      <div style="text-align:center;margin-top:24px;">
        <a href="{APP_URL}" style="background:#8D1B3D;color:white;padding:12px 28px;
           border-radius:8px;text-decoration:none;font-size:14px;font-weight:600;
           display:inline-block;">View Full Dashboard →</a>
      </div>
    </div>
    {_footer()}"""

    subject = f"🇶🇦 Your Budget Report — {month} | Score: {score}/100"
    return _send(to_email, subject, _wrap(body))


# ── Budget Alert Email ────────────────────────────────────────────────────────

def send_budget_alert(to_email: str, user_name: str, warning_msg: str, remaining_qar: float) -> dict:
    body = f"""
    {_header("⚠️ Budget Alert", "Smart Riyal — Qatar Budget AI")}
    <div style="padding:24px;">
      <p>Hello <strong>{user_name}</strong>,</p>
      <div style="background:#fef2f2;border:1px solid #fecaca;border-radius:8px;
                  padding:16px;margin:12px 0;">
        <p style="margin:0;font-size:14px;color:#991b1b;">{warning_msg}</p>
      </div>
      <p style="font-size:13px;color:#6b7280;">
        Remaining budget this month:
        <strong style="color:#374151;">{remaining_qar:,.0f} QAR</strong>
      </p>
      <a href="{APP_URL}" style="display:inline-block;background:#8D1B3D;color:white;
         padding:10px 20px;border-radius:8px;text-decoration:none;
         font-size:14px;font-weight:600;">View Dashboard →</a>
    </div>
    {_footer()}"""
    return _send(to_email, "⚠️ Budget Alert — Smart Riyal", _wrap(body))


# ── Public helper ─────────────────────────────────────────────────────────────

def is_configured() -> bool:
    return _is_configured()
