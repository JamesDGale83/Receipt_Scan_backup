from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func
from datetime import date
from typing import List, Optional

from core.domain import models
from core.ports.budget_repository import BudgetRepository

class BudgetRepositoryImpl(BudgetRepository):
    def __init__(self, db: AsyncSession):
        self.db = db

    async def sync_user_budget(self, budget_data: models.Budget) -> models.Budget:
        user_id = budget_data.userID
        query = select(models.Budget).where(models.Budget.userID == user_id)
        result = await self.db.execute(query)
        existing_budget = result.scalar_one_or_none()
        
        if existing_budget:
            # Update existing budget fields
            if budget_data.budgetStart is not None: existing_budget.budgetStart = budget_data.budgetStart
            if budget_data.budgetEnd is not None: existing_budget.budgetEnd = budget_data.budgetEnd
            if budget_data.budgetLimit is not None: existing_budget.budgetLimit = budget_data.budgetLimit
            if budget_data.budgetTotal is not None: existing_budget.budgetTotal = budget_data.budgetTotal
            if budget_data.overBudget is not None: existing_budget.overBudget = budget_data.overBudget
            
            await self.db.commit()
            await self.db.refresh(existing_budget)
            return existing_budget
        else:
            budget_data.userID = user_id
            self.db.add(budget_data)
            await self.db.commit()
            await self.db.refresh(budget_data)
            return budget_data

    async def get_active_budget(self, user_id: int) -> Optional[models.Budget]:
        # For MVP, assuming the latest or only record is the active one
        query = select(models.Budget).where(models.Budget.userID == user_id).order_by(models.Budget.budgetID.desc()).limit(1)
        result = await self.db.execute(query)
        budget = result.scalar_one_or_none()
        if budget:
            await self._update_budget_total(budget)
        return budget

    async def _update_budget_total(self, budget: models.Budget) -> None:
        """Dynamically calculates the total spent for a budget period."""
        # Fetch all receipts for the user first
        from sqlalchemy.orm import selectinload
        query = select(models.Receipt).where(models.Receipt.userID == budget.userID).options(selectinload(models.Receipt.items))
        result = await self.db.execute(query)
        receipts = result.scalars().all()
        
        total = 0.0
        for r in receipts:
            # Logic: If it has a date, check the range.
            # If it HAS NO DATE, include it in the active budget regardless.
            include = False
            if r.purchase_date:
                if budget.budgetStart and budget.budgetEnd:
                    if budget.budgetStart <= r.purchase_date <= budget.budgetEnd:
                        include = True
                elif budget.budgetStart:
                    if r.purchase_date >= budget.budgetStart:
                        include = True
                elif budget.budgetEnd:
                    if r.purchase_date <= budget.budgetEnd:
                        include = True
                else:
                    include = True
            else:
                # No date on receipt? Include it if this is the active budget.
                include = True
                
            if include:
                # Ensure we handle Decimal vs Float and Falsy values (0.00 is falsy!)
                raw_cost = r.total_cost if r.total_cost is not None and r.total_cost != 0 else sum(it.itemPrice or 0.0 for it in r.items) if r.items else 0.0
                total += float(raw_cost)
        
        budget.budgetTotal = total
        
        # Determine if over budget
        if budget.budgetLimit and budget.budgetTotal > budget.budgetLimit:
            budget.overBudget = True
        else:
            budget.overBudget = False
        
    async def get_budget_history(self, user_id: int) -> list[models.Budget]:
        query = select(models.Budget).where(models.Budget.userID == user_id).order_by(models.Budget.budgetID.desc())
        result = await self.db.execute(query)
        return list(result.scalars().all())
        
    async def get_budget_by_id(self, budget_id: int, user_id: int) -> Optional[models.Budget]:
        query = select(models.Budget).where(
            models.Budget.budgetID == budget_id,
            models.Budget.userID == user_id
        )
        result = await self.db.execute(query)
        budget = result.scalar_one_or_none()
        if budget:
            await self._update_budget_total(budget)
        return budget
