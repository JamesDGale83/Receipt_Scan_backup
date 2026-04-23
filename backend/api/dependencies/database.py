from fastapi import Depends
from sqlalchemy.ext.asyncio import AsyncSession

from api.adapters.database import get_db
from api.adapters.repositories.user_repository_impl import UserRepositoryImpl
from api.adapters.repositories.receipt_repository_impl import ReceiptRepositoryImpl
from api.adapters.repositories.budget_repository_impl import BudgetRepositoryImpl
from api.adapters.repositories.basket_repository_impl import BasketRepositoryImpl
from api.adapters.repositories.item_repository_impl import ItemRepositoryImpl

from core.ports.user_repository import UserRepository
from core.ports.receipt_repository import ReceiptRepository
from core.ports.budget_repository import BudgetRepository

async def get_user_repository(db: AsyncSession = Depends(get_db)) -> UserRepositoryImpl:
    return UserRepositoryImpl(db)

async def get_receipt_repository(db: AsyncSession = Depends(get_db)) -> ReceiptRepositoryImpl:
    return ReceiptRepositoryImpl(db)

async def get_budget_repository(db: AsyncSession = Depends(get_db)) -> BudgetRepositoryImpl:
    return BudgetRepositoryImpl(db)

async def get_item_repository(db: AsyncSession = Depends(get_db)) -> ItemRepositoryImpl:
    return ItemRepositoryImpl(db)

async def get_basket_repository(db: AsyncSession = Depends(get_db)) -> BasketRepositoryImpl:
    return BasketRepositoryImpl(db)
