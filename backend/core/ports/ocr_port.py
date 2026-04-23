from typing import Protocol, List, Dict, Any, Tuple

class OcrPort(Protocol):
    async def extract_receipt_data(self, image_bytes: bytes) -> Tuple[List[Dict[str, Any]], str]:
        """
        Takes raw image bytes, runs Optical Character Recognition, and attempts to
        parse recognized text into structured items and a receipt date.

        Returns:
            Tuple containing:
            - List of dictionaries representing individual parsed items
            - A string representing the extracted shopping date
        """
        ...
