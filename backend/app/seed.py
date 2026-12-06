"""Create the first Admin account and optional demo cameras.

Usage:
  python -m app.seed --email admin@terra.security --name "Terra Admin"
  python -m app.seed --email admin@terra.security --password '...' --demo-data

With no --password the script prompts without echoing. This keeps demo
credentials out of source control and shell history.
"""

import argparse
import getpass

from sqlalchemy import func, select

from .database import Base, SessionLocal, engine
from .models import Camera, User
from .routers.contacts import ensure_default_contacts
from .security import hash_password


DEMO_CAMERAS = [
    ("CAM-01", "Main entrance", "Entrance", "Ground floor", "online", "4K"),
    ("CAM-02", "Reception desk", "Reception", "Ground floor", "online", "1080p"),
    ("CAM-03", "Loading bay", "Logistics", "Ground floor", "degraded", "1080p"),
    ("CAM-04", "Server room", "Restricted", "Floor 1", "online", "4K"),
    ("CAM-05", "Executive corridor", "Executive", "Floor 2", "offline", "1080p"),
]


def main() -> None:
    parser = argparse.ArgumentParser(description="Seed the Terra Security API")
    parser.add_argument("--email", required=True)
    parser.add_argument("--name", default="Terra Admin")
    parser.add_argument("--password", default=None)
    parser.add_argument("--demo-data", action="store_true")
    args = parser.parse_args()

    password = args.password or getpass.getpass("Admin password: ")
    if len(password) < 8:
        raise SystemExit("Password must be at least 8 characters.")

    Base.metadata.create_all(bind=engine)
    with SessionLocal() as db:
        email = args.email.lower().strip()
        existing = db.scalar(select(User).where(func.lower(User.email) == email))
        if existing is None:
            db.add(
                User(
                    name=args.name.strip(),
                    email=email,
                    password_hash=hash_password(password),
                    role="admin",
                    active=True,
                )
            )
            print(f"Created admin {email}")
        else:
            existing.role = "admin"
            existing.active = True
            print(f"Updated existing account {email} to Admin")

        if args.demo_data:
            for camera_id, name, zone, floor, status, resolution in DEMO_CAMERAS:
                if db.get(Camera, camera_id) is None:
                    db.add(
                        Camera(
                            id=camera_id,
                            name=name,
                            zone=zone,
                            floor=floor,
                            status=status,
                            resolution=resolution,
                        )
                    )
            print("Demo cameras ensured")

        ensure_default_contacts(db)
        db.commit()


if __name__ == "__main__":
    main()