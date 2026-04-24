from fastapi import FastAPI, File, UploadFile, Form, Depends, HTTPException, status
from fastapi.middleware.cors import CORSMiddleware
import uvicorn
import logging
import os
import shutil
from datetime import datetime, timedelta
import asyncio
import uuid

# Configure logging so ocr_worker and other app loggers are visible in the terminal
logging.basicConfig(
    level=logging.INFO,
    format="%(levelname)s:     %(name)s - %(message)s",
)

from core.domain import models
from core.services.ocr_queue_service import ocr_worker, janitor_worker, enqueue_receipt_job
from api.adapters.orm import start_mappers
from api.adapters.ocr.ocr_adapter import TesseractOcrAdapter
from api.dependencies.queue import queue_adapter
from core.ports.receipt_repository import ReceiptRepository
from api.dependencies.database import get_receipt_repository
from api.dependencies.auth import get_current_user
from api.routes import auth, receipt, budget, basket, item, analytics

# ---------------- FastAPI App ----------------
app = FastAPI(title="Receipt Scanner API")

# ---------------- Queue Adapter ----------------
# Moved to api.dependencies.queue

# ---------------- CORS ----------------
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ---------------- JWT Settings ----------------
# Moving legacy auth constants that were used here over to the right spots if needed, 
# although they're likely unused now that auth.py handles it.
# ---------------- Routes ----------------

# ---------------- Routes ----------------
app.include_router(auth.router)
app.include_router(receipt.router)
app.include_router(item.router)
app.include_router(budget.router)
app.include_router(basket.router)
app.include_router(analytics.router)

@app.get("/")
def read_root():
    return {"message": "Receipt Scanner API is running"}


# ---------------- OCR Routes ----------------
@app.post("/scan-receipt")
async def scan_receipt(
    file: UploadFile = File(...), 
    receipt_repo: ReceiptRepository = Depends(get_receipt_repository),
    current_user: models.User = Depends(get_current_user)
):
    """Saves image locally and enqueues job for OCR. Does not create DB record yet."""
    # 1. Ensure uploads directory exists
    upload_dir = os.path.join(os.path.dirname(__file__), "uploads")
    os.makedirs(upload_dir, exist_ok=True)
    
    # 2. Save file
    task_id = str(uuid.uuid4())
    file_ext = file.filename.split('.')[-1] if '.' in file.filename else 'jpg'
    file_path = os.path.join(upload_dir, f"{task_id}.{file_ext}")
    
    with open(file_path, "wb") as buffer:
        buffer.write(await file.read())
        
    # 3. Queue job with user_id
    queue_adapter.set_result(task_id, {"status": "pending"})
    # Payloads in queue: (repo, task_id, file_path, user_id)
    await queue_adapter.put_job((receipt_repo, task_id, file_path, current_user.userID))
    
    return {"task_id": task_id, "status": "pending"}

@app.get("/scan-receipt/status/{task_id}")
async def get_scan_status(task_id: str):
    """Polling endpoint for the frontend to check OCR status."""
    res = queue_adapter.get_result(task_id)
    if not res:
        return {"status": "not_found", "message": "Invalid task ID"}
    return res

# ---------------- Startup Event ----------------
@app.on_event("startup")
async def startup_event():
    """Start the background worker when FastAPI boots."""
    logger = logging.getLogger("startup")
    start_mappers()
    ocr_adapter = TesseractOcrAdapter()
    asyncio.create_task(ocr_worker(ocr_adapter=ocr_adapter, queue_port=queue_adapter))
    asyncio.create_task(janitor_worker())
    logger.info("OCR worker and janitor started successfully.")

# ---------------- Run ----------------
if __name__ == "__main__":
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)