"""Free plan: a few video uploads per day.

Users without a paid membership (users.premium_until in the future) may
upload FREE_DAILY_VIDEOS videos (default 2) per day; the day starts at
midnight in Turkey (UTC+3, no daylight saving). Each uploaded video counts,
also one set of several; a video whose analysis fails is given back, a
deleted video is not (otherwise upload, delete, upload again would have no
limit).
"""

import logging
import os
from datetime import datetime, timedelta, timezone

from fastapi import HTTPException
from sqlalchemy.orm import Session

import models
from models import utcnow

logger = logging.getLogger("backend.quota")

TURKEY = timezone(timedelta(hours=3))


def daily_limit() -> int:
    return int(os.environ.get("FREE_DAILY_VIDEOS", "2"))


def is_premium(user: models.User) -> bool:
    return user.premium_until is not None and user.premium_until > utcnow()


def day_start(now: datetime | None = None) -> datetime:
    """Today's midnight in Turkey, as the naive UTC time the database uses."""
    now = now or utcnow()
    local = now.replace(tzinfo=timezone.utc).astimezone(TURKEY)
    midnight = local.replace(hour=0, minute=0, second=0, microsecond=0)
    return midnight.astimezone(timezone.utc).replace(tzinfo=None)


def used_today(db: Session, user_id: int) -> int:
    return (
        db.query(models.VideoUpload)
        .filter(
            models.VideoUpload.user_id == user_id,
            models.VideoUpload.created_at >= day_start(),
            models.VideoUpload.refunded_at.is_(None),
        )
        .count()
    )


def status(db: Session, user: models.User) -> dict:
    """What the app shows: the day's limit, how many are left, and when the
    next day starts (UTC, ISO 8601)."""
    limit = daily_limit()
    used = used_today(db, user.id)
    resets_at = day_start() + timedelta(days=1)
    return {
        "premium": is_premium(user),
        "daily_limit": limit,
        "used": used,
        "remaining": max(limit - used, 0),
        "resets_at": resets_at.replace(tzinfo=timezone.utc).isoformat(),
    }


def check(db: Session, user: models.User) -> None:
    """403 daily_limit when a free user has used today's videos."""
    if is_premium(user):
        return
    limit = daily_limit()
    if used_today(db, user.id) >= limit:
        logger.info("daily free limit reached user_id=%s", user.id)
        raise HTTPException(
            status_code=403,
            detail={
                "code": "daily_limit",
                "message": (
                    "Ücretsiz kullanım hakkın bugünlük doldu. Her gün "
                    f"{limit} ücretsiz video yükleyebilirsin; hakların yarın "
                    "yenilenecek."
                ),
            },
        )


def record(db: Session, user_id: int, analysis_id: int) -> None:
    """Counts an accepted upload; the caller commits."""
    db.add(
        models.VideoUpload(
            user_id=user_id, analysis_id=analysis_id, created_at=utcnow()
        )
    )


def refund(db: Session, analysis_id: int) -> None:
    """Gives the use back when the analysis failed; the caller commits."""
    db.query(models.VideoUpload).filter(
        models.VideoUpload.analysis_id == analysis_id,
        models.VideoUpload.refunded_at.is_(None),
    ).update({"refunded_at": utcnow()}, synchronize_session=False)
