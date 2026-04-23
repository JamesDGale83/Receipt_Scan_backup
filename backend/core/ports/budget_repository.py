from typing import Protocol, List, Optional
from core.domain import models

class BudgetRepository(Protocol):
    async def sync_user_budget(self, budget_data: models.Budget) -> models.Budget:
        ...
        
    async def get_active_budget(self, user_id: int) -> Optional[models.Budget]:
        ...
        
    async def get_budget_history(self, user_id: int) -> List[models.Budget]:
        ...
        
    async def get_budget_by_id(self, budget_id: int, user_id: int) -> Optional[models.Budget]:
        ...
