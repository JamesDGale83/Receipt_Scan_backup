from pydantic import BaseModel, EmailStr, ConfigDict, Field, field_validator
from datetime import date
from typing import List, Optional
from decimal import Decimal, ROUND_HALF_UP

# --- Auth Schemas ---

class UserCreate(BaseModel):
    userName: str = Field(..., max_length=64)
    userMail: EmailStr
    userPass: str = Field(..., min_length=8)

class UserLogin(BaseModel):
    userMail: EmailStr
    userPass: str

class TokenResponse(BaseModel):
    access_token: str
    token_type: str

class UserProfile(BaseModel):
    userID: int
    userName: str
    userMail: EmailStr
    national_avg: float = 2
    dark_mode: bool = False
    
    model_config = ConfigDict(from_attributes=True)

class SettingsUpdate(BaseModel):
    national_avg: Optional[float] = Field(None, ge=0, le=100)
    dark_mode: Optional[bool] = None

# --- Item Schemas ---

class ItemBase(BaseModel):
    itemName: str
    itemPrice: Decimal = Field(max_digits=10, decimal_places=2)
    itemType: Optional[str] = None
    inBasket: bool = False

    @field_validator("itemPrice", mode="before")
    @classmethod
    def round_item_price(cls, v):
        """Round floating-point DB values to 2dp before Pydantic validates them."""
        if v is None:
            return v
        return Decimal(str(v)).quantize(Decimal("0.01"), rounding=ROUND_HALF_UP)

class ItemCreate(ItemBase):
    recID: int

class ItemUpdate(BaseModel):
    itemName: Optional[str] = None
    itemPrice: Optional[Decimal] = Field(None, max_digits=10, decimal_places=2)
    itemType: Optional[str] = None

class BasketToggle(BaseModel):
    inBasket: bool

class ItemResponse(ItemBase):
    itemID: int
    recID: int
    purchase_date: Optional[date] = None
    store_name: Optional[str] = None
    
    model_config = ConfigDict(from_attributes=True)

# --- Receipt Schemas ---

class ReceiptBase(BaseModel):
    purchase_date: Optional[date] = None
    store_name: Optional[str] = None
    total_cost: Optional[Decimal] = Field(None, max_digits=10, decimal_places=2)
    processing_status: str = "pending"

class ReceiptCreate(ReceiptBase):
    pass

class ReceiptUpdate(BaseModel):
    purchase_date: Optional[date] = None
    store_name: Optional[str] = None
    total_cost: Optional[Decimal] = Field(None, max_digits=10, decimal_places=2)

class ReceiptStatusUpdate(BaseModel):
    processing_status: str

class ReceiptStatus(BaseModel):
    recID: int
    processing_status: str

class ReceiptResponse(ReceiptBase):
    recID: int
    items: List[ItemResponse] = []
    
    model_config = ConfigDict(from_attributes=True)

class DateRangeResponse(BaseModel):
    minDate: Optional[date] = None
    maxDate: Optional[date] = None
    
# --- Basket & Price Analysis Schemas ---

class BasketPeriodUpdate(BaseModel):
    basketStart: date
    basketEnd: date

class BasketStatusResponse(BaseModel):
    basketStart: Optional[date] = None
    basketEnd: Optional[date] = None
    
    model_config = ConfigDict(from_attributes=True)

class BasketItemAnalysis(BaseModel):
    itemID: int
    itemName: str
    oldPrice: Optional[Decimal] = None
    newPrice: Optional[Decimal] = None
    diffPrice: Optional[Decimal] = None
    
    model_config = ConfigDict(from_attributes=True)

# --- Budget Management Schemas ---

class BudgetLimitUpdate(BaseModel):
    budgetLimit: Decimal = Field(..., max_digits=8, decimal_places=2)

class BudgetPeriodUpdate(BaseModel):
    budgetStart: date
    budgetEnd: date

class BudgetSummaryResponse(BaseModel):
    budgetID: int
    budgetStart: Optional[date] = None
    budgetEnd: Optional[date] = None
    budgetLimit: Optional[Decimal] = None
    budgetTotal: Optional[Decimal] = None
    overBudget: bool = False
    
# --- Analytics & Insights Schemas ---

class DashboardInsightsResponse(BaseModel):
    inflationPercent: Optional[float] = None
    inflationVsNational: Optional[float] = None
    replenishmentDays: int
    replenishmentItem: str
    
    model_config = ConfigDict(from_attributes=True)