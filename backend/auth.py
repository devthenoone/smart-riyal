"""Authentication — Google OAuth token verification + JWT session tokens."""
import os
from datetime import datetime, timedelta
from typing import Optional

import httpx
from jose import JWTError, jwt
from passlib.context import CryptContext

# ── Config ────────────────────────────────────────────────────────────────────
SECRET_KEY   = os.environ.get("JWT_SECRET", "smart-riyal-jwt-secret-change-in-production")
ALGORITHM    = "HS256"
TOKEN_DAYS   = 30
GOOGLE_CLIENT_ID = os.environ.get("GOOGLE_CLIENT_ID", "")  # set in env

pwd_ctx = CryptContext(schemes=["bcrypt"], deprecated="auto")

# ── JWT ───────────────────────────────────────────────────────────────────────

def create_token(user_id: int) -> str:
    exp = datetime.utcnow() + timedelta(days=TOKEN_DAYS)
    return jwt.encode({"sub": str(user_id), "exp": exp}, SECRET_KEY, algorithm=ALGORITHM)


def decode_token(token: str) -> Optional[int]:
    try:
        payload = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
        return int(payload["sub"])
    except JWTError:
        return None


# ── Google OAuth ──────────────────────────────────────────────────────────────

async def verify_google_token(id_token: str) -> dict:
    """Verify a Google ID token and return user info (email, name, picture, sub)."""
    async with httpx.AsyncClient(timeout=10) as client:
        r = await client.get(
            "https://oauth2.googleapis.com/tokeninfo",
            params={"id_token": id_token},
        )
        if r.status_code != 200:
            raise ValueError(f"Google token verification failed: {r.text[:100]}")
        data = r.json()

        # Verify it was issued for our app (if client ID is configured)
        if GOOGLE_CLIENT_ID and data.get("aud") != GOOGLE_CLIENT_ID:
            raise ValueError("Token was not issued for this app")

        required = {"email", "sub"}
        if not required.issubset(data.keys()):
            raise ValueError("Incomplete token data from Google")

        return {
            "google_id": data["sub"],
            "email":     data.get("email", ""),
            "name":      data.get("name", data.get("email", "").split("@")[0].title()),
            "picture":   data.get("picture", ""),
            "locale":    data.get("locale", "en"),
        }


# ── Password (email/password auth) ───────────────────────────────────────────

def hash_password(password: str) -> str:
    return pwd_ctx.hash(password)


def verify_password(plain: str, hashed: str) -> bool:
    return pwd_ctx.verify(plain, hashed)
