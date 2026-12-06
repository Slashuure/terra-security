from datetime import datetime, timedelta, timezone
from typing import Any, Literal

from fastapi import APIRouter, Depends, Query, Response
from sqlalchemy import case, func, select
from sqlalchemy.orm import Session

from ..database import get_db
from ..models import Camera, Incident, User
from ..schemas import AnalyticsSummary
from ..security import get_current_user, require_admin


router = APIRouter(prefix="/analytics", tags=["analytics"])
RangeValue = Literal["day", "week", "month"]
_RANGE_DAYS = {"day": 1, "week": 7, "month": 30}


def _bounds(
    range_value: str,
    date_from: datetime | None,
    date_to: datetime | None,
) -> tuple[datetime, datetime]:
    """Explicit dates win over the convenience range chips."""
    end = date_to or datetime.now(timezone.utc)
    if end.tzinfo is None:
        end = end.replace(tzinfo=timezone.utc)
    if date_from is not None:
        start = date_from
        if start.tzinfo is None:
            start = start.replace(tzinfo=timezone.utc)
    else:
        start = end - timedelta(days=_RANGE_DAYS.get(range_value, 7))
    if start > end:
        start, end = end, start
    return start, end


def _summary_data(
    db: Session,
    range_value: str,
    date_from: datetime | None,
    date_to: datetime | None,
) -> AnalyticsSummary:
    start, end = _bounds(range_value, date_from, date_to)
    in_range = (Incident.created_at >= start, Incident.created_at <= end)

    incident_total = db.scalar(
        select(func.count(Incident.id)).where(*in_range)
    ) or 0
    resolved_total = db.scalar(
        select(func.count(Incident.id)).where(
            *in_range, Incident.resolved_at.is_not(None)
        )
    ) or 0
    mean_resolution = db.scalar(
        select(
            func.avg(func.extract("epoch", Incident.resolved_at - Incident.created_at))
        ).where(*in_range, Incident.resolved_at.is_not(None))
    )
    mean_response = db.scalar(
        select(
            func.avg(
                func.extract("epoch", Incident.acknowledged_at - Incident.created_at)
            )
        ).where(*in_range, Incident.acknowledged_at.is_not(None))
    )

    day_rows = db.execute(
        select(
            func.date(Incident.created_at).label("day"),
            func.count(Incident.id).label("count"),
        )
        .where(*in_range)
        .group_by(func.date(Incident.created_at))
        .order_by(func.date(Incident.created_at))
    ).all()
    by_day = [{"day": str(row.day), "count": int(row.count)} for row in day_rows]

    category_rows = db.execute(
        select(Incident.category, func.count(Incident.id))
        .where(*in_range)
        .group_by(Incident.category)
        .order_by(func.count(Incident.id).desc())
    ).all()
    by_category = {str(row[0]): int(row[1]) for row in category_rows}

    severity_rows = db.execute(
        select(Incident.severity, func.count(Incident.id))
        .where(*in_range)
        .group_by(Incident.severity)
    ).all()
    by_severity = {str(row[0]): int(row[1]) for row in severity_rows}

    camera_rows = db.execute(
        select(
            Incident.camera_id,
            Camera.name,
            func.count(Incident.id).label("count"),
        )
        .join(Camera, Camera.id == Incident.camera_id)
        .where(*in_range)
        .group_by(Incident.camera_id, Camera.name)
        .order_by(func.count(Incident.id).desc())
        .limit(5)
    ).all()
    top_cameras = [
        {"camera_id": row.camera_id, "name": row.name, "count": int(row.count)}
        for row in camera_rows
    ]

    team_rows = db.execute(
        select(
            Incident.assigned_to,
            func.count(Incident.id).label("assigned"),
            func.sum(
                case((Incident.resolved_at.is_not(None), 1), else_=0)
            ).label("resolved"),
            func.avg(
                case(
                    (
                        Incident.resolved_at.is_not(None),
                        func.extract(
                            "epoch", Incident.resolved_at - Incident.created_at
                        ),
                    ),
                    else_=None,
                )
            ).label("mean_seconds"),
        )
        .where(*in_range, Incident.assigned_to != "")
        .group_by(Incident.assigned_to)
        .order_by(func.count(Incident.id).desc())
    ).all()
    team_performance = [
        {
            "member": str(row.assigned_to),
            "assigned": int(row.assigned),
            "resolved": int(row.resolved or 0),
            "mean_resolution_seconds": int(row.mean_seconds or 0),
        }
        for row in team_rows
    ]

    status_rows = db.execute(
        select(Camera.status, func.count(Camera.id)).group_by(Camera.status)
    ).all()
    status_counts = {str(row[0]): int(row[1]) for row in status_rows}
    total_cameras = sum(status_counts.values())
    online_cameras = status_counts.get("online", 0)
    uptime = (online_cameras / total_cameras * 100) if total_cameras else 0.0
    camera_availability = {
        "total": total_cameras,
        "online": online_cameras,
        "degraded": status_counts.get("degraded", 0),
        "offline": status_counts.get("offline", 0),
        "maintenance": status_counts.get("maintenance", 0),
        "percent": round(float(uptime), 1),
    }

    return AnalyticsSummary(
        range=range_value,
        incident_total=int(incident_total),
        resolved_total=int(resolved_total),
        mean_resolution_seconds=int(mean_resolution or 0),
        by_day=by_day,
        by_category=by_category,
        top_cameras=top_cameras,
        uptime_percent=round(float(uptime), 1),
        unresolved_total=int(incident_total) - int(resolved_total),
        mean_response_seconds=int(mean_response or 0),
        by_severity=by_severity,
        camera_availability=camera_availability,
        team_performance=team_performance,
        date_from=start.isoformat(),
        date_to=end.isoformat(),
    )


