import asyncio
import logging
import os
import time
import traceback
from datetime import date
from typing import Any, Optional

from dateutil import parser as dateutil_parser

from core.ports.ocr_port import OcrPort
from core.ports.receipt_repository import ReceiptRepository
from core.ports.queue_port import QueuePort

logger = logging.getLogger("ocr_worker")


async def janitor_worker():
    """Background task to clean up 'ghost' files older than 30 minutes."""
    upload_dir = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(__file__))), "uploads")
    while True:
        try:
            if os.path.exists(upload_dir):
                now = time.time()
                for filename in os.listdir(upload_dir):
                    file_path = os.path.join(upload_dir, filename)
                    if os.path.isfile(file_path):
                        mtime = os.path.getmtime(file_path)
                        # If older than 30 minutes (1800 seconds)
                        if (now - mtime) > 1800:
                            os.remove(file_path)
                            logger.info(f"Janitor: Cleaned up ghost file {filename}")
        except Exception as e:
            logger.error(f"Janitor error: {e}")

        # Run once an hour
        await asyncio.sleep(3600)


async def ocr_worker(ocr_adapter: OcrPort, queue_port: QueuePort):
    """Background worker that continuously processes images from the queue."""
    while True:
        # Expected tuple: (repo, task_id, file_path, user_id)
        job_data = await queue_port.get_job()
        if not job_data or len(job_data) < 4:
            queue_port.task_done()
            continue

        receipt_repo, task_id, file_path, user_id = job_data

        try:
            await process_receipt_job(receipt_repo, ocr_adapter, task_id, file_path, user_id)
        except Exception as e:
            logger.error(
                f"[task={task_id}] Unhandled exception in ocr_worker: "
                f"{type(e).__name__}: {e}\n{traceback.format_exc()}"
            )
            queue_port.set_result(task_id, {"status": "failed", "message": str(e)})
        finally:
            queue_port.task_done()


async def process_receipt_job(
    receipt_repo: ReceiptRepository,
    ocr_adapter: OcrPort,
    task_id: str,
    file_path: str,
    user_id: int,
):
    """Worker task that runs OCR and ONLY creates DB record if items are found."""
    from api.dependencies.queue import queue_adapter  # Centralized adapter

    try:
        # 1. Update status to PROCESSING
        queue_adapter.set_result(task_id, {"status": "processing"})
        logger.info(f"[task={task_id}] Starting OCR — file: {file_path}")

        # 2. Run Tesseract OCR
        with open(file_path, "rb") as f:
            image_bytes = f.read()

        items_data, receipt_date = await ocr_adapter.extract_receipt_data(image_bytes)
        logger.info(
            f"[task={task_id}] OCR complete — {len(items_data)} item(s) found, date={receipt_date}"
        )

        # 3. Check if we found anything (no empty rows!)
        if not items_data:
            logger.warning(
                f"[task={task_id}] No receipt items extracted from image. Marking as failed."
            )
            queue_adapter.set_result(
                task_id, {"status": "failed", "message": "No receipt data found."}
            )
            return

        # 4. Create the real record in DB since we have data
        from core.domain import models
        from core.services.receipt_service import create_receipt_with_items

        store_name = "Scanned Receipt"

        # Parse the raw date string returned by OCR into a real date object.
        # PostgreSQL rejects plain strings for DATE columns.
        parsed_date: Optional[date] = None
        if receipt_date and receipt_date != "Unknown":
            try:
                parsed_date = dateutil_parser.parse(receipt_date, dayfirst=False).date()
                logger.info(f"[task={task_id}] Parsed receipt date: {parsed_date}")
            except Exception as date_err:
                logger.warning(
                    f"[task={task_id}] Could not parse date '{receipt_date}': {date_err} — storing NULL"
                )

        receipt_data = models.Receipt(
            store_name=store_name,
            purchase_date=parsed_date,
            processing_status="COMPLETED",
            userID=user_id,
        )

        # Convert item dicts to models
        db_items = [
            models.Item(
                itemName=it["name"],
                itemPrice=it["price"],
                itemType=it.get("category"),
                userID=user_id,
            )
            for it in items_data
        ]

        db_receipt = await create_receipt_with_items(
            receipt_repo, receipt_data, db_items, user_id
        )
        logger.info(
            f"[task={task_id}] Receipt saved — recID={db_receipt.recID}, "
            f"items={len(db_items)}, total={receipt_data.total_cost}"
        )

        # 5. Finalize status
        queue_adapter.set_result(
            task_id, {"status": "completed", "recID": db_receipt.recID}
        )

    except Exception as e:
        logger.error(
            f"[task={task_id}] ❌ OCR job FAILED — {type(e).__name__}: {e}\n"
            + traceback.format_exc()
        )
        queue_adapter.set_result(
            task_id,
            {"status": "failed", "message": f"{type(e).__name__}: {e}"},
        )
        raise  # re-raise so ocr_worker's outer handler also logs it

    finally:
        # Always clean up the uploaded file
        if os.path.exists(file_path):
            os.remove(file_path)
            logger.info(f"[task={task_id}] Cleaned up upload: {file_path}")


async def enqueue_receipt_job(
    queue_port: QueuePort,
    receipt_repo: ReceiptRepository,
    rec_id: Any,
    file_path: str,
):
    """Utility to push job to the queue from API."""
    await queue_port.put_job((receipt_repo, rec_id, file_path))
