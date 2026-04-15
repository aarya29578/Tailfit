from PIL import Image, ImageDraw
import math

W, H = 400, 1100
img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
draw = ImageDraw.Draw(img)

WHITE = (255, 255, 255, 255)
LW = 6

cx = W // 2

s = H * 0.86 / 8.0
topY = H * 0.025

headR   = s * 0.55
headCy  = topY + headR
neckTopY  = headCy + headR
neckBotY  = neckTopY + s * 0.38
shoulderY = neckBotY + s * 0.05
armpitY   = shoulderY + s * 0.38
elbowY    = shoulderY + s * 1.50
wristY    = elbowY + s * 1.28
waistY    = shoulderY + s * 2.20
hipY      = waistY + s * 0.60
crotchY   = hipY + s * 0.46
kneeY     = crotchY + s * 1.78
ankleY    = kneeY + s * 1.82

neckW     = s * 0.22
shoulderW = s * 1.22
armpitW   = s * 1.12
elbowOutW = s * 1.54
elbowInW  = s * 1.17
wristOutW = s * 1.34
wristInW  = s * 1.00
waistW    = s * 0.78
hipW      = s * 0.98
crotchHW  = s * 0.16
legCx     = s * 0.36
legOutW   = s * 0.50
legInW    = s * 0.12


def pt(x, y):
    return (int(round(x)), int(round(y)))


def draw_bezier_stroke(points, steps=80, w=LW):
    """Render a Bezier curve through control points via de Casteljau."""
    def bezier(t):
        pts = list(points)
        while len(pts) > 1:
            pts = [((pts[i][0]*(1-t) + pts[i+1][0]*t),
                    (pts[i][1]*(1-t) + pts[i+1][1]*t))
                   for i in range(len(pts)-1)]
        return pts[0]
    prev = bezier(0)
    for i in range(1, steps + 1):
        cur = bezier(i / steps)
        draw.line([pt(*prev), pt(*cur)], fill=WHITE, width=w)
        prev = cur


# HEAD
bbox = [pt(cx - headR, headCy - headR), pt(cx + headR, headCy + headR)]
draw.ellipse(bbox, outline=WHITE, width=LW)

# NECK
draw.line([pt(cx - neckW, neckTopY), pt(cx - neckW, neckBotY)], fill=WHITE, width=LW)
draw.line([pt(cx + neckW, neckTopY), pt(cx + neckW, neckBotY)], fill=WHITE, width=LW)

# SHOULDER BAR
draw.line([pt(cx - shoulderW, shoulderY), pt(cx + shoulderW, shoulderY)], fill=WHITE, width=LW)

# LEFT ARM outer
draw_bezier_stroke([
    (cx - shoulderW, shoulderY),
    (cx - elbowOutW * 1.04, shoulderY + (elbowY - shoulderY) * 0.45),
    (cx - elbowOutW, elbowY),
    (cx - wristOutW, wristY),
])
# LEFT ARM inner
draw_bezier_stroke([
    (cx - armpitW, armpitY),
    (cx - elbowInW, elbowY),
    (cx - wristInW, wristY),
])
draw.line([pt(cx - wristOutW, wristY), pt(cx - wristInW, wristY)], fill=WHITE, width=LW)

# RIGHT ARM outer
draw_bezier_stroke([
    (cx + shoulderW, shoulderY),
    (cx + elbowOutW * 1.04, shoulderY + (elbowY - shoulderY) * 0.45),
    (cx + elbowOutW, elbowY),
    (cx + wristOutW, wristY),
])
# RIGHT ARM inner
draw_bezier_stroke([
    (cx + armpitW, armpitY),
    (cx + elbowInW, elbowY),
    (cx + wristInW, wristY),
])
draw.line([pt(cx + wristOutW, wristY), pt(cx + wristInW, wristY)], fill=WHITE, width=LW)

# LEFT TORSO (shoulder → armpit → S-curve waist → hip → crotch)
draw_bezier_stroke([
    (cx - neckW, neckBotY),
    (cx - shoulderW, shoulderY),
    (cx - armpitW, armpitY),
    (cx - waistW * 1.30, armpitY + (waistY - armpitY) * 0.38),
    (cx - waistW * 1.12, armpitY + (waistY - armpitY) * 0.72),
    (cx - waistW, waistY),
    (cx - waistW * 0.88, waistY + (hipY - waistY) * 0.48),
    (cx - hipW * 0.92, waistY + (hipY - waistY) * 0.80),
    (cx - hipW, hipY),
    (cx - legCx - crotchHW, crotchY),
], steps=140)

# RIGHT TORSO
draw_bezier_stroke([
    (cx + neckW, neckBotY),
    (cx + shoulderW, shoulderY),
    (cx + armpitW, armpitY),
    (cx + waistW * 1.30, armpitY + (waistY - armpitY) * 0.38),
    (cx + waistW * 1.12, armpitY + (waistY - armpitY) * 0.72),
    (cx + waistW, waistY),
    (cx + waistW * 0.88, waistY + (hipY - waistY) * 0.48),
    (cx + hipW * 0.92, waistY + (hipY - waistY) * 0.80),
    (cx + hipW, hipY),
    (cx + legCx + crotchHW, crotchY),
], steps=140)

# LEFT LEG outer
draw_bezier_stroke([
    (cx - hipW, hipY),
    (cx - legCx - legOutW * 1.12, hipY + (kneeY - hipY) * 0.50),
    (cx - legCx - legOutW, kneeY),
    (cx - legCx - legOutW + s * 0.06, ankleY),
])
# LEFT LEG inner
draw_bezier_stroke([
    (cx - legCx - crotchHW, crotchY),
    (cx - legCx - legInW * 1.5, crotchY + (kneeY - crotchY) * 0.35),
    (cx - legCx - legInW, kneeY),
    (cx - legCx - legInW, ankleY),
])
draw.line([pt(cx - legCx - legOutW + s*0.06, ankleY),
           pt(cx - legCx - legInW, ankleY)], fill=WHITE, width=LW)

# RIGHT LEG outer
draw_bezier_stroke([
    (cx + hipW, hipY),
    (cx + legCx + legOutW * 1.12, hipY + (kneeY - hipY) * 0.50),
    (cx + legCx + legOutW, kneeY),
    (cx + legCx + legOutW - s * 0.06, ankleY),
])
# RIGHT LEG inner
draw_bezier_stroke([
    (cx + legCx + crotchHW, crotchY),
    (cx + legCx + legInW * 1.5, crotchY + (kneeY - crotchY) * 0.35),
    (cx + legCx + legInW, kneeY),
    (cx + legCx + legInW, ankleY),
])
draw.line([pt(cx + legCx + legOutW - s*0.06, ankleY),
           pt(cx + legCx + legInW, ankleY)], fill=WHITE, width=LW)

out = "D:/tailfit2/tailfit/tailrfit_app/assets/human_exact.png"
img.save(out, "PNG")
print(f"Saved {out}  size={W}x{H}")