@router.get("/summary", response_model=AnalyticsSummary)
def summary(
    range_value: RangeValue = Query(default="week", alias="range"),
    date_from: datetime | None = None,
    date_to: datetime | None = None,
    _: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> AnalyticsSummary:
    return _summary_data(db, range_value, date_from, date_to)


@router.get("/export.csv")
def export_summary_csv(
    range_value: RangeValue = Query(default="week", alias="range"),
    date_from: datetime | None = None,
    date_to: datetime | None = None,
    _: User = Depends(require_admin),
    db: Session = Depends(get_db),
) -> Response:
    """The report as CSV: totals, breakdowns, cameras and team performance."""
    report = _summary_data(db, range_value, date_from, date_to)
    rows: list[tuple[str, Any]] = [
        ("Report from", report.date_from or ""),
        ("Report to", report.date_to or ""),
        ("Total incidents", report.incident_total),
        ("Resolved incidents", report.resolved_total),
        ("Unresolved incidents", report.unresolved_total),
        ("Average response seconds", report.mean_response_seconds),
        ("Average resolution seconds", report.mean_resolution_seconds),
        ("Camera availability percent", report.uptime_percent),
    ]
    for severity in sorted(report.by_severity):
        rows.append((f"Incidents severity {severity}", report.by_severity[severity]))
    for category in sorted(report.by_category):
        rows.append((f"Incidents type {category}", report.by_category[category]))
    availability = report.camera_availability or {}
    for key in ("total", "online", "degraded", "offline", "maintenance"):
        rows.append((f"Cameras {key}", availability.get(key, 0)))
    for member in report.team_performance:
        rows.append(
            (
                f"Team {member['member']} assigned",
                member["assigned"],
            )
        )
        rows.append(
            (
                f"Team {member['member']} resolved",
                member["resolved"],
            )
        )
        rows.append(
            (
                f"Team {member['member']} mean resolution seconds",
                member["mean_resolution_seconds"],
            )
        )
    for day in report.by_day:
        rows.append((f"Incidents on {day['day']}", day["count"]))

    lines = ["metric,value"]
    for label, value in rows:
        text = str(value).replace('"', '""')
        lines.append(f'"{label}","{text}"')
    return Response(
        content="\n".join(lines) + "\n",
        media_type="text/csv",
        headers={
            "Content-Disposition": 'attachment; filename="terra-analytics.csv"'
        },
    )


@router.get("/cameras")
def camera_breakdown(
    _: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> list[dict]:
    rows = db.execute(
        select(
            Camera.id,
            Camera.name,
            Camera.status,
            Camera.floor,
            func.count(Incident.id).label("incidents"),
        )
        .outerjoin(Incident, Incident.camera_id == Camera.id)
        .group_by(Camera.id, Camera.name, Camera.status, Camera.floor)
        .order_by(func.count(Incident.id).desc())
    ).all()
    return [
        {
            "camera_id": row.id,
            "name": row.name,
            "status": row.status,
            "floor": row.floor,
            "incidents": int(row.incidents),
        }
        for row in rows
    ]


@router.get("/categories")
def category_breakdown(
    range_value: RangeValue = Query(default="week", alias="range"),
    date_from: datetime | None = None,
    date_to: datetime | None = None,
    _: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict[str, int]:
    start, end = _bounds(range_value, date_from, date_to)
    rows = db.execute(
        select(Incident.category, func.count(Incident.id))
        .where(Incident.created_at >= start, Incident.created_at <= end)
        .group_by(Incident.category)
    ).all()
    return {str(row[0]): int(row[1]) for row in rows}
