"""One registered device per account, so a membership is not shared.

The app creates a random id when it is installed (the browser profile on
the web) and sends it in the X-Device-Id header when signing in. The first
sign-in registers the account to that device. Signing in on another device
needs a code e-mailed to the account address (X-Device-Code); the account
then moves there and the old device's sessions stop working. An account can
move at most MAX_DEVICE_CHANGES times in DEVICE_CHANGE_WINDOW.

Only an HMAC of the device id is stored. Support can free an account with
`UPDATE users SET device_hash = NULL WHERE username = '<e-mail>'` (the next
sign-in registers its device) and lift the limit by deleting the user's
rows in device_changes.
"""

import hashlib
import hmac
import logging
import os
import re
from datetime import timedelta

from fastapi import HTTPException, Request
from sqlalchemy.orm import Session

import account_recovery
import auth
import mailer
import models
from models import utcnow
from rate_limit import RateLimiter

logger = logging.getLogger("backend.devices")

DEVICE_HEADER = "X-Device-Id"
CODE_HEADER = "X-Device-Code"
DEVICE_CHANGE = account_recovery.DEVICE_CHANGE
MAX_DEVICE_CHANGES = int(os.environ.get("MAX_DEVICE_CHANGES", "2"))
DEVICE_CHANGE_WINDOW = timedelta(days=30)
_DEVICE_ID = re.compile(r"^[A-Za-z0-9_-]{16,128}$")

_code_request_limiter = RateLimiter("device-code-request", 5, 3600)

UPDATE_APP = "Uygulamanın güncel sürümünü kullanman gerekiyor."
CHANGE_REQUIRED = (
    "Bu hesap başka bir cihaza kayıtlı. Hesabını bu cihaza taşımak için "
    "e-posta adresine gönderdiğimiz kodu gir. Taşıdığında diğer cihazdaki "
    "oturumun kapanır."
)
LIMIT_REACHED = (
    "Bu hesap son 30 günde {limit} kez cihaz değiştirdi; şu an yeni bir "
    "cihaza taşınamaz. Üyelik kişiseldir. Yardım için bize yazabilirsin."
)
REPLACED = (
    "Hesabın başka bir cihaza taşındı, bu cihazdaki oturumun kapandı. "
    "Bu sen değilsen hemen şifreni değiştir."
)


def _error(status: int, code: str, message: str) -> HTTPException:
    return HTTPException(status_code=status, detail={"code": code, "message": message})


def device_hash(device_id: str) -> str:
    return hmac.new(
        auth.SECRET_KEY, b"device:" + device_id.encode("ascii"), hashlib.sha256
    ).hexdigest()


def device_id_from(request: Request) -> str:
    """The caller's device id, or 400 for a client that does not send one."""
    device_id = (request.headers.get(DEVICE_HEADER) or "").strip()
    if not _DEVICE_ID.match(device_id):
        raise _error(400, "device_id_missing", UPDATE_APP)
    return device_id


def _recent_changes(db: Session, user: models.User) -> int:
    since = utcnow() - DEVICE_CHANGE_WINDOW
    return (
        db.query(models.DeviceChange)
        .filter(
            models.DeviceChange.user_id == user.id,
            models.DeviceChange.created_at >= since,
        )
        .count()
    )


def register_device(db: Session, user: models.User, request: Request) -> str:
    """Called after the credentials were checked. Returns the device hash
    for the new session, or raises when the account belongs to another
    device: 403 device_change_required (a code was e-mailed), 403
    device_limit, or 400 invalid_code."""
    current = device_hash(device_id_from(request))
    if user.device_hash is None:
        user.device_hash = current
        db.commit()
        return current
    if hmac.compare_digest(user.device_hash, current):
        return current

    if _recent_changes(db, user) >= MAX_DEVICE_CHANGES:
        logger.warning("device change refused, limit reached user_id=%s", user.id)
        raise _error(403, "device_limit", LIMIT_REACHED.format(limit=MAX_DEVICE_CHANGES))

    code = (request.headers.get(CODE_HEADER) or "").strip()
    if not code:
        if not mailer.is_configured():
            raise HTTPException(status_code=503, detail=account_recovery.MAIL_UNAVAILABLE)
        _code_request_limiter.check(str(user.id))
        try:
            account_recovery.send_code(db, user, DEVICE_CHANGE)
        except Exception:
            logger.exception("device change e-mail failed user_id=%s", user.id)
            raise HTTPException(
                status_code=503, detail=account_recovery.MAIL_UNAVAILABLE
            )
        raise _error(403, "device_change_required", CHANGE_REQUIRED)

    if not account_recovery.check_code(db, user, DEVICE_CHANGE, code):
        raise _error(400, "invalid_code", account_recovery.INVALID_CODE)

    user.device_hash = current
    db.add(models.DeviceChange(user_id=user.id, created_at=utcnow()))
    # The old device's sessions are kept until they are next used: then
    # auth.get_current_session refuses them with a message that says why.
    db.commit()
    logger.info("account moved to a new device user_id=%s", user.id)
    return current
