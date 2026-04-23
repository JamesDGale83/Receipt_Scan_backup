from typing import Protocol, List, Optional, Any
from core.domain import models
from datetime import date

class ItemRepository(Protocol):
    async def get_item_by_id(self, item_id: int, user_id: int) -> Optional[models.Item]:
        ...

    async def update_item(self, item_id: int, user_id: int, **kwargs: Any) -> Optional[models.Item]:
        ...

    async def delete_item(self, item_id: int, user_id: int) -> bool:
        ...

    async def get_items_by_period(self, user_id: int, start_date: date, end_date: date) -> List[models.Item]:
        ...
        
    async def get_basket_items(self, user_id: int) -> List[models.Item]:
        ...
        
    async def create_item(self, item_data: models.Item) -> models.Item:
        ...

    async def get_price_analysis(self, user_id: int, item_name: str, start_date: date, end_date: date) -> tuple[Optional[float], Optional[float]]:
        ...

    async def commit_transaction(self) -> None:
        ...
