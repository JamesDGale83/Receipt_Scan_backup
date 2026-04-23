import pytesseract
from pytesseract import Output
from PIL import Image
import io
import cv2
import numpy as np
from typing import Dict, List, Union, Tuple, Optional
from api.adapters.ocr.engine.receipt_preprocessor import ReceiptPreprocessor
import re
import json
from dateutil import parser

def getImageRawText(image_bytes: bytes, save_debug: bool = False) -> Tuple[Dict[str, str], Optional[str]]:
    try:
        # Convert bytes to numpy array for cv2
        nparr = np.frombuffer(image_bytes, np.uint8)
        image_np = cv2.imdecode(nparr, cv2.IMREAD_COLOR)
        
        if image_np is None:
            raise ValueError("Could not decode image")
            
        preprocessor = ReceiptPreprocessor()
        # Get dictionary of processed images {'binary': ..., 'grayscale': ...}
        # Returns tuple (processed_images, debug_dir)
        processed_images, debug_dir = preprocessor.process_receipt(image_np, save_debug=save_debug)
        
        raw_text = {}
        
        # Tesseract configuration
        whitelist = "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ.$%/-:,#() "
        custom_config = r'--oem 3 --psm 4 -c load_system_dawg=0 -c load_freq_dawg=0 -c tessedit_char_whitelist="{}"'.format(whitelist)
        
        # ---------------------------------------------------------
        # CROPPING LOGIC
        # ---------------------------------------------------------
        # Use the binary image to find the "Total" line
        binary_img = processed_images.get('binary')
        crop_y = -1
        
        if binary_img is not None:
             try:
                # We need a slightly looser config for finding words like "Total"
                # The strict whitelist above might filter out 'Total' if we are not careful
                # But actually, let's use a standard config for detection to be safe
                detect_config = r'--oem 3 --psm 4'
                data = pytesseract.image_to_data(binary_img, output_type=Output.DICT, config=detect_config)
                
                n_boxes = len(data['text'])
                total_y = -1
                total_height = 0
                
                for i in range(n_boxes):
                    text = data['text'][i].strip().lower()
                    conf = int(data['conf'][i])
                    
                    # Look for keywords indicating the end of the useful part
                    if conf > 30 and ("total" in text or "amount" in text or "subtotal" in text):
                        (x, y, w, h) = (data['left'][i], data['top'][i], data['width'][i], data['height'][i])
                        
                        # We want the lowest "Total" (usually the grand total)
                        if y > total_y:
                            total_y = y
                            total_height = h
                            
                if total_y != -1:
                    # Add some padding (e.g. 50px) below the line
                    pass # DISABLED CROPPING FOR TESTING
                    # crop_y = total_y + total_height + 50
             except Exception as e:
                 print(f"Error during crop detection: {e}")

        for key, img in processed_images.items():
            target_img = img
            if crop_y != -1 and crop_y < img.shape[0]:
                print(f"Cropping {key} image at Y={crop_y}")
                target_img = img[0:crop_y, :]
                
            text = pytesseract.image_to_string(target_img, config=custom_config)
            raw_text[key] = text
            
        return raw_text, debug_dir
    except Exception as e:
        print(f"Error during OCR: {e}")
        return {"binary": "", "grayscale": ""}, None

def _parse_single_text_source(text: str) -> List[dict]:
    lines = [line.strip().upper() for line in text.split('\n') if line.strip()]
    items = []

    # Define the Stop Anchor to prevent reading totals/footers as items
    boundary_index = len(lines)
    for i, line in enumerate(lines):
        if any(anchor in line for anchor in ["SUBTOTAL", "AMOUNT DUE", "TOTAL"]):
            boundary_index = i
            break

    # Item Regex (Handles 4-6+ digit PLU, Price, and F/FA/FC flags)
    # Looks for: optional PLU, Item Name, Price, optional Flag
    item_regex = r'^(?:\d+\s+)?(.*?)\s+(\d+[\.,]\d{2})(?:\s+(F[A-Z]*))?$'

    for line in lines[:boundary_index]:
        if line.startswith('(') or ' X ' in line:
            continue

        match = re.search(item_regex, line)
        if match:
            name = match.group(1).strip()
            price = match.group(2).replace(',', '.')
            flag = match.group(3)
            category = "Food" if flag and flag.startswith('F') else "Other"

            items.append({
                "name": name,
                "price": float(price),
                "category": category
            })
    return items

def convertRawTextToInventory(ocr_input: Union[str, Dict[str, str]]) -> Tuple[List[dict], str]:
    # 1. Determine text source (Binary Only)
    text_source = ""
    
    if isinstance(ocr_input, str):
        text_source = ocr_input
    else:
        text_source = ocr_input.get('binary', '')

    # 2. Global Date Extraction
    date_match = re.search(r'(\d{2}/\d{2}/\d{2,4})', text_source)
    receipt_date = date_match.group(1) if date_match else "Unknown"

    # 3. Parse Items from binary source
    items = _parse_single_text_source(text_source)
            
    return items, receipt_date

def inventoryToFile(inventory, filename="receipt_data", export_format="json"):
    if export_format.lower() == "json":
        full_filename = f"{filename}.json"
        with open(full_filename, 'w', encoding='utf-8') as f:
            json.dump(inventory, f, indent=4)
        print(f"--- Exported JSON to {full_filename} ---")
    elif export_format.lower() == "txt":
        full_filename = f"{filename}.txt"
        with open(full_filename, 'w', encoding='utf-8') as f:
            for item in inventory:
                f.write(f"[{item['category']}] {item['name']}: ${item['price']}\n")
        print(f"--- Exported TXT to {full_filename} ---")
