from fastapi import APIRouter, Depends, HTTPException, status, Query
from typing import List
from datetime import date

from core.domain import models
from api.routes import schemas
from core.services import item_service
from core.ports.item_repository import ItemRepository
from api.dependencies.database import get_item_repository
from api.dependencies.auth import get_current_user

router = APIRouter(prefix="/items", tags=["Items"])

@router.get("/by-period", response_model=List[schemas.ItemResponse])
async def get_items_by_period(
    start_date: date = Query(...),
    end_date: date = Query(...),
    item_repo: ItemRepository = Depends(get_item_repository),
    current_user: models.User = Depends(get_current_user)
):
    """Time-range query; must filter results by authenticated userID."""
    return await item_service.get_items_by_period(item_repo, user_id=current_user.userID, start_date=start_date, end_date=end_date)

@router.post("/", response_model=schemas.ItemResponse)
async def create_item(
    item_data: schemas.ItemCreate,
    item_repo: ItemRepository = Depends(get_item_repository),
    current_user: models.User = Depends(get_current_user)
):
    """Manual item creation linked to a specific receipt."""
    item_dict = item_data.model_dump()
    return await item_service.create_item(item_repo, user_id=current_user.userID, item_dict=item_dict)

@router.get("/compare-prices", response_model=List[schemas.ItemResponse])
async def compare_prices(
    item_repo: ItemRepository = Depends(get_item_repository),
    current_user: models.User = Depends(get_current_user)
):
    """Price comparison; must verify identity to compare prices within user's own data."""
    # Placeholder for actual compare logic, just returns items for MVP
    # In a real implementation this would join items grouping by itemName
    return []

@router.get("/{item_id}", response_model=schemas.ItemResponse)
async def get_item(
    item_id: int, 
    item_repo: ItemRepository = Depends(get_item_repository),
    current_user: models.User = Depends(get_current_user)
):
    """Fetch details; must verify itemID is linked to a receipt owned by the userID."""
    item = await item_service.get_item(item_repo, item_id=item_id, user_id=current_user.userID)
    if not item:
        raise HTTPException(status_code=404, detail="Item not found")
    return item

@router.put("/{item_id}", response_model=schemas.ItemResponse)
async def update_item(
    item_id: int, 
    update_data: schemas.ItemUpdate, 
    item_repo: ItemRepository = Depends(get_item_repository),
    current_user: models.User = Depends(get_current_user)
):
    """Edit item; must verify ownership of itemID via userID before updating."""
    update_dict = update_data.model_dump(exclude_unset=True)
    item = await item_service.update_item(item_repo, item_id=item_id, user_id=current_user.userID, update_data=update_dict)
    if not item:
        raise HTTPException(status_code=404, detail="Item not found")
    return item

from core.ports.basket_repository import BasketRepository
from api.dependencies.database import get_basket_repository

@router.patch("/{item_id}/basket", response_model=schemas.ItemResponse)
async def toggle_item_basket(
    item_id: int, 
    basket_data: schemas.BasketToggle, 
    item_repo: ItemRepository = Depends(get_item_repository),
    basket_repo: BasketRepository = Depends(get_basket_repository),
    current_user: models.User = Depends(get_current_user)
):
    """Toggle inBasket; must verify itemID belongs to the authenticated userID."""
    item = await item_service.toggle_basket(
        item_repo, 
        basket_repo, 
        item_id=item_id, 
        user_id=current_user.userID, 
        in_basket=basket_data.inBasket
    )
    if not item:
        raise HTTPException(status_code=404, detail="Item not found")
    return item

@router.delete("/{item_id}", status_code=status.HTTP_200_OK)
async def delete_item(
    item_id: int, 
    item_repo: ItemRepository = Depends(get_item_repository),
    current_user: models.User = Depends(get_current_user)
):
    """Remove item; must verify itemID ownership via userID."""
    success = await item_service.delete_item(item_repo, item_id=item_id, user_id=current_user.userID)
    if not success:
        raise HTTPException(status_code=400, detail="Failed to delete item")
    return {"message": "Item deleted"}
