from dataclasses import dataclass
from typing import Optional
from core.config import settings

@dataclass
class User:
    userName: Optional[str] = None
    userMail: Optional[str] = None
    userPass: Optional[str] = None
    userID: Optional[int] = None
    national_avg: float = settings.NATIONAL_INFLATION_DEFAULT
    dark_mode: bool = False
    basketStart: Optional[object] = None
    basketEnd: Optional[object] = None

@dataclass
class Receipt:
    recID: Optional[int] = None
    purchase_date: Optional[object] = None
    store_name: Optional[str] = None
    total_cost: Optional[float] = None
    processing_status: str = "PENDING"
    userID: Optional[int] = None

@dataclass
class Item:
    itemID: Optional[int] = None
    recID: Optional[int] = None
    userID: Optional[int] = None
    itemName: Optional[str] = None
    itemPrice: Optional[float] = None
    itemType: Optional[str] = None
    inBasket: bool = False
    purchase_date: Optional[object] = None
    store_name: Optional[str] = None

@dataclass
class Budget:
    budgetID: Optional[int] = None
    userID: Optional[int] = None
    budgetStart: Optional[object] = None
    budgetEnd: Optional[object] = None
    budgetLimit: Optional[float] = None
    budgetTotal: Optional[float] = None
    overBudget: bool = False

@dataclass
class InflationBasket:
    basketID: Optional[int] = None
    userID: Optional[int] = None
    itemID: Optional[int] = None
    basketStart: Optional[object] = None
    basketEnd: Optional[object] = None
    oldPrice: Optional[float] = None
    newPrice: Optional[float] = None
    diffPrice: Optional[float] = None