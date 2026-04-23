from typing import Protocol, List, Optional
from datetime import date
from core.domain import models

class BasketRepository(Protocol):
    async def get_basket_period(self, user_id: int) -> tuple[Optional[date], Optional[date]]:
        ...

    async def update_basket_period(self, user_id: int, start_date: date, end_date: date) -> bool:
        ...

    async def reset_basket_period(self, user_id: int) -> bool:
        ...

    async def get_basket_items(self, user_id: int) -> List[models.InflationBasket]:
        ...

    async def update_item_analysis(self, basket_id: int, old_price: float, new_price: float) -> bool:
        ...

    async def add_item_to_basket(self, user_id: int, item_id: int) -> bool:
        ...

    async def remove_item_from_basket(self, user_id: int, item_id: int) -> bool:
        ...
