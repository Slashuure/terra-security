import time

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from .. import firestore_store
from ..database import get_db
from ..models import EmergencyContactRecord, User
from ..schemas import ContactOut, ContactWrite, Message
from ..security import get_current_user, require_admin

router = APIRouter(prefix="/contacts", tags=["contacts"])

DEFAULT_CONTACTS = [
    ("CT-police", "Police", "police", "122", "Crime, intrusion or immediate threat", 1),
    ("CT-ambulance", "Ambulance", "ambulance", "123", "Injury, collapse or medical emergency", 2),
    (
        "CT-fire",
        "Civil Protection / Fire",
        "fire",
        "180",
        "Fire, smoke, rescue and civil protection",
        3,
    ),
    ("CT-gas", "Gas Emergency", "gas", "129", "Gas leak, smell of gas or damaged line", 4),
]


def ensure_default_contacts(db: Session) -> int:
    """Insert the four national lines once, when the table is empty."""
    existing = db.scalar(select(EmergencyContactRecord.id).limit(1))
    if existing is not None:
        return 0
    for contact_id, name, service, number, note, order in DEFAULT_CONTACTS:
        db.add(
            EmergencyContactRecord(
                id=contact_id,
                name=name,
                service=service,
                number=number,
                note=note,
                sort_order=order,
            )
        )
    db.commit()
    return len(DEFAULT_CONTACTS)


@router.get("", response_model=list[ContactOut])
def list_contacts(
    _: User = Depends(get_current_user), db: Session = Depends(get_db)
) -> list[ContactOut]:
    records = db.scalars(
        select(EmergencyContactRecord).order_by(
            EmergencyContactRecord.sort_order, EmergencyContactRecord.name
        )
    ).all()
    return [ContactOut.model_validate(record) for record in records]


@router.post("", response_model=ContactOut, status_code=status.HTTP_201_CREATED)
def create_contact(
    payload: ContactWrite,
    _: User = Depends(require_admin),
    db: Session = Depends(get_db),
) -> ContactOut:
    record = EmergencyContactRecord(
        id=f"CT-{int(time.time() * 1000)}",
        name=payload.name.strip(),
        service=payload.service.strip(),
        number=payload.number.strip(),
        note=payload.note.strip(),
        sort_order=payload.sort_order,
    )
    db.add(record)
    db.commit()
    db.refresh(record)
    firestore_store.mirror_contacts([record])
    return ContactOut.model_validate(record)


@router.patch("/{contact_id}", response_model=ContactOut)
def update_contact(
    contact_id: str,
    payload: ContactWrite,
    _: User = Depends(require_admin),
    db: Session = Depends(get_db),
) -> ContactOut:
    record = db.get(EmergencyContactRecord, contact_id)
    if record is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="Contact not found."
        )
    record.name = payload.name.strip()
    record.service = payload.service.strip()
    record.number = payload.number.strip()
    record.note = payload.note.strip()
    record.sort_order = payload.sort_order
    db.commit()
    db.refresh(record)
    firestore_store.mirror_contacts([record])
    return ContactOut.model_validate(record)


@router.delete("/{contact_id}", response_model=Message)
def delete_contact(
    contact_id: str,
    _: User = Depends(require_admin),
    db: Session = Depends(get_db),
) -> Message:
    """Delete a contact. The admin UI asks for confirmation first."""
    record = db.get(EmergencyContactRecord, contact_id)
    if record is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="Contact not found."
        )
    db.delete(record)
    db.commit()
    firestore_store.delete_contact(contact_id)
    return Message(detail="Contact deleted.")
