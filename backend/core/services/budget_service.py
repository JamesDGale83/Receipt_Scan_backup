from fastapi import HTTPException

from core.domain import models
from core.ports.budget_repository import BudgetRepository

async def sync_budget(budget_repo: BudgetRepository, budget_data: models.Budget) -> models.Budget:
    """Service to handle the creation or update of a user's budget."""
    # Add any business logic here (e.g. validating dates, checking budget limits)
    return await budget_repo.sync_user_budget(budget_data=budget_data)
