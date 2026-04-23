from fastapi import APIRouter, Depends, Query
from typing import List

from core.domain import models
from api.routes import schemas
from core.ports.basket_repository import BasketRepository
from core.ports.item_repository import ItemRepository
from api.dependencies.database import get_basket_repository, get_item_repository
from api.dependencies.auth import get_current_user

router = APIRouter(prefix="/basket", tags=["Basket"])

@router.get("/status", response_model=schemas.BasketStatusResponse)
async def get_basket_status(
    basket_repo: BasketRepository = Depends(get_basket_repository),
    current_user: models.User = Depends(get_current_user)
):
    """Fetch dates; must verify userID to return user-specific basketStart and basketEnd."""
    start_date, end_date = await basket_repo.get_basket_period(user_id=current_user.userID)
    return schemas.BasketStatusResponse(basketStart=start_date, basketEnd=end_date)

from core.services import basket_service

@router.patch("/period", response_model=schemas.BasketStatusResponse)
async def update_basket_period(
    period_data: schemas.BasketPeriodUpdate,
    basket_repo: BasketRepository = Depends(get_basket_repository),
    item_repo: ItemRepository = Depends(get_item_repository),
    current_user: models.User = Depends(get_current_user)
):
    """Update dates; must verify ownership of the basket record via userID."""
    await basket_service.update_basket_period(
        basket_repo,
        item_repo,
        user_id=current_user.userID, 
        start_date=period_data.basketStart, 
        end_date=period_data.basketEnd
    )
    return schemas.BasketStatusResponse(basketStart=period_data.basketStart, basketEnd=period_data.basketEnd)

@router.post("/reset", response_model=schemas.BasketStatusResponse)
async def reset_basket(
    basket_repo: BasketRepository = Depends(get_basket_repository),
    current_user: models.User = Depends(get_current_user)
):
    """Clear period; must verify userID to reset only their specific window."""
    await basket_repo.reset_basket_period(user_id=current_user.userID)
    return schemas.BasketStatusResponse(basketStart=None, basketEnd=None)

@router.get("/items", response_model=List[schemas.BasketItemAnalysis])
async def get_basket_items(
    basket_repo: BasketRepository = Depends(get_basket_repository),
    item_repo: ItemRepository = Depends(get_item_repository),
    current_user: models.User = Depends(get_current_user)
):
    """Retrieve full analysis for items in user's basket."""
    raw_basket = await basket_repo.get_basket_items(user_id=current_user.userID)
    
    results = []
    for bi in raw_basket:
        if bi.itemID == 0: continue
        item = await item_repo.get_item_by_id(bi.itemID, current_user.userID)
        results.append({
            "itemID": bi.itemID,
            "itemName": item.itemName if item else "Unknown",
            "oldPrice": bi.oldPrice,
            "newPrice": bi.newPrice,
            "diffPrice": bi.diffPrice
        })
    return results
