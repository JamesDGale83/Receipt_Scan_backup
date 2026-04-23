from api.adapters.ocr.engine.ocr_service import getImageRawText, convertRawTextToInventory, inventoryToFile
import os
import json

def verify():
    # Use absolute path relative to this script to ensure it works from anywhere
    base_dir = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    img_path = os.path.join(base_dir, 'sample_img', 'aldi_reciept.JPG')
    
    if not os.path.exists(img_path):
        print(f"Error: File {img_path} not found.")
        return

    print(f"Processing {img_path}...")
    
    # Read image as bytes to simulate API upload
    with open(img_path, "rb") as f:
        image_bytes = f.read()

    # Run OCR Service (handling preprocessing and config internally)
    print("Running OCR Pipeline...")
    # Now returns tuple (results, debug_dir)
    ocr_raw_text, debug_dir = getImageRawText(image_bytes, save_debug=True)
    
    print("-" * 20)
    print("Raw Text Snippets:")
    for key, text in ocr_raw_text.items():
        print(f"--- {key.upper()} ---")
        print(text[:200].replace('\n', ' '))
        print("...")
    print("-" * 20)
    
    print("Parsing Items...")
    
    # Pass the full dictionary to utilize the new merge logic
    inventory, date = convertRawTextToInventory(ocr_raw_text)
    
    for item in inventory:
        print(f"Item: {item['name']} | Price: {item['price']}")
        
    print("-" * 20)
    print(f"Found {len(inventory)} items. Date: {date}")
    
    if debug_dir:
        print(f"Saving inventory to debug directory: {debug_dir}")
        inventoryToFile(inventory, filename=os.path.join(debug_dir, "inventory_output"), export_format="json")
        inventoryToFile(inventory, filename=os.path.join(debug_dir, "inventory_output"), export_format="txt")
        
        # Save raw OCR text for each image type (binary)
        if 'binary' in ocr_raw_text:
             filename = os.path.join(debug_dir, "ocr_output_binary.txt")
             with open(filename, "w", encoding='utf-8') as f:
                 f.write(ocr_raw_text['binary'])
             print(f"--- Exported BINARY OCR to {filename} ---")

if __name__ == "__main__":
    verify()
