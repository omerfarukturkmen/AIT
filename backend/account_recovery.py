"""Password reset, e-mail verification and account deletion with short
e-mailed codes.

Codes are 6 digits, stored only as an HMAC, valid for 15 minutes and
invalidated after 5 wrong attempts. Codes (not links) work the same on
mobile and web without deep-link setup.
"""

import hashlib
import hmac
import logging
import secrets
from datetime import timedelta

from fastapi import APIRouter, BackgroundTasks, Depends, HTTPException, Request
from pydantic import BaseModel, Field
from sqlalchemy.orm import Session

import auth
import mailer
import models
from models import utcnow
from rate_limit import RateLimiter, client_ip

logger = logging.getLogger("backend.account")

router = APIRouter(prefix="/auth", tags=["auth"])

PASSWORD_RESET = "password_reset"
EMAIL_VERIFICATION = "email_verification"
ACCOUNT_DELETION = "account_deletion"
DEVICE_CHANGE = "device_change"
CODE_TTL = timedelta(minutes=15)
MAX_CODE_ATTEMPTS = 5
# A new code does not cancel the one before it: an e-mail that arrives late
# after "send a new code" must still work. At most this many stay open.
OPEN_CODES_KEPT = 2

_reset_request_ip_limiter = RateLimiter("reset-request-ip", 5, 3600)
_reset_request_email_limiter = RateLimiter("reset-request-email", 3, 3600)
_reset_confirm_limiter = RateLimiter("reset-confirm", 10, 900)
_verify_request_limiter = RateLimiter("verify-request", 3, 3600)
_verify_confirm_limiter = RateLimiter("verify-confirm", 10, 900)
_deletion_request_limiter = RateLimiter("deletion-request", 3, 3600)

GENERIC_RESET_REPLY = (
    "Bu e-posta adresiyle kayıtlı bir hesap varsa doğrulama kodu gönderildi."
)
INVALID_CODE = "Kod geçersiz veya süresi dolmuş. Yeni bir kod isteyebilirsin."
MAIL_UNAVAILABLE = "E-posta gönderimi şu anda kullanılamıyor. Lütfen daha sonra tekrar dene."


class ResetRequest(BaseModel):
    email: str = Field(max_length=auth.MAX_EMAIL_LENGTH)


class ResetConfirm(BaseModel):
    email: str = Field(max_length=auth.MAX_EMAIL_LENGTH)
    code: str = Field(min_length=6, max_length=6)
    new_password: str = Field(max_length=auth.MAX_PASSWORD_LENGTH)


class VerifyConfirm(BaseModel):
    code: str = Field(min_length=6, max_length=6)


def _hash_code(code: str) -> str:
    return hmac.new(auth.SECRET_KEY, code.encode("ascii"), hashlib.sha256).hexdigest()


def _open_codes(db: Session, user: models.User, purpose: str):
    """Unused codes of this purpose, newest first."""
    return (
        db.query(models.OneTimeCode)
        .filter(
            models.OneTimeCode.user_id == user.id,
            models.OneTimeCode.purpose == purpose,
            models.OneTimeCode.used_at.is_(None),
        )
        .order_by(models.OneTimeCode.id.desc())
    )


def has_open_code(db: Session, user: models.User, purpose: str) -> bool:
    """True when a code that can still be used is waiting in the user's inbox."""
    now = utcnow()
    return any(
        r.expires_at >= now and r.attempts < MAX_CODE_ATTEMPTS
        for r in _open_codes(db, user, purpose).limit(OPEN_CODES_KEPT)
    )


def issue_code(db: Session, user: models.User, purpose: str) -> str:
    """Adds a fresh code; the previous one stays valid, older ones are dropped."""
    for old in _open_codes(db, user, purpose).offset(OPEN_CODES_KEPT - 1).all():
        db.delete(old)
    code = f"{secrets.randbelow(1_000_000):06d}"
    now = utcnow()
    db.add(
        models.OneTimeCode(
            user_id=user.id,
            purpose=purpose,
            code_hash=_hash_code(code),
            created_at=now,
            expires_at=now + CODE_TTL,
        )
    )
    db.commit()
    return code


