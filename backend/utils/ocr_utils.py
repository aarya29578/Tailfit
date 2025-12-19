import pytesseract
from PIL import Image, ImageFilter, ImageOps
import re
from typing import List, Dict


def extract_measurements_from_handwritten(image_path: str) -> List[Dict[str, str]]:
    """
    Use Tesseract to extract text and try to parse measurement labels and numeric values.
    This is heuristic-based and best-effort.
    """
    im = Image.open(image_path).convert('L')
    im = ImageOps.autocontrast(im)
    im = im.filter(ImageFilter.MedianFilter(size=3))

    text = pytesseract.image_to_string(im)

    # Very simple regex to detect patterns like Chest: 98 cm or 98cm or Waist 82
    patterns = [r"(Chest|chest)[:\s]*([0-9]{2,3}(?:\.[0-9])?)\s*(cm)?",
                r"(Waist|waist)[:\s]*([0-9]{2,3}(?:\.[0-9])?)\s*(cm)?",
                r"(Hips|hips)[:\s]*([0-9]{2,3}(?:\.[0-9])?)\s*(cm)?",
                r"(Height|height)[:\s]*([0-9]{2,3}(?:\.[0-9])?)\s*(cm)?",
                r"([0-9]{2,3}(?:\.[0-9])?)\s*cm",
               ]

    results = []
    for pat in patterns:
        for m in re.finditer(pat, text):
            label = m.group(1) if m.groups() and len(m.groups())>=1 else 'value'
            val = m.group(2) if m.groups() and len(m.groups())>=2 else m.group(1)
            results.append({'label': label, 'value': val})

    # If nothing found, return raw text
    if not results:
        return [{'label': 'raw_text', 'value': text.strip()}]

    return results
