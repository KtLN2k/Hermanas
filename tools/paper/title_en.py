"""The English title picture: the same painting, with the line under the logo written in English.
    python3 tools/paper/title_en.py
"""
import os
import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../.."))
im = cv2.cvtColor(np.array(Image.open(OUT + "/art/ui/scene_title.webp").convert("RGB")), cv2.COLOR_RGB2BGR)
x0, y0, x1, y1 = 184, 236, 668, 284
box = im[y0:y1, x0:x1]
light = (cv2.cvtColor(box, cv2.COLOR_BGR2GRAY) > 74).astype(np.uint8) * 255
mask = np.zeros(im.shape[:2], np.uint8)
mask[y0:y1, x0:x1] = cv2.dilate(light, np.ones((9, 9), np.uint8))
clean = cv2.inpaint(im, mask, 7, cv2.INPAINT_TELEA)
soft = cv2.GaussianBlur(clean, (0, 0), 5)                      # brush the repaired sky smooth, keep a little grain
grain = np.random.default_rng(3).normal(0, 1.6, im.shape)
k = cv2.GaussianBlur(mask.astype(np.float32) / 255, (0, 0), 2)[..., None]
clean = np.clip(clean * (1 - k) + (soft + grain) * k, 0, 255).astype(np.uint8)
pic = Image.fromarray(cv2.cvtColor(clean, cv2.COLOR_BGR2RGB)).convert("RGBA")
text = "A Sisters’ Journey Through the World of Dreams"
size = 34
while ImageFont.truetype(OUT + "/fonts/NotoSans-Bold.ttf", size).getlength(text) > 474:
    size -= .5
font = ImageFont.truetype(OUT + "/fonts/NotoSans-Bold.ttf", size)
at = ((x0 + x1) / 2, 260)
shade = Image.new("RGBA", pic.size)
ImageDraw.Draw(shade).text((at[0], at[1] + 2), text, font=font, fill=(4, 10, 34, 230), anchor="mm", stroke_width=3, stroke_fill=(4, 10, 34, 230))
pic.alpha_composite(shade.filter(ImageFilter.GaussianBlur(2.2)))
ImageDraw.Draw(pic).text(at, text, font=font, fill=(255, 243, 214, 255), anchor="mm")
pic.convert("RGB").save(OUT + "/art/ui/scene_title_en.webp", quality=93)
