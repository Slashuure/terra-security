"""Set the Firebase custom claim used by the Firestore and Storage rules.

Usage (from `backend/`, with the service account configured):

    python -m app.firebase_cli --email admin@site.com --role admin
    python -m app.firebase_cli --email guard@site.com --role security
    python -m app.firebase_cli --status

The claim only controls direct Firestore/Storage reads. The FastAPI backend
always determines the role from its own database, so a forged or stale claim
cannot grant admin API access.
"""

import argparse

from . import firebase


def main() -> None:
    parser = argparse.ArgumentParser(description="Terra Firebase helper")
    parser.add_argument("--email", help="Firebase Authentication account email")
    parser.add_argument(
        "--role",
        choices=["admin", "security", "none"],
        default="admin",
        help="Custom claim role; 'none' removes the claim",
    )
    parser.add_argument(
        "--status", action="store_true", help="Print Firebase readiness and exit"
    )
    args = parser.parse_args()

    if args.status:
        print("configured:", firebase.configured())
        print("project:", firebase.project_id() or "(unknown)")
        print("bucket:", firebase.storage_bucket_name() or "(unknown)")
        print("reason:", firebase.reason())
        return

    if not args.email:
        parser.error("--email is required unless --status is used")
    if not firebase.configured():
        raise SystemExit(firebase.reason())

    from firebase_admin import auth

    try:
        user = auth.get_user_by_email(args.email.strip().lower())
    except Exception as exc:
        raise SystemExit(f"No Firebase user with that email: {exc}")

    claims = dict(user.custom_claims or {})
    if args.role == "none":
        claims.pop("role", None)
    else:
        claims["role"] = args.role
    auth.set_custom_user_claims(user.uid, claims or None)
    print(f"Set role={args.role} for {args.email} (uid {user.uid}).")
    print("The client must refresh its ID token for the claim to take effect.")


if __name__ == "__main__":
    main()
