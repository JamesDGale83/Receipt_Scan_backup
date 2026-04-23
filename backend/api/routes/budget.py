from fastapi import APIRouter, Depends, HTTPException
from typing import List

from core.domain import models
from api.routes import schemas
from core.services import budget_service
from core.ports.budget_repository import BudgetRepository
from api.dependencies.database import get_budget_repository
from api.dependencies.auth import get_current_user

router = APIRouter(prefix="/budgets", tags=["Budgets"])

@router.get("/active", response_model=schemas.BudgetSummaryResponse)
async def get_active_budget(
    budget_repo: BudgetRepository = Depends(get_budget_repository),
    current_user: models.User = Depends(get_current_user)
):
    """Current budget; must verify userID to return correct budgetLimit and budgetTotal."""
    budget = await budget_repo.get_active_budget(user_id=current_user.userID)
    if not budget:
        # Return a default empty budget instead of 404
        return models.Budget(
            budgetID=0,
            userID=current_user.userID,
            budgetLimit=0.0,
            budgetTotal=0.0,
            overBudget=False
        )
    return budget

@router.patch("/period", response_model=schemas.BudgetSummaryResponse)
async def update_budget_period(
    period_data: schemas.BudgetPeriodUpdate,
    budget_repo: BudgetRepository = Depends(get_budget_repository),
    current_user: models.User = Depends(get_current_user)
):
    """Update cycle; must verify user owns the budget record via userID."""
    domain_budget = models.Budget(
        userID=current_user.userID,
        budgetStart=period_data.budgetStart,
        budgetEnd=period_data.budgetEnd
    )
    return await budget_service.sync_budget(budget_repo=budget_repo, budget_data=domain_budget)

@router.put("/limit", response_model=schemas.BudgetSummaryResponse)
async def set_budget_limit(
    limit_data: schemas.BudgetLimitUpdate,
    budget_repo: BudgetRepository = Depends(get_budget_repository),
    current_user: models.User = Depends(get_current_user)
):
    """Set limit; must verify ownership via userID before updating budgetLimit."""
    if limit_data.budgetLimit < 0:
        raise HTTPException(status_code=400, detail="Budget limit cannot be negative")
    domain_budget = models.Budget(
        userID=current_user.userID,
        budgetLimit=limit_data.budgetLimit
    )
    return await budget_service.sync_budget(budget_repo=budget_repo, budget_data=domain_budget)

@router.get("/history", response_model=List[schemas.BudgetSummaryResponse])
async def get_budget_history(
    budget_repo: BudgetRepository = Depends(get_budget_repository),
    current_user: models.User = Depends(get_current_user)
):
    """List past budgets; must filter strictly by the authenticated userID."""
    return await budget_repo.get_budget_history(user_id=current_user.userID)

@router.get("/{budget_id}/summary", response_model=schemas.BudgetSummaryResponse)
async def get_budget_summary(
    budget_id: int,
    budget_repo: BudgetRepository = Depends(get_budget_repository),
    current_user: models.User = Depends(get_current_user)
):
    """Specific snapshot; must verify that budgetID belongs to the requester's userID."""
    budget = await budget_repo.get_budget_by_id(budget_id=budget_id, user_id=current_user.userID)
    if not budget:
        raise HTTPException(status_code=404, detail="Budget not found")
    return budget
