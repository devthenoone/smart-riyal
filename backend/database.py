from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker, declarative_base
import os

# On Render, use the persistent disk at /data; locally use current directory
_db_dir = "/data" if os.path.isdir("/data") else os.path.dirname(os.path.abspath(__file__))
SQLALCHEMY_DATABASE_URL = f"sqlite:///{_db_dir}/qatar_budget.db"

engine = create_engine(
    SQLALCHEMY_DATABASE_URL, connect_args={"check_same_thread": False}
)
SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
Base = declarative_base()


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
