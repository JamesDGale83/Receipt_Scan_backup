from typing import List, Optional
from datetime import date
from core.domain import models
from core.ports.basket_repository import BasketRepository
from core.ports.item_repository import ItemRepository

async def update_basket_period(
    basket_repo: BasketRepository, 
    item_repo: ItemRepository,
    user_id: int, 
    start_date: date, 
    end_date: date
) -> bool:
    # 1. Update the period in the repository
    await basket_repo.update_basket_period(user_id, start_date, end_date)
    
    # 2. Sync prices for all items currently in the basket
    basket_items = await basket_repo.get_basket_items(user_id)
    for b_item in basket_items:
        # Note: We need the item name to find history. 
        # InflationBasket currently only has itemID.
        # We'll fetch the item to get its name.
        item = await item_repo.get_item_by_id(b_item.itemID, user_id)
        if item and item.itemName:
            p1, p2 = await item_repo.get_price_analysis(user_id, item.itemName, start_date, end_date)
            if p1 is not None and p2 is not None:
                await basket_repo.update_item_analysis(b_item.basketID, p1, p2)
                
    return True

async def sync_single_item(
    basket_repo: BasketRepository,
    item_repo: ItemRepository,
    user_id: int,
    item_id: int
) -> None:
    # Find the basket period
    start_date, end_date = await basket_repo.get_basket_period(user_id)
    if not start_date or not end_date:
        return

    # Find the basket record for this item
    basket_items = await basket_repo.get_basket_items(user_id)
    b_item = next((i for i in basket_items if i.itemID == item_id), None)
    
    if b_item:
        item = await item_repo.get_item_by_id(item_id, user_id)
        if item and item.itemName:
            p1, p2 = await item_repo.get_price_analysis(user_id, item.itemName, start_date, end_date)
            if p1 is not None and p2 is not None:
                await basket_repo.update_item_analysis(b_item.basketID, p1, p2)
