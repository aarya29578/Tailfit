from reportlab.lib.pagesizes import A4
from reportlab.pdfgen import canvas
from reportlab.lib.units import mm
from datetime import datetime
import os


def generate_measurement_pdf(output_path: str, measurements: dict, image_path: str = None, logo_path: str = None):
    """Generate a simple PDF report with measurements and optional image."""
    c = canvas.Canvas(output_path, pagesize=A4)
    width, height = A4

    # Header
    c.setFont("Helvetica-Bold", 18)
    c.drawString(20*mm, height - 20*mm, "TailFit — Measurement Report")
    c.setFont("Helvetica", 10)
    c.drawString(20*mm, height - 25*mm, f"Generated: {datetime.utcnow().isoformat()} UTC")

    y = height - 40*mm

    # Insert image if provided
    if image_path and os.path.exists(image_path):
        try:
            c.drawImage(image_path, 20*mm, y - 80*mm, width=60*mm, height=80*mm, preserveAspectRatio=True)
        except Exception:
            pass

    # Measurements table
    y -= 10*mm
    c.setFont("Helvetica-Bold", 12)
    c.drawString(90*mm, y, "Measurements")
    y -= 6*mm
    c.setFont("Helvetica", 10)
    for k, v in measurements.items():
        c.drawString(90*mm, y, f"{k}: {v}")
        y -= 6*mm

    c.showPage()
    c.save()
    return output_path