def check_code(db: Session, user: models.User, purpose: str, code: str) -> bool:
    now = utcnow()
    records = [
        r
        for r in _open_codes(db, user, purpose).limit(OPEN_CODES_KEPT).all()
        if r.expires_at >= now and r.attempts < MAX_CODE_ATTEMPTS
    ]
    if not records:
        return False

    digest = _hash_code(code) if code.isdigit() else ""
    valid = False
    for record in records:
        # Every guess counts against every open code, so keeping two codes
        # open does not give more guesses.
        record.attempts += 1
        if digest and hmac.compare_digest(record.code_hash, digest):
            valid = True
    if valid:
        for record in _open_codes(db, user, purpose).all():
            record.used_at = now
    db.commit()
    return valid


def _code_email(code: str, purpose: str) -> tuple[str, str]:
    if purpose == PASSWORD_RESET:
        subject = "AIT şifre sıfırlama kodu / Password reset code"
        intro_tr = "Şifreni sıfırlamak için kodun"
        intro_en = "Your password reset code is"
    elif purpose == DEVICE_CHANGE:
        subject = "AIT yeni cihaz kodu / New device code"
        intro_tr = (
            "Hesabını yeni bir cihaza taşımak için kodun (taşıyınca diğer "
            "cihazdaki oturumun kapanır; bu isteği sen yapmadıysan şifreni değiştir)"
        )
        intro_en = (
            "Your code to move your account to a new device (your other "
            "device will be signed out; if this wasn't you, change your password) is"
        )
    elif purpose == ACCOUNT_DELETION:
        subject = "AIT hesap silme kodu / Account deletion code"
        intro_tr = (
            "Hesabını ve tüm verilerini kalıcı olarak silmek için kodun"
        )
        intro_en = "Your code to permanently delete your account and all its data is"
    else:
        subject = "AIT e-posta doğrulama kodu / E-mail verification code"
        intro_tr = "E-posta adresini doğrulamak için kodun"
        intro_en = "Your e-mail verification code is"
    body = (
        f"{intro_tr}: {code}\n"
        "Kod 15 dakika geçerlidir. Bu isteği sen yapmadıysan bu e-postayı yok sayabilirsin.\n\n"
        f"{intro_en}: {code}\n"
        "The code is valid for 15 minutes. If you did not request it, ignore this e-mail.\n"
    )
    return subject, body


def _deliver(to: str, subject: str, body: str, user_id: int, purpose: str) -> None:
    try:
        mailer.send_email(to, subject, body)
    except Exception:
        logger.exception("%s e-mail failed user_id=%s", purpose, user_id)


def send_code(
    db: Session,
    user: models.User,
    purpose: str,
    background: BackgroundTasks | None = None,
) -> None:
    """Issues a code and e-mails it. With ``background`` the reply goes out
    first and the e-mail right after, so the app never waits for the mail
    server (a slow SMTP login used to hold up sign-up)."""
    code = issue_code(db, user, purpose)
    subject, body = _code_email(code, purpose)
    if background is None:
        mailer.send_email(user.username, subject, body)
    else:
        background.add_task(_deliver, user.username, subject, body, user.id, purpose)


def send_verification_after_signup(
    db: Session, user: models.User, background: BackgroundTasks | None = None
) -> None:
    """Best effort: sign-up succeeds even if the e-mail cannot be sent."""
    try:
        send_code(db, user, EMAIL_VERIFICATION, background)
    except Exception:
        logger.exception("verification e-mail failed user_id=%s", user.id)


