from fastapi import APIRouter, Depends
from core.domain import models
from api.dependencies.auth import get_current_user
from api.routes import schemas
from core.services import analytics_service
from core.ports.receipt_repository import ReceiptRepository
from api.dependencies.database import get_receipt_repository

router = APIRouter(prefix="/analytics", tags=["Analytics"])

from core.ports.basket_repository import BasketRepository
from api.dependencies.database import get_basket_repository

@router.get("/spending-trends", response_model=schemas.DashboardInsightsResponse)
async def get_spending_trends(
    receipt_repo: ReceiptRepository = Depends(get_receipt_repository),
    basket_repo: BasketRepository = Depends(get_basket_repository),
    current_user: models.User = Depends(get_current_user)
):
    """Aggregated trends; calculates inflation and replenishment cycles."""
    return await analytics_service.get_dashboard_insights(receipt_repo, basket_repo, current_user.userID, current_user.national_avg)
