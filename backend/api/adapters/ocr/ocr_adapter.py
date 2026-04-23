import asyncio
from typing import Dict, Any, List, Tuple

from core.ports.ocr_port import OcrPort
from api.adapters.ocr.engine.ocr_service import getImageRawText, convertRawTextToInventory

class TesseractOcrAdapter(OcrPort):
    async def extract_receipt_data(self, image_bytes: bytes) -> Tuple[List[Dict[str, Any]], str]:
        """
        Executes the legacy Tesseract Engine extraction and inventory conversion scripts
        previously located in the core.
        
        The heavy blocking computer vision code is executed in background threads.
        """
        # Step 1: Run thresholding, cropping, and Tesseract parsing
        ocr_text, debug_dir = await asyncio.to_thread(getImageRawText, image_bytes)
        
        # Step 2: Extract inventory matching via Regex and fuzzy matches
        items_data, receipt_date = await asyncio.to_thread(convertRawTextToInventory, ocr_text)
        
        return items_data, receipt_date
