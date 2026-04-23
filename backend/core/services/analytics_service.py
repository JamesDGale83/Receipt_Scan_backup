from typing import List, Dict, Any
from core.domain import models
from core.ports.receipt_repository import ReceiptRepository
from datetime import date, timedelta
from collections import defaultdict
from core.config import settings

from core.ports.basket_repository import BasketRepository

async def get_dashboard_insights(
    receipt_repo: ReceiptRepository, 
    basket_repo: BasketRepository,
    user_id: int, 
    national_avg: float = settings.NATIONAL_INFLATION_DEFAULT
) -> Dict[str, Any]:
    """
    Calculates high-level insights for the home page dashboard:
    1. Inflation: Comparing item price changes specifically for items in the user's basket.
    2. Replenishment: Predicting when the next big trip is needed.
    """
    
    # 1. Calculate Inflation based on Basket if available
    basket_items = await basket_repo.get_basket_items(user_id)
    # Filter items that actually have price analysis data
    analyzed_items = [i for i in basket_items if i.oldPrice is not None and i.newPrice is not None]
    
    print(f"DEBUG: Found {len(basket_items)} basket items, {len(analyzed_items)} have prices.")

    avg_inflation = None
    if analyzed_items:
        total_change = 0.0
        count = 0
        for item in analyzed_items:
            # Simple average of percentage changes
            if item.oldPrice and item.oldPrice > 0:
                # Use float() to avoid TypeError if DB returns Decimal
                change = (float(item.newPrice) - float(item.oldPrice)) / float(item.oldPrice)
                total_change += change
                count += 1
        
        if count > 0:
            avg_inflation = (total_change / count) * 100
        print(f"DEBUG: Calculated average inflation of {avg_inflation}% from {count} items.")
    else:
        # Fallback to general historical average if no basket data
        receipts = await receipt_repo.get_user_receipts(user_id=user_id, limit=100)
        item_history = defaultdict(list)
        for r in receipts:
            for item in r.items:
                if item.itemName and item.itemPrice:
                    item_history[item.itemName.lower()].append({
                        'price': float(item.itemPrice),
                        'date': r.purchase_date or date.today()
                    })
        
        inflation_total = 0.0
        items_with_history = 0
        for name, history in item_history.items():
            if len(history) > 1:
                history.sort(key=lambda x: x['date'])
                oldest = history[0]['price']
                newest = history[-1]['price']
                if oldest > 0:
                    inflation_total += (newest - oldest) / oldest
                    items_with_history += 1
        avg_inflation = (inflation_total / items_with_history) * 100 if items_with_history > 0 else None

    # 2. Replenishment logic (Simplified)
    receipts = await receipt_repo.get_user_receipts(user_id=user_id, limit=100)
    replenishment_item = "Items"
    replenishment_days = 7
    
    if receipts:
        dated_receipts = [r for r in receipts if r.purchase_date]
        if len(dated_receipts) > 1:
            dated_receipts.sort(key=lambda x: x.purchase_date)
            intervals = []
            for i in range(1, len(dated_receipts)):
                delta = (dated_receipts[i].purchase_date - dated_receipts[i-1].purchase_date).days
                if delta > 0:
                    intervals.append(delta)
            
            if intervals:
                avg_interval = sum(intervals) / len(intervals)
                days_since_last = (date.today() - dated_receipts[-1].purchase_date).days
                replenishment_days = max(1, int(avg_interval - days_since_last))
                
                # Check most frequent item name
                freq = defaultdict(int)
                for r in receipts:
                    for item in r.items:
                        if item.itemName:
                            freq[item.itemName.lower()] += 1
                if freq:
                    replenishment_item = max(freq.keys(), key=lambda k: freq[k]).capitalize()

    return {
        "inflationPercent": round(avg_inflation, 1) if avg_inflation is not None else None,
        "inflationVsNational": round(avg_inflation - national_avg, 1) if avg_inflation is not None else None,
        "replenishmentDays": replenishment_days,
        "replenishmentItem": replenishment_item
    }
