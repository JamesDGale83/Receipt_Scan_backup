from fastapi import APIRouter, Depends, HTTPException, UploadFile, File, status
from typing import List, Dict, Optional
import os
import shutil
import uuid
from datetime import date

from core.domain import models
from api.routes import schemas
from core.services import receipt_service
from core.ports.receipt_repository import ReceiptRepository
from api.dependencies.database import get_receipt_repository
from api.dependencies.auth import get_current_user

router = APIRouter(prefix="/receipts", tags=["Receipts"])

# GET ALL RECEIPTS
@router.get("/", response_model=List[schemas.ReceiptResponse])
async def get_all_receipts(
    skip: int = 0, 
    limit: int = 100,
    receipt_repo: ReceiptRepository = Depends(get_receipt_repository),
    current_user: models.User = Depends(get_current_user)
):
    """Get all receipts for the logged-in user."""
    return await receipt_service.get_user_receipts(receipt_repo, user_id=current_user.userID, skip=skip, limit=limit)


# GET DATE RANGE
@router.get("/date-range", response_model=schemas.DateRangeResponse)
async def get_receipt_date_range(
    receipt_repo: ReceiptRepository = Depends(get_receipt_repository),
    current_user: models.User = Depends(get_current_user)
):
    """Get the min and max purchase dates of all receipts for the user."""
    min_date, max_date = await receipt_service.get_receipt_date_range(receipt_repo, user_id=current_user.userID)
    return schemas.DateRangeResponse(minDate=min_date, maxDate=max_date)


# GET SINGLE RECEIPT
@router.get("/{receipt_id}", response_model=schemas.ReceiptResponse)
async def get_receipt(
    receipt_id: int,
    receipt_repo: ReceiptRepository = Depends(get_receipt_repository),
    current_user: models.User = Depends(get_current_user)
):
    return await receipt_service.get_user_receipt(receipt_repo, receipt_id=receipt_id, user_id=current_user.userID)


# GET RECEIPT STATUS
@router.get("/{receipt_id}/status", response_model=schemas.ReceiptStatus)
async def get_receipt_status(
    receipt_id: int,
    receipt_repo: ReceiptRepository = Depends(get_receipt_repository),
    current_user: models.User = Depends(get_current_user)
):
    receipt = await receipt_service.get_user_receipt(receipt_repo, receipt_id=receipt_id, user_id=current_user.userID)
    return schemas.ReceiptStatus(recID=receipt.recID, processing_status=receipt.processing_status)


# UPLOAD RECEIPT
@router.post("/", status_code=status.HTTP_202_ACCEPTED)
async def upload_receipt(
    file: UploadFile = File(...),
    receipt_repo: ReceiptRepository = Depends(get_receipt_repository),
    current_user: models.User = Depends(get_current_user)
):
    """
    Upload a receipt image, save it temporarily, create a pending record.
    """
    # Save file to backend/uploads
    upload_dir = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(__file__))), "uploads")
    os.makedirs(upload_dir, exist_ok=True)

    file_ext = file.filename.split('.')[-1] if '.' in file.filename else 'jpg'
    unique_filename = f"{uuid.uuid4()}.{file_ext}"
    file_path = os.path.join(upload_dir, unique_filename)

    with open(file_path, "wb") as buffer:
        shutil.copyfileobj(file.file, buffer)

    # Create pending receipt record
    receipt_data = models.Receipt(
        store_name="Pending OCR",
        total_cost=0.0,
        processing_status="PENDING",
        userID=current_user.userID
    )
    db_receipt = await receipt_service.create_receipt_with_items(receipt_repo, receipt_data, [], current_user.userID)

    return {"message": "Receipt uploaded successfully", "recID": db_receipt.recID, "status": "PENDING"}


# UPDATE RECEIPT
@router.patch("/{receipt_id}", response_model=schemas.ReceiptResponse)
async def update_receipt(
    receipt_id: int,
    update_data: schemas.ReceiptUpdate,
    receipt_repo: ReceiptRepository = Depends(get_receipt_repository),
    current_user: models.User = Depends(get_current_user)
):
    update_dict = update_data.model_dump(exclude_unset=True)
    updated_receipt = await receipt_service.update_user_receipt(receipt_repo, receipt_id=receipt_id, user_id=current_user.userID, update_data=update_dict)
    return updated_receipt


# DELETE RECEIPT
@router.delete("/{receipt_id}", status_code=status.HTTP_200_OK)
async def delete_receipt(
    receipt_id: int,
    receipt_repo: ReceiptRepository = Depends(get_receipt_repository),
    current_user: models.User = Depends(get_current_user)
):
    success = await receipt_service.delete_user_receipt(receipt_repo, receipt_id=receipt_id, user_id=current_user.userID)
    if not success:
        raise HTTPException(status_code=400, detail="Failed to delete receipt")
    return {"message": "Receipt deleted"}


# EXTERNAL UPDATE ENDPOINT
@router.patch("/{receipt_id}/external-update", response_model=schemas.ReceiptResponse)
async def external_update_receipt(
    receipt_id: int,
    update_data: Dict,  # e.g., store_name, purchase_date, total_cost, processing_status
    receipt_repo: ReceiptRepository = Depends(get_receipt_repository)
):
    """
    Endpoint for external systems (OCR, imports) to update receipt data.
    """
    allowed_fields = {"store_name", "purchase_date", "total_cost", "processing_status"}
    filtered_update = {k: v for k, v in update_data.items() if k in allowed_fields}

    if not filtered_update:
        raise HTTPException(status_code=400, detail="No valid fields to update")

    # For external updates, bypass user_id validation for now
    updated_receipt = await receipt_service.update_user_receipt(
        receipt_repo, receipt_id=receipt_id, user_id=None, update_data=filtered_update
    )

    if not updated_receipt:
        raise HTTPException(status_code=404, detail="Receipt not found")
    return updated_receipt

# PROCESS SCANNED ITEMS
@router.post("/{receipt_id}/process-items", response_model=schemas.ReceiptResponse)
async def process_receipt_items(
    receipt_id: int,
    items_data: List[Dict],  # each dict: {"name": str, "price": float, "itemType": Optional[str]}
    receipt_repo: ReceiptRepository = Depends(get_receipt_repository)
):
    """
    Accept a list of items from an external OCR system and update the receipt.
    Calculates total cost and stores each item in the database.
    """
    updated_receipt = await receipt_service.process_scanned_items(
        receipt_repo=receipt_repo,
        receipt_id=receipt_id,
        items_data=items_data
    )

    if not updated_receipt:
        raise HTTPException(status_code=404, detail="Receipt not found")

    return updated_receipt