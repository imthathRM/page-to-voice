import os
import sys
from pathlib import Path

# Ensure backend directory is in python sys.path
backend_dir = Path(__file__).resolve().parent
if str(backend_dir) not in sys.path:
    sys.path.insert(0, str(backend_dir))

from database import engine, SessionLocal, Base
import models
from security import get_password_hash


def seed_database():
    """Initialize database tables and create the default admin user if not present."""
    print("Checking and creating database tables...")
    Base.metadata.create_all(bind=engine)

    db = SessionLocal()
    try:
        # Ensure default roles exist
        role_map = {}
        for r_name, r_desc in [
            ("user", "Standard registered user"),
            ("admin", "Platform administrator"),
        ]:
            role_obj = db.query(models.Role).filter(models.Role.name == r_name).first()
            if not role_obj:
                role_obj = models.Role(name=r_name, description=r_desc)
                db.add(role_obj)
                db.flush()
            role_map[r_name] = role_obj

        admin_email = "admin@pagetovoice.com"
        admin_user = db.query(models.User).filter(models.User.email == admin_email).first()

        admin_password = "1234@1234"
        if admin_user:
            print(f"Admin user already exists ({admin_email}). Updating credentials...")
            admin_user.username = "admin"
            admin_user.password_hash = get_password_hash(admin_password)
            admin_user.role_id = role_map["admin"].id
            admin_user.is_active = True
            db.commit()
            print(f"Admin user credentials successfully updated (username: 'admin', password: '{admin_password}').")
        else:
            print(f"Creating default admin user: {admin_email}...")
            admin_user = models.User(
                username="admin",
                email=admin_email,
                password_hash=get_password_hash(admin_password),
                role_id=role_map["admin"].id,
                is_active=True,
            )
            db.add(admin_user)
            db.commit()
            db.refresh(admin_user)
            print(f"Default admin user successfully created with ID: {admin_user.id}")

        # Ensure admin has a UserSettings row
        if not db.query(models.UserSettings).filter(models.UserSettings.user_id == admin_user.id).first():
            db.add(models.UserSettings(user_id=admin_user.id))
            db.commit()

    except Exception as exc:
        db.rollback()
        print(f"Error seeding database: {exc}")
        raise exc
    finally:
        db.close()


if __name__ == "__main__":
    seed_database()
