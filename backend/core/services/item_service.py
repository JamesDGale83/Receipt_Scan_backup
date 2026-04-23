from fastapi import HTTPException
from typing import List, Optional
from datetime import date

from core.domain import models
from core.ports.item_repository import ItemRepository

async def get_item(item_repo: ItemRepository, item_id: int, user_id: int) -> models.Item:
    item = await item_repo.get_item_by_id(item_id, user_id)
    if not item:
        raise HTTPException(status_code=404, detail="Item not found or permission denied")
    return item

async def update_item(item_repo: ItemRepository, item_id: int, user_id: int, update_data: dict) -> models.Item:
    item = await item_repo.update_item(item_id, user_id, **update_data)
    if not item:
        raise HTTPException(status_code=404, detail="Item not found or permission denied")
    return item

async def delete_item(item_repo: ItemRepository, item_id: int, user_id: int) -> bool:
    success = await item_repo.delete_item(item_id, user_id)
    if not success:
        raise HTTPException(status_code=404, detail="Item not found or permission denied")
    return success

async def get_items_by_period(item_repo: ItemRepository, user_id: int, start_date: date, end_date: date) -> List[models.Item]:
    return await item_repo.get_items_by_period(user_id, start_date, end_date)

from core.ports.basket_repository import BasketRepository
from core.services import basket_service

async def toggle_basket(
    item_repo: ItemRepository, 
    basket_repo: BasketRepository,
    item_id: int, 
    user_id: int, 
    in_basket: bool
) -> models.Item:
    # 1. Get the source item to find its name
    source_item = await item_repo.get_item_by_id(item_id, user_id)
    if not source_item or not source_item.itemName:
        raise HTTPException(status_code=404, detail="Item not found")

    # 2. Find ALL items with the same name for this user (Case-insensitive)
    all_matching_items = await item_repo.get_items_by_name(user_id, source_item.itemName)
    
    # 3. Synchronize status for all instances in the items table
    for m_item in all_matching_items:
        await item_repo.update_item(m_item.itemID, user_id, inBasket=in_basket)
    
    # 4. Manage the unique entry in the inflation_baskets table
    if in_basket:
        # Just add the specific item we clicked (or the first one in the list)
        # to serve as the basket representative for analysis.
        await basket_repo.add_item_to_basket(user_id, item_id)
        await basket_service.sync_single_item(basket_repo, item_repo, user_id, item_id)
    else:
        # Robust removal: Remove ALL instances from the basket table
        for m_item in all_matching_items:
            await basket_repo.remove_item_from_basket(user_id, m_item.itemID)
            
    return source_item

async def create_item(item_repo: ItemRepository, user_id: int, item_dict: dict) -> models.Item:
    db_item = models.Item(
        itemName=item_dict.get('itemName'),
        itemPrice=item_dict.get('itemPrice'),
        itemType=item_dict.get('itemType'),
        recID=item_dict.get('recID'),
        userID=user_id,
        inBasket=item_dict.get('inBasket', False)
    )
    return await item_repo.create_item(db_item)