@router.post("/password-reset/request", status_code=202)
def request_password_reset(
    request: ResetRequest,
    http_request: Request,
    background: BackgroundTasks,
    db: Session = Depends(auth.get_db),
):
    if not mailer.is_configured():
        raise HTTPException(status_code=503, detail=MAIL_UNAVAILABLE)

    email = auth.normalize_email(request.email)
    _reset_request_ip_limiter.check(client_ip(http_request))
    _reset_request_email_limiter.check(email)

    user = db.query(models.User).filter(models.User.username == email).first()
    if user is not None:
        try:
            send_code(db, user, PASSWORD_RESET, background)
        except Exception:
            # Same reply either way, so the response reveals nothing.
            logger.exception("password reset e-mail failed user_id=%s", user.id)
    return {"message": GENERIC_RESET_REPLY}


@router.post("/password-reset/confirm")
def confirm_password_reset(
    request: ResetConfirm,
    http_request: Request,
    db: Session = Depends(auth.get_db),
):
    _reset_confirm_limiter.check(client_ip(http_request))

    problem = auth.password_problem(request.new_password)
    if problem:
        raise HTTPException(status_code=422, detail=problem)

    email = auth.normalize_email(request.email)
    user = db.query(models.User).filter(models.User.username == email).first()
    if user is None or not check_code(db, user, PASSWORD_RESET, request.code):
        raise HTTPException(status_code=400, detail=INVALID_CODE)

    user.password_hash = auth.hash_password(request.new_password)
    # Receiving the code proves the user owns this address.
    user.email_verified = True
    # A reset usually follows a lost/stolen password: end every session.
    db.query(models.AuthSession).filter(
        models.AuthSession.user_id == user.id
    ).delete()
    db.commit()
    logger.info("password reset user_id=%s", user.id)
    return {"message": "Şifren değiştirildi. Yeni şifrenle giriş yapabilirsin."}


@router.post("/email-verification/request", status_code=202)
def request_email_verification(
    background: BackgroundTasks,
    if_missing: bool = False,
    user: models.User = Depends(auth.get_current_user),
    db: Session = Depends(auth.get_db),
):
    """Sends a verification code. With ``if_missing`` (the app sends it when
    the code screen opens) nothing is sent while a usable code exists."""
    if user.email_verified:
        return {"message": "E-posta adresin zaten doğrulanmış.", "sent": False}
    if not mailer.is_configured():
        raise HTTPException(status_code=503, detail=MAIL_UNAVAILABLE)

    user = db.get(models.User, user.id)
    if if_missing and has_open_code(db, user, EMAIL_VERIFICATION):
        return {"message": "Doğrulama kodu zaten gönderildi.", "sent": False}

    _verify_request_limiter.check(str(user.id))
    send_code(db, user, EMAIL_VERIFICATION, background)
    return {"message": "Doğrulama kodu e-posta adresine gönderildi.", "sent": True}


@router.post("/email-verification/confirm")
def confirm_email_verification(
    request: VerifyConfirm,
    user: models.User = Depends(auth.get_current_user),
    db: Session = Depends(auth.get_db),
):
    _verify_confirm_limiter.check(str(user.id))
    user = db.get(models.User, user.id)
    if not check_code(db, user, EMAIL_VERIFICATION, request.code):
        raise HTTPException(status_code=400, detail=INVALID_CODE)

    user.email_verified = True
    db.commit()
    return {"message": "E-posta adresin doğrulandı.", "email_verified": True}


@router.post("/account-deletion/request", status_code=202)
def request_account_deletion_code(
    background: BackgroundTasks,
    user: models.User = Depends(auth.get_current_user),
    db: Session = Depends(auth.get_db),
):
    """E-mails the code that confirms "delete my account". Needed by Google
    and Apple accounts, which have no password, and by anyone who forgot it."""
    if not mailer.is_configured():
        raise HTTPException(status_code=503, detail=MAIL_UNAVAILABLE)
    _deletion_request_limiter.check(str(user.id))
    user = db.get(models.User, user.id)
    send_code(db, user, ACCOUNT_DELETION, background)
    return {"message": "Hesap silme kodu e-posta adresine gönderildi."}
