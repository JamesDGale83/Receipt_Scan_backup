from fastapi import HTTPException
from typing import List, Optional

from core.domain import models
from core.ports.receipt_repository import ReceiptRepository

async def create_receipt_with_items(receipt_repo: ReceiptRepository, receipt_data: models.Receipt, items_data: List[models.Item], user_id: int) -> models.Receipt:
    """Service to handle the creation of a receipt along with its items."""
    if items_data and (receipt_data.total_cost is None or receipt_data.total_cost == 0.0):
        receipt_data.total_cost = sum(item.itemPrice or 0.0 for item in items_data)
    return await receipt_repo.create_receipt(receipt_data=receipt_data, items_data=items_data, user_id=user_id)

async def get_user_receipts(receipt_repo: ReceiptRepository, user_id: int, skip: int = 0, limit: int = 10) -> List[models.Receipt]:
    """Service to retrieve a paginated list of a user's receipts."""
    return await receipt_repo.get_user_receipts(user_id=user_id, skip=skip, limit=limit)

async def get_user_receipt(receipt_repo: ReceiptRepository, receipt_id: int, user_id: int) -> models.Receipt:
    """Service to retrieve a specific receipt, ensuring it belongs to the authenticated user."""
    receipt = await receipt_repo.get_user_receipt(receipt_id=receipt_id, user_id=user_id)
    if not receipt:
        raise HTTPException(status_code=404, detail="Permission Denied or Receipt Not Found")
    return receipt

async def update_user_receipt(receipt_repo: ReceiptRepository, receipt_id: int, user_id: int, update_data: dict) -> models.Receipt:
    receipt = await get_user_receipt(receipt_repo, receipt_id, user_id)
    updated_receipt = await receipt_repo.update_receipt(receipt_id=receipt.recID, **update_data)
    await receipt_repo.commit_transaction()
    return updated_receipt

async def delete_user_receipt(receipt_repo: ReceiptRepository, receipt_id: int, user_id: int) -> bool:
    receipt = await get_user_receipt(receipt_repo, receipt_id, user_id)
    return await receipt_repo.delete_receipt(receipt_id=receipt.recID)

async def process_scanned_items(receipt_repo: ReceiptRepository, receipt_id: int, items_data: List[dict], receipt_date: str = None) -> models.Receipt:
    """
    Business logic to parse OCR items, calculate totals, and update the database structure.
    """
    receipt = await receipt_repo.get_receipt_by_id(receipt_id=receipt_id)
    
    if not receipt:
        return None
        
    total_cost = 0.0
    db_items = []
    
    for item_dict in items_data:
        price = item_dict.get('price', 0.0)
        db_item = models.Item(
            itemName=item_dict.get('name', 'Unknown'),
            itemPrice=price,
            recID=receipt_id,
            userID=receipt.userID
        )
        total_cost += price
        db_items.append(db_item)
        
    # Bulk save the items via Port
    for item in db_items:
        receipt.items.append(item)
    
    # Update the receipt via Port without committing yet
    update_data = {"total_cost": total_cost}
    await receipt_repo.update_receipt(receipt_id=receipt_id, **update_data)
        
    # Commit the transaction in the service layer via Port
    await receipt_repo.commit_transaction()
    return receipt

async def get_receipt_date_range(receipt_repo: ReceiptRepository, user_id: int) -> tuple[Optional[object], Optional[object]]:
    """Service to retrieve the min and max purchase dates of all user receipts."""
    return await receipt_repo.get_receipt_date_range(user_id=user_id)