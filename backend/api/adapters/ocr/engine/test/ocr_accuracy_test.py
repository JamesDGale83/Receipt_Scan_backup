import os
import difflib

def get_debug_runs(base_dir):
    """
    Returns a sorted list of debug run directories (oldest to newest).
    """
    debug_runs_dir = os.path.join(base_dir, "debug_runs")
    if not os.path.exists(debug_runs_dir):
        return []
    
    # Find all directories starting with "run_"
    runs = sorted([
        os.path.join(debug_runs_dir, d) 
        for d in os.listdir(debug_runs_dir) 
        if os.path.isdir(os.path.join(debug_runs_dir, d)) and d.startswith("run_")
    ])
    return runs

def get_latest_debug_run(runs):
    if not runs:
        return None
    # Assuming sorted puts the newest last (run_YYYYMMDD_HHMMSS format)
    return runs[-1]

def get_oldest_debug_run(runs):
    if not runs:
        return None
    # Assuming sorted puts the oldest first
    return runs[0]

def load_text(path):
    """
    Reads text file and normalizes it (strip whitespace).
    """
    if not os.path.exists(path):
        return ""
    try:
        with open(path, "r", encoding="utf-8") as f:
            return f.read().strip()
    except Exception as e:
        print(f"Error reading {path}: {e}")
        return ""

def calculate_accuracy(ground_truth, ocr_text):
    """
    Calculates similarity ratio between ground truth and OCR text.
    Returns percentage (0-100).
    """
    if not ground_truth and not ocr_text:
        return 100.0
    if not ground_truth:
        return 0.0
    
    # SequenceMatcher ratio returns float in [0, 1]
    return difflib.SequenceMatcher(None, ground_truth, ocr_text).ratio() * 100

def main():
    # Use absolute path for reliability
    base_dir = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    
    # Path to Ground Truth
    gt_path = os.path.join(base_dir, "sample_img", "aldi_reciept_contents.txt")
    
    if not os.path.exists(gt_path):
        print(f"Error: Ground truth file not found at {gt_path}")
        return

    gt_text = load_text(gt_path)
    print(f"Ground Truth loaded from: sample_img/{os.path.basename(gt_path)}")
    print(f"Ground Truth Length: {len(gt_text)} chars")
    print("-" * 50)

    # Get Debug Runs
    runs = get_debug_runs(base_dir)
    if not runs:
        print("No debug runs found in 'debug_runs/' directory.")
        return

    # 1. Compare Oldest Run (Baseline)
    oldest_run_path = get_oldest_debug_run(runs)
    oldest_ocr_path = os.path.join(oldest_run_path, "ocr_output.txt")
    oldest_ocr_text = load_text(oldest_ocr_path)
    
    if not oldest_ocr_text:
        print(f"Warning: Oldest run ({os.path.basename(oldest_run_path)}) has no OCR output.")
        oldest_acc = 0.0
    else:
        oldest_acc = calculate_accuracy(gt_text, oldest_ocr_text)

    print(f"Oldest Run (Baseline): {os.path.basename(oldest_run_path)}")
    print(f"OCR Output Length: {len(oldest_ocr_text)} chars")
    print(f"Accuracy Score: {oldest_acc:.2f}%")
    print("-" * 50)

    # 2. Compare Latest Run (Current)
    latest_run_path = get_latest_debug_run(runs)
    latest_ocr_path = os.path.join(latest_run_path, "ocr_output.txt")
    latest_ocr_text = load_text(latest_ocr_path)
    
    if not latest_ocr_text:
        print(f"Warning: Latest run ({os.path.basename(latest_run_path)}) has no OCR output.")
        latest_acc = 0.0
    else:
        latest_acc = calculate_accuracy(gt_text, latest_ocr_text)

    print(f"Latest Run (Current): {os.path.basename(latest_run_path)}")
    print(f"OCR Output Length: {len(latest_ocr_text)} chars")
    print(f"Accuracy Score: {latest_acc:.2f}%")
    print("-" * 50)

    # 3. Summary of Change
    diff = latest_acc - oldest_acc
    if diff > 0:
        print(f"RESULT: IMPROVEMENT of +{diff:.2f}%")
    elif diff < 0:
        print(f"RESULT: REGRESSION of {diff:.2f}%")
    else:
        print("RESULT: No change in accuracy.")

if __name__ == "__main__":
    main()
