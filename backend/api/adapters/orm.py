from sqlalchemy import (
    Table, Column, Integer, String, Float, Date, ForeignKey, Numeric, Boolean, MetaData
)
from sqlalchemy.orm import registry, relationship
from core.domain import models
from core.config import settings

metadata = MetaData()
mapper_registry = registry()

users_table = Table(
    "users",
    metadata,
    Column("userID", Integer, primary_key=True),
    Column("userName", String(64), unique=True, nullable=False),
    Column("userMail", String(255), unique=True, nullable=False),
    Column("userPass", String(255), nullable=False),
    Column("national_avg", Float, default=settings.NATIONAL_INFLATION_DEFAULT),
    Column("dark_mode", Boolean, default=False),
    Column("basketStart", Date),
    Column("basketEnd", Date)
)

receipts_table = Table(
    "receipts",
    metadata,
    Column("recID", Integer, primary_key=True),
    Column("purchase_date", Date),
    Column("store_name", String),
    Column("total_cost", Numeric(precision=8, scale=2)),
    Column("processing_status", String, default="pending"),
    Column("userID", Integer, ForeignKey("users.userID"))
)

items_table = Table(
    "items",
    metadata,
    Column("itemID", Integer, primary_key=True),
    Column("userID", Integer, ForeignKey("users.userID"), nullable=False),
    Column("recID", Integer, ForeignKey("receipts.recID"), nullable=False),
    Column("itemName", String(128)),
    Column("itemPrice", Float(precision=6)),
    Column("itemType", String(32)),
    Column("inBasket", Boolean, default=False)
)

budgets_table = Table(
    "budgets",
    metadata,
    Column("budgetID", Integer, primary_key=True),
    Column("userID", Integer, ForeignKey("users.userID"), nullable=False),
    Column("budgetStart", Date),
    Column("budgetEnd", Date),
    Column("budgetLimit", Float(8, 2)),
    Column("budgetTotal", Float(8, 2)),
    Column("overBudget", Boolean, default=False)
)

inflation_baskets_table = Table(
    "inflation_baskets",
    metadata,
    Column("basketID", Integer, primary_key=True),
    Column("userID", Integer, ForeignKey("users.userID"), nullable=False),
    Column("itemID", Integer, ForeignKey("items.itemID"), nullable=False),
    Column("oldPrice", Float(6, 2)),
    Column("newPrice", Float(6, 2)),
    Column("diffPrice", Float(6, 2))
)

def start_mappers():
    mapper_registry.map_imperatively(
        models.User,
        users_table,
        properties={
            "receipts": relationship(models.Receipt, back_populates="user"),
            "budget": relationship(models.Budget, back_populates="user", uselist=False),
            "basket": relationship(models.InflationBasket, back_populates="user", uselist=False),
            "items": relationship(models.Item, back_populates="user")
        }
    )
    
    mapper_registry.map_imperatively(
        models.Receipt,
        receipts_table,
        properties={
            "user": relationship(models.User, back_populates="receipts"),
            "items": relationship(models.Item, back_populates="receipt", cascade="all, delete-orphan")
        }
    )

    mapper_registry.map_imperatively(
        models.Item,
        items_table,
        properties={
            "user": relationship(models.User, back_populates="items"),
            "receipt": relationship(models.Receipt, back_populates="items")
        }
    )

    mapper_registry.map_imperatively(
        models.Budget,
        budgets_table,
        properties={
            "user": relationship(models.User, back_populates="budget")
        }
    )

    mapper_registry.map_imperatively(
        models.InflationBasket,
        inflation_baskets_table,
        properties={
            "user": relationship(models.User, back_populates="basket")
        }
    )
