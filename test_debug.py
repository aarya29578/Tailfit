import requests

url = "http://127.0.0.1:8000/measure_two/debug_mask"
file_path = r"C:\Users\ASUS\OneDrive\Pictures\project\front.jpeg"

with open(file_path, "rb") as f:
    files = {"image": ("front.jpeg", f, "image/jpeg")}
    response = requests.post(url, files=files)

print(response.text)

# ---------------------------------------------
# README: How to run
# 1. Start FastAPI server:
#    uvicorn backend.main:app --reload
# 2. Run the test script:
#    python test_debug.py
#
# PowerShell one-liner for quick testing:
# python test_debug.py
