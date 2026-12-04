"""Per-user app data kept on the server so it follows the account.

The app stores a few JSON documents locally (weights, program, favorites,
profile photo). It sends each change here and reads them back on sign-in,
so a new phone or the web app shows the same data. The newest write (by the
client's timestamp) wins.
"""

from __future__ import annotations

import json
from typing import Any

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy.orm import Session

import auth
import models

router = APIRouter(prefix="/me/state", tags=["state"])

# Names the app may store, and the most bytes per document (the photo is a
# 512 px JPEG in base64, well under this).
SYNCED_NAMES = frozenset({"body", "program.v2", "favorites", "profile.photo"})
MAX_DOCUMENT_BYTES = 400_000


class StateDocument(BaseModel):
    data: Any
    updated_at: int = Field(ge=0)


def _row(db: Session, user_id: int, name: str) -> models.UserState | None:
    return (
        db.query(models.UserState)
        .filter(models.UserState.user_id == user_id, models.UserState.name == name)
        .first()
    )


@router.get("")
def read_state(
    current_user: models.User = Depends(auth.get_current_user),
    db: Session = Depends(auth.get_db),
):
    rows = db.query(models.UserState).filter(
        models.UserState.user_id == current_user.id
    )
    return {
        row.name: {"data": json.loads(row.data), "updated_at": row.updated_at}
        for row in rows
    }


@router.put("/{name}")
def write_state(
    name: str,
    document: StateDocument,
    current_user: models.User = Depends(auth.get_current_user),
    db: Session = Depends(auth.get_db),
):
    if name not in SYNCED_NAMES:
        raise HTTPException(status_code=404, detail="Bilinmeyen veri.")
    encoded = json.dumps(document.data, ensure_ascii=False)
    if len(encoded.encode()) > MAX_DOCUMENT_BYTES:
        raise HTTPException(status_code=413, detail="Veri çok büyük.")

    row = _row(db, current_user.id, name)
    if row is None:
        row = models.UserState(
            user_id=current_user.id,
            name=name,
            data=encoded,
            updated_at=document.updated_at,
        )
        db.add(row)
    elif document.updated_at >= row.updated_at:
        row.data = encoded
        row.updated_at = document.updated_at
    # An older write (e.g. an offline phone catching up) does not win.
    db.commit()
    return {"name": name, "updated_at": row.updated_at}
