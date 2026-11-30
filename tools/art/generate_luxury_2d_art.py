import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
TILES_DIR = os.path.abspath(os.path.join(SCRIPT_DIR, "..", "..", "assets", "tiles"))
PAWNS_DIR = os.path.abspath(os.path.join(SCRIPT_DIR, "..", "..", "assets", "pawns"))

HI = 1024
OUT = 512

GOLD_BRIGHT = (255, 240, 168, 255)
GOLD_MID = (212, 175, 55, 255)
GOLD_DEEP = (132, 92, 22, 255)
EMERALD_BG = (10, 34, 21, 255)
EMERALD_DARK = (7, 20, 13, 255)
CREAM_HI = (248, 238, 206, 255)
CREAM_SOFT = (224, 212, 176, 255)


def make_sky_gradient(top_rgb, mid_rgb, bot_rgb, glow_center=(0.5, 0.42), glow_rgb=None, glow_strength=0.45):
	y = np.linspace(0.0, 1.0, HI, dtype=np.float32)[:, None]
	x = np.linspace(0.0, 1.0, HI, dtype=np.float32)[None, :]
	t1 = np.clip(y * 1.85, 0.0, 1.0)
	t2 = np.clip((y - 0.45) / 0.55, 0.0, 1.0)
	arr = np.zeros((HI, HI, 4), dtype=np.float32)
	for c in range(3):
		upper = top_rgb[c] * (1.0 - t1) + mid_rgb[c] * t1
		arr[:, :, c] = upper * (1.0 - t2) + bot_rgb[c] * t2
	if glow_rgb is not None:
		dx = x - glow_center[0]
		dy = (y - glow_center[1]) * 1.08
		dist = np.sqrt(dx * dx + dy * dy)
		halo = np.exp(-dist * dist * 8.5) * glow_strength
		for c in range(3):
			arr[:, :, c] = np.clip(arr[:, :, c] + glow_rgb[c] * halo, 0, 255)
	arr[:, :, 3] = 255.0
	return Image.fromarray(arr.astype(np.uint8), "RGBA")


def add_sun_or_moon(img, cx, cy, r, core_rgb=(255, 246, 205), halo_rgb=(255, 200, 110)):
	overlay = Image.new("RGBA", (HI, HI), (0, 0, 0, 0))
	d = ImageDraw.Draw(overlay)
	for mult, alpha in [(2.9, 32), (2.1, 55), (1.45, 95)]:
		rr = int(r * mult)
		d.ellipse((cx - rr, cy - rr, cx + rr, cy + rr), fill=halo_rgb + (alpha,))
	d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=core_rgb + (248,))
	return Image.alpha_composite(img, overlay.filter(ImageFilter.GaussianBlur(2)))


def draw_hills_layer(img, base_y, amp, freq, phase, color_rgba, pine_silhouettes=False, seed=7):
	xs = np.arange(HI, dtype=np.float32) / HI
	ys = base_y - amp * (
		0.55 * np.sin(xs * freq * math.pi * 2.0 + phase)
		+ 0.30 * np.cos(xs * (freq * 2.3) * math.pi * 2.0 + phase * 1.4)
		+ 0.15 * np.sin(xs * (freq * 4.1) * math.pi * 2.0 - phase)
	)
	pts = [(0, HI)] + [(int(i), int(ys[i])) for i in range(0, HI, 4)] + [(HI - 1, int(ys[-1])), (HI, HI)]
	layer = Image.new("RGBA", (HI, HI), (0, 0, 0, 0))
	d = ImageDraw.Draw(layer)
	d.polygon(pts, fill=color_rgba)
	if pine_silhouettes:
		rng = np.random.default_rng(seed)
		for px in range(70, HI - 70, 52):
			if rng.random() < 0.62:
				py = int(ys[px]) + 8
				th = int(rng.integers(48, 92))
				draw_araucaria(d, px + int(rng.integers(-12, 12)), py, th, color_rgba)
	return Image.alpha_composite(img, layer)


def draw_araucaria(d, x, base_y, h, color):
	top_y = base_y - h
	d.rectangle((x - 5, top_y + int(h * 0.25), x + 5, base_y + 6), fill=color)
	# Signature candelabra tiers of Rio Grande do Sul Araucaria
	w_top = int(h * 0.56)
	d.chord((x - w_top, top_y - int(h * 0.16), x + w_top, top_y + int(h * 0.28)), 175, 5, fill=color)
	w_mid = int(h * 0.42)
	d.chord((x - w_mid, top_y + int(h * 0.12), x + w_mid, top_y + int(h * 0.44)), 175, 5, fill=color)


def add_water_reflection(img, horizon_y, water_top_rgb, water_bot_rgb, glint_rgb=(255, 224, 148), seed=3):
	arr = np.array(img, dtype=np.float32)
	y_idx = np.arange(horizon_y, HI, dtype=np.float32)[:, None]
	t = (y_idx - horizon_y) / max(1.0, float(HI - horizon_y))
	h_slice = HI - horizon_y
	w_arr = np.zeros((h_slice, HI, 4), dtype=np.float32)
	for c in range(3):
		w_arr[:, :, c] = water_top_rgb[c] * (1.0 - t) + water_bot_rgb[c] * t
	w_arr[:, :, 3] = 255.0
	arr[horizon_y:, :, :] = w_arr
	res = Image.fromarray(arr.astype(np.uint8), "RGBA")
	ov = Image.new("RGBA", (HI, HI), (0, 0, 0, 0))
	d = ImageDraw.Draw(ov)
	rng = np.random.default_rng(seed)
	for row in range(horizon_y + 12, HI - 40, 16):
		depth = (row - horizon_y) / max(1.0, HI - horizon_y)
		span = int(60 + depth * 220 + rng.integers(-25, 35))
		cx = HI // 2 + int(rng.integers(-65, 65))
		a = int(125 - depth * 75)
		d.rounded_rectangle((cx - span, row, cx + span, row + 6), radius=3, fill=glint_rgb + (max(18, a),))
	return Image.alpha_composite(res, ov)


def add_clouds(img, y_min=90, y_max=340, count=5, color=(255, 232, 198, 52), seed=11):
	ov = Image.new("RGBA", (HI, HI), (0, 0, 0, 0))
	d = ImageDraw.Draw(ov)
	rng = np.random.default_rng(seed)
	for _ in range(count):
		cx = int(rng.integers(140, HI - 140))
		cy = int(rng.integers(y_min, y_max))
		for k in range(3):
			rx = int(rng.integers(75, 160))
			ry = int(rng.integers(24, 48))
			ox = cx + (k - 1) * 65
			oy = cy + (abs(k - 1) * 12)
			d.ellipse((ox - rx, oy - ry, ox + rx, oy + ry), fill=color)
	return Image.alpha_composite(img, ov.filter(ImageFilter.GaussianBlur(8)))


def apply_luxury_tile_frame(img, accent_rgb=None):
	"""Apply deep beveled emerald + brushed metallic gold frame matching magnata_emblem.png."""
	ov = Image.new("RGBA", (HI, HI), (0, 0, 0, 0))
	d = ImageDraw.Draw(ov)
	pad = 28
	# Subtle top/bottom atmospheric vignette
	for b in range(0, 72, 4):
		alpha = int(105 * (1.0 - b / 72.0))
		d.rectangle((0, b, HI, b + 4), fill=(7, 18, 12, alpha))
		d.rectangle((0, HI - b - 4, HI, HI - b), fill=(7, 18, 12, alpha))

	# Outer dark forest border
	d.rounded_rectangle((8, 8, HI - 8, HI - 8), radius=46, outline=EMERALD_DARK, width=24)
	# Metallic gold triple-bevel frame
	d.rounded_rectangle((pad, pad, HI - pad, HI - pad), radius=38, outline=GOLD_DEEP, width=22)
	d.rounded_rectangle((pad + 4, pad + 4, HI - pad - 4, HI - pad - 4), radius=34, outline=GOLD_MID, width=12)
	d.rounded_rectangle((pad + 8, pad + 8, HI - pad - 8, HI - pad - 8), radius=30, outline=GOLD_BRIGHT, width=5)

	inner = pad + 26
	if accent_rgb is not None:
		d.rounded_rectangle((inner, inner, HI - inner, HI - inner), radius=24, outline=accent_rgb + (180,), width=6)

	# Corner heraldic diamond rivets
	for cx, cy in [(pad + 34, pad + 34), (HI - pad - 34, pad + 34), (pad + 34, HI - pad - 34), (HI - pad - 34, HI - pad - 34)]:
		pts = [(cx, cy - 16), (cx + 16, cy), (cx, cy + 16), (cx - 16, cy)]
		d.polygon(pts, fill=GOLD_BRIGHT, outline=GOLD_DEEP)
	return Image.alpha_composite(img, ov)


def save_512(img, path):
	out = img.resize((OUT, OUT), Image.Resampling.LANCZOS)
	os.makedirs(os.path.dirname(path), exist_ok=True)
	out.save(path, "PNG", optimize=True)


# ---------------------------------------------------------
# HERO PAWN MEDALLIONS (6 x 512x512)
# ---------------------------------------------------------
def pawn_backdrop(accent_rgb):
	arr = np.zeros((HI, HI, 4), dtype=np.float32)
	y = np.linspace(-1.0, 1.0, HI, dtype=np.float32)[:, None]
	x = np.linspace(-1.0, 1.0, HI, dtype=np.float32)[None, :]
	r = np.sqrt(x * x + y * y)
	glow = np.exp(-r * r * 3.2)
	for c in range(3):
		base = EMERALD_BG[c] * (1.0 - glow * 0.45) + (accent_rgb[c] * 0.65 + 75.0) * (glow * 0.45)
		arr[:, :, c] = np.clip(base, 0, 255)
	arr[:, :, 3] = 255.0
	img = Image.fromarray(arr.astype(np.uint8), "RGBA")
	d = ImageDraw.Draw(img)
	cx = cy = HI // 2
	# Double beveled gold heraldic medallion rings
	d.ellipse((34, 34, HI - 34, HI - 34), outline=GOLD_DEEP, width=32)
	d.ellipse((42, 42, HI - 42, HI - 42), outline=GOLD_MID, width=18)
	d.ellipse((50, 50, HI - 50, HI - 50), outline=GOLD_BRIGHT, width=6)
	d.ellipse((86, 86, HI - 86, HI - 86), outline=(212, 175, 55, 110), width=4)
	for k in range(8):
		ang = k * math.pi / 4.0
		rx = int(cx + 462 * math.cos(ang))
		ry = int(cy + 462 * math.sin(ang))
		d.ellipse((rx - 14, ry - 14, rx + 14, ry + 14), fill=GOLD_BRIGHT, outline=GOLD_DEEP, width=4)
	return img


def draw_pawn_cuia():
	img = pawn_backdrop((34, 150, 92))
	d = ImageDraw.Draw(img)
	cx = HI // 2
	# Shadow base pedestal
	d.polygon([(cx - 115, 780), (cx + 115, 780), (cx + 150, 825), (cx - 150, 825)], fill=GOLD_DEEP, outline=GOLD_MID)
	# Stem and gourd bowl
	d.polygon([(cx - 88, 700), (cx + 88, 700), (cx + 118, 780), (cx - 118, 780)], fill=(122, 68, 28, 255), outline=GOLD_MID)
	d.ellipse((cx - 210, 390, cx + 210, 735), fill=(142, 76, 30, 255), outline=GOLD_BRIGHT, width=8)
	# Carved gold filigree belly band
	d.arc((cx - 202, 470, cx + 202, 660), 10, 170, fill=GOLD_MID, width=12)
	# Erva-mate green top mound
	d.chord((cx - 165, 315, cx + 165, 455), 180, 360, fill=(44, 138, 52, 255))
	# Silver bocal lip
	d.rounded_rectangle((cx - 180, 378, cx + 180, 422), radius=20, fill=(215, 224, 232, 255), outline=GOLD_BRIGHT, width=5)
	# Angled silver bomba with gold cooling stone
	d.line([(cx + 55, 385), (cx + 215, 190)], fill=(228, 236, 244, 255), width=26)
	d.line([(cx + 55, 385), (cx + 215, 190)], fill=(145, 156, 168, 255), width=6)
	d.ellipse((cx + 112, 260, cx + 164, 312), fill=GOLD_BRIGHT, outline=GOLD_DEEP, width=5)
	d.ellipse((cx + 195, 170, cx + 240, 212), fill=(235, 242, 248, 255))
	save_512(img, os.path.join(PAWNS_DIR, "cuia.png"))


def draw_pawn_chapeu():
	img = pawn_backdrop((52, 132, 196))
	d = ImageDraw.Draw(img)
	cx = HI // 2
	# Swept shadow under brim
	d.ellipse((150, 560, HI - 150, 680), fill=(5, 14, 9, 130))
	# Swooped brim
	brim_pts = [
		(138, 495), (210, 558), (360, 595), (512, 608), (664, 595), (814, 558), (886, 495),
		(825, 595), (675, 650), (512, 665), (349, 650), (199, 595),
	]
	d.polygon(brim_pts, fill=(44, 62, 82, 255), outline=GOLD_BRIGHT)
	# Pinched gaucho crown
	crown_pts = [(305, 555), (342, 315), (425, 268), (512, 294), (599, 268), (682, 315), (719, 555)]
	d.polygon(crown_pts, fill=(56, 78, 102, 255), outline=GOLD_MID)
	# Braided leather cord & gleaming gold buckle
	d.rounded_rectangle((310, 498, 714, 548), radius=14, fill=(104, 54, 24, 255), outline=GOLD_MID, width=4)
	d.rounded_rectangle((464, 484, 560, 562), radius=12, fill=GOLD_BRIGHT, outline=GOLD_DEEP, width=8)
	d.rounded_rectangle((486, 504, 538, 542), radius=6, fill=(104, 54, 24, 255))
	save_512(img, os.path.join(PAWNS_DIR, "chapeu.png"))


def draw_pawn_cavalo():
	img = pawn_backdrop((196, 76, 48))
	d = ImageDraw.Draw(img)
	cx = HI // 2
	# Gold pedestal bar
	d.rounded_rectangle((310, 745, 714, 805), radius=16, fill=GOLD_MID, outline=GOLD_BRIGHT, width=6)
	# Heraldic stallion head & flowing mane facing right-forward
	horse_pts = [
		(340, 745), (365, 575), (340, 415), (415, 265), (505, 195),
		(548, 252), (590, 212), (620, 268), (685, 345), (758, 438),
		(735, 495), (655, 478), (590, 515), (630, 625), (645, 745),
	]
	d.polygon(horse_pts, fill=(214, 152, 74, 255), outline=GOLD_BRIGHT)
	# Sculpted dark mane waves
	mane_pts = [(338, 410), (288, 470), (322, 515), (275, 585), (328, 635), (298, 705), (370, 720), (392, 340)]
	d.polygon(mane_pts, fill=(58, 30, 14, 255), outline=GOLD_MID)
	# Eye & gold bridle ring
	d.ellipse((556, 326, 584, 354), fill=EMERALD_DARK, outline=GOLD_BRIGHT, width=4)
	d.line([(590, 478), (695, 408)], fill=GOLD_BRIGHT, width=10)
	d.ellipse((574, 464, 616, 506), outline=GOLD_BRIGHT, width=9)
	save_512(img, os.path.join(PAWNS_DIR, "cavalo.png"))


def draw_pawn_espeto():
	img = pawn_backdrop((212, 134, 34))
	d = ImageDraw.Draw(img)
	# Diagonal glowing embers base
	for ex, ey, er in [(340, 760, 24), (445, 785, 30), (565, 775, 26), (675, 755, 22)]:
		d.ellipse((ex - er, ey - er, ex + er, ey + er), fill=(255, 112, 38, 175))
	# Hardwood handle + gold bolster
	d.polygon([(462, 650), (562, 650), (546, 808), (478, 808)], fill=(120, 62, 24, 255), outline=GOLD_MID)
	d.rounded_rectangle((420, 610, 604, 652), radius=12, fill=GOLD_BRIGHT, outline=GOLD_DEEP, width=6)
	# Upright steel skewer blade
	d.polygon([(492, 610), (532, 610), (524, 215), (512, 165), (500, 215)], fill=(218, 226, 236, 255), outline=(145, 156, 170, 255))
	# Marbled rib roast cut pierced onto skewer
	d.rounded_rectangle((335, 340, 688, 535), radius=52, fill=(142, 52, 34, 255), outline=GOLD_MID, width=7)
	d.arc((355, 355, 668, 435), 185, 355, fill=(240, 210, 152, 255), width=22)
	d.rounded_rectangle((496, 320, 528, 345), radius=6, fill=(224, 232, 242, 255))
	save_512(img, os.path.join(PAWNS_DIR, "espeto.png"))


def draw_pawn_facao():
	img = pawn_backdrop((162, 62, 148))
	d = ImageDraw.Draw(img)
	# Sweeping diagonal Damascus facão blade
	blade_pts = [(335, 615), (382, 660), (775, 285), (812, 188), (702, 238)]
	d.polygon(blade_pts, fill=(226, 234, 242, 255), outline=(130, 142, 158, 255))
	d.line([(365, 632), (765, 240)], fill=GOLD_BRIGHT, width=6)
	# Ornate S-crossguard in gold
	d.polygon([(275, 565), (415, 705), (448, 672), (308, 532)], fill=GOLD_BRIGHT, outline=GOLD_DEEP)
	# Dark horn handle with gold rings
	d.polygon([(220, 740), (268, 788), (370, 685), (322, 637)], fill=(48, 34, 26, 255), outline=GOLD_MID)
	d.ellipse((195, 745, 258, 808), fill=GOLD_MID, outline=GOLD_BRIGHT, width=6)
	save_512(img, os.path.join(PAWNS_DIR, "facao.png"))


def draw_pawn_quero_quero():
	img = pawn_backdrop((46, 178, 158))
	d = ImageDraw.Draw(img)
	# Proud Southern Lapwing profile on emerald tuft
	d.rounded_rectangle((310, 735, 714, 785), radius=20, fill=GOLD_DEEP, outline=GOLD_BRIGHT, width=5)
	# Crimson legs
	d.line([(465, 615), (455, 735)], fill=(218, 56, 52, 255), width=16)
	d.line([(548, 615), (562, 735)], fill=(218, 56, 52, 255), width=16)
	# Slate wings & creamy breast
	d.ellipse((325, 420, 685, 640), fill=(116, 132, 142, 255), outline=GOLD_MID, width=6)
	d.chord((365, 435, 675, 635), 25, 165, fill=CREAM_HI)
	# Tail & neck + head
	d.polygon([(235, 470), (355, 515), (370, 565), (210, 525)], fill=(28, 36, 40, 255), outline=GOLD_MID)
	d.ellipse((460, 255, 622, 412), fill=(128, 142, 150, 255), outline=GOLD_BRIGHT, width=6)
	# White face patch & dark chest sash
	d.polygon([(475, 425), (605, 425), (625, 495), (495, 495)], fill=(24, 30, 32, 255))
	# Crimson beak & iconic swept dark crest feathers
	d.polygon([(605, 315), (758, 345), (605, 362)], fill=(224, 58, 52, 255), outline=GOLD_BRIGHT)
	d.polygon([(495, 285), (320, 200), (475, 315)], fill=(22, 28, 32, 255), outline=GOLD_MID)
	d.ellipse((556, 308, 588, 340), fill=(224, 58, 52, 255), outline=CREAM_HI, width=4)
	save_512(img, os.path.join(PAWNS_DIR, "quero_quero.png"))


# ---------------------------------------------------------
# 35 TILE ILLUSTRATIONS (35 x 512x512)
# ---------------------------------------------------------
def draw_galpao_central():
	img = make_sky_gradient((16, 46, 32), (82, 92, 52), (218, 148, 66), glow_center=(0.50, 0.42), glow_rgb=(255, 224, 135), glow_strength=0.55)
	img = add_sun_or_moon(img, 512, 390, 95)
	img = draw_hills_layer(img, 695, 65, 1.3, 0.4, (28, 56, 36, 255), pine_silhouettes=True, seed=1)
	d = ImageDraw.Draw(img)
	# Ground terrace
	d.rectangle((0, 710, HI, HI), fill=(24, 42, 28, 255))
	# Ornate wooden estância portico
	d.polygon([(215, 375), (512, 205), (809, 375), (765, 395), (512, 248), (259, 395)], fill=(176, 66, 32, 255), outline=GOLD_BRIGHT)
	d.rectangle((295, 385, 345, 715), fill=(98, 54, 24, 255), outline=GOLD_MID, width=4)
	d.rectangle((679, 385, 729, 715), fill=(98, 54, 24, 255), outline=GOLD_MID, width=4)
	d.rectangle((275, 365, 749, 412), fill=(112, 62, 28, 255), outline=GOLD_BRIGHT, width=4)
	# Warm hanging lantern
	d.line([(512, 412), (512, 468)], fill=GOLD_MID, width=8)
	d.ellipse((474, 465, 550, 545), fill=(255, 230, 128, 245), outline=GOLD_BRIGHT, width=6)

	# IMPORTANT FIX: Prominent brushed-gold arrow pointing LEFT (<- clockwise start!)
	arrow_pts = [
		(235, 815), (435, 705), (435, 768), (775, 768),
		(775, 862), (435, 862), (435, 925),
	]
	d.polygon(arrow_pts, fill=GOLD_BRIGHT, outline=GOLD_DEEP)
	d.line(arrow_pts + [arrow_pts[0]], fill=GOLD_DEEP, width=8)
	img = apply_luxury_tile_frame(img, (212, 175, 55))
	save_512(img, os.path.join(TILES_DIR, "tile_galpao_central.png"))


def draw_feriadao_20_setembro():
	img = make_sky_gradient((14, 42, 34), (48, 98, 68), (222, 168, 72), glow_center=(0.68, 0.32), glow_rgb=(255, 224, 130), glow_strength=0.45)
	img = add_sun_or_moon(img, 705, 305, 82)
	img = draw_hills_layer(img, 760, 55, 1.2, 0.8, (20, 48, 30, 255), pine_silhouettes=True, seed=2)
	d = ImageDraw.Draw(img)
	# Monument granite & bronze pedestal
	d.rectangle((190, 825, 430, 910), fill=(72, 82, 76, 255), outline=GOLD_MID, width=5)
	d.rectangle((235, 755, 385, 825), fill=GOLD_MID, outline=GOLD_BRIGHT, width=4)
	# Flagpole
	d.rectangle((298, 175, 322, 755), fill=(214, 222, 230, 255), outline=GOLD_DEEP, width=3)
	d.ellipse((282, 138, 338, 192), fill=GOLD_BRIGHT, outline=GOLD_DEEP, width=5)

	# IMPORTANT FIX: Crisp DIAGONAL RS tricolor flag!
	fx0, fy0, fx1, fy1 = 324, 200, 848, 540
	d.rectangle((fx0, fy0, fx1, fy1), fill=(198, 24, 34, 255), outline=GOLD_BRIGHT, width=6)
	# Top-left Green triangle & Bottom-right Yellow triangle matching RS flag
	d.polygon([(fx0, fy0), (fx0 + 365, fy0), (fx0, fy0 + 255)], fill=(12, 118, 52, 255))
	d.polygon([(fx1, fy1), (fx1 - 365, fy1), (fx1, fy1 - 255)], fill=(246, 196, 26, 255))
	# Central RS Coat-of-Arms medallion
	mx, my = (fx0 + fx1) // 2, (fy0 + fy1) // 2
	d.ellipse((mx - 44, my - 56, mx + 44, my + 56), fill=(250, 244, 226, 255), outline=GOLD_DEEP, width=6)
	d.ellipse((mx - 22, my - 30, mx + 22, my + 30), fill=(16, 110, 56, 255))
	img = apply_luxury_tile_frame(img, (212, 175, 55))
	save_512(img, os.path.join(TILES_DIR, "tile_feriadao_20_setembro.png"))


def draw_xadrez():
	img = make_sky_gradient((16, 20, 26), (34, 42, 50), (14, 18, 22), glow_center=(0.25, 0.30), glow_rgb=(255, 190, 96), glow_strength=0.35)
	d = ImageDraw.Draw(img)
	# Heavy stone arch cell frame
	d.rectangle((140, 160, 884, 880), fill=(48, 54, 58, 255), outline=GOLD_DEEP, width=6)
	d.rounded_rectangle((220, 225, 804, 845), radius=240, fill=(14, 18, 22, 255), outline=(92, 98, 102, 255), width=14)
	# Iron cell bars
	for bx in range(280, 760, 92):
		d.rectangle((bx - 12, 235, bx + 12, 845), fill=(142, 152, 162, 255), outline=(42, 46, 52, 255), width=4)
	d.rectangle((220, 480, 804, 516), fill=(116, 124, 134, 255), outline=GOLD_MID, width=3)
	# Heavy brass lock centerpiece
	d.arc((448, 360, 576, 510), 180, 360, fill=GOLD_BRIGHT, width=22)
	d.rounded_rectangle((420, 455, 604, 625), radius=26, fill=GOLD_MID, outline=GOLD_BRIGHT, width=8)
	d.ellipse((492, 506, 532, 546), fill=EMERALD_DARK)
	d.polygon([(504, 535), (520, 535), (528, 586), (496, 586)], fill=EMERALD_DARK)
	img = apply_luxury_tile_frame(img, (218, 148, 66))
	save_512(img, os.path.join(TILES_DIR, "tile_xadrez.png"))


def draw_va_para_xadrez():
	img = make_sky_gradient((38, 14, 18), (82, 24, 30), (20, 12, 16), glow_center=(0.50, 0.35), glow_rgb=(255, 76, 66), glow_strength=0.60)
	d = ImageDraw.Draw(img)
	# Siren beacon dome & sweeping warning beams
	d.polygon([(512, 310), (140, 120), (140, 480)], fill=(255, 92, 74, 80))
	d.polygon([(512, 310), (884, 120), (884, 480)], fill=(255, 92, 74, 80))
	d.rounded_rectangle((392, 345, 632, 425), radius=14, fill=(64, 70, 78, 255), outline=GOLD_MID, width=6)
	d.chord((422, 200, 602, 380), 180, 360, fill=(235, 48, 52, 255), outline=(255, 198, 152, 255), width=6)
	# Handcuff / iron bar emblem pointing right-down
	d.ellipse((280, 515, 465, 700), outline=(218, 226, 234, 255), width=28)
	d.ellipse((559, 555, 744, 740), outline=(218, 226, 234, 255), width=28)
	d.line([(455, 605), (568, 645)], fill=GOLD_BRIGHT, width=18)
	img = apply_luxury_tile_frame(img, (230, 58, 70))
	save_512(img, os.path.join(TILES_DIR, "tile_va_para_xadrez.png"))


def draw_sorte_ou_azar():
	img = make_sky_gradient((10, 42, 26), (18, 68, 42), (8, 28, 18), glow_center=(0.50, 0.50), glow_rgb=(255, 218, 118), glow_strength=0.38)
	d = ImageDraw.Draw(img)
	# Subtle diamond felt pattern lines
	for k in range(-6, 7):
		d.line([(512 + k * 120, 80), (512 + k * 120 - 380, 940)], fill=(255, 224, 130, 26), width=4)
	# Back parchment card
	d.rounded_rectangle((220, 225, 575, 725), radius=28, fill=CREAM_HI, outline=GOLD_MID, width=10)
	d.rounded_rectangle((250, 255, 545, 695), radius=18, outline=GOLD_DEEP, width=4)
	# Front emerald & gold luck card
	d.rounded_rectangle((435, 280, 805, 795), radius=28, fill=(14, 52, 32, 255), outline=GOLD_BRIGHT, width=12)
	d.rounded_rectangle((465, 310, 775, 765), radius=18, outline=GOLD_MID, width=5)
	# Gold horseshoe emblem inside front card
	d.arc((525, 425, 715, 635), 140, 40, fill=GOLD_BRIGHT, width=32)
	# Sparkle stars
	for sx, sy, sr in [(395, 460, 44), (620, 535, 34), (745, 215, 30), (265, 815, 26)]:
		pts = [(sx, sy - sr), (sx + sr // 3, sy - sr // 3), (sx + sr, sy), (sx + sr // 3, sy + sr // 3),
			   (sx, sy + sr), (sx - sr // 3, sy + sr // 3), (sx - sr, sy), (sx - sr // 3, sy - sr // 3)]
		d.polygon(pts, fill=GOLD_BRIGHT, outline=GOLD_DEEP)
	img = apply_luxury_tile_frame(img, (212, 175, 55))
	save_512(img, os.path.join(TILES_DIR, "tile_sorte_ou_azar.png"))


def draw_imposto_erva_mate():
	img = make_sky_gradient((24, 48, 30), (62, 102, 56), (138, 128, 72), glow_center=(0.50, 0.36), glow_rgb=(245, 208, 112), glow_strength=0.40)
	d = ImageDraw.Draw(img)
	d.rectangle((0, 745, HI, HI), fill=(66, 40, 20, 255))
	# Golden balance scale
	d.rectangle((488, 255, 536, 755), fill=GOLD_MID, outline=GOLD_BRIGHT, width=4)
	d.polygon([(360, 755), (664, 755), (630, 825), (394, 825)], fill=GOLD_DEEP, outline=GOLD_BRIGHT)
	d.rectangle((225, 295, 799, 328), fill=GOLD_BRIGHT, outline=GOLD_DEEP, width=4)
	# Left bowl with green erva-mate sack
	d.line([(255, 328), (210, 545)], fill=GOLD_MID, width=6)
	d.line([(255, 328), (355, 545)], fill=GOLD_MID, width=6)
	d.ellipse((195, 455, 365, 575), fill=(46, 128, 52, 255), outline=GOLD_BRIGHT, width=5)
	d.chord((175, 525, 385, 625), 0, 180, fill=GOLD_MID, outline=GOLD_BRIGHT, width=5)
	# Right bowl with gleaming Pila gold coins
	d.line([(769, 328), (670, 545)], fill=GOLD_MID, width=6)
	d.line([(769, 328), (828, 545)], fill=GOLD_MID, width=6)
	for dy in [510, 478, 446]:
		d.ellipse((685, dy, 815, dy + 42), fill=GOLD_BRIGHT, outline=GOLD_DEEP, width=5)
	d.chord((645, 525, 855, 625), 0, 180, fill=GOLD_MID, outline=GOLD_BRIGHT, width=5)
	img = apply_luxury_tile_frame(img, (212, 175, 55))
	save_512(img, os.path.join(TILES_DIR, "tile_imposto_erva_mate.png"))


def draw_taxa_churrasco():
	img = make_sky_gradient((34, 14, 14), (96, 32, 22), (212, 92, 34), glow_center=(0.50, 0.68), glow_rgb=(255, 138, 48), glow_strength=0.58)
	d = ImageDraw.Draw(img)
	# Glowing coals bed
	d.rectangle((120, 680, 904, 880), fill=(52, 22, 16, 255), outline=GOLD_DEEP, width=6)
	for cx_e in range(180, 860, 72):
		d.ellipse((cx_e - 42, 705, cx_e + 42, 765), fill=(255, 118, 32, 220))
	# Grill grate bars
	for gx in range(170, 880, 68):
		d.rectangle((gx, 560, gx + 16, 685), fill=(88, 94, 100, 255))
	# Sizzling rib roast skewers on the grill
	d.rounded_rectangle((220, 395, 760, 555), radius=54, fill=(138, 48, 28, 255), outline=GOLD_MID, width=8)
	d.arc((245, 412, 735, 478), 185, 355, fill=(242, 212, 152, 255), width=22)
	d.line([(130, 475), (890, 475)], fill=(224, 232, 240, 255), width=16)
	# Treasury wax coin badge
	d.ellipse((680, 650, 845, 815), fill=GOLD_BRIGHT, outline=GOLD_DEEP, width=10)
	d.ellipse((705, 675, 820, 790), fill=(182, 32, 38, 255), outline=GOLD_MID, width=5)
	img = apply_luxury_tile_frame(img, (226, 98, 48))
	save_512(img, os.path.join(TILES_DIR, "tile_taxa_churrasco.png"))


# ---------------------------------------------------------
# 6 COMPANIES
# ---------------------------------------------------------
def draw_comp_expresso_minuano():
	img = make_sky_gradient((16, 30, 48), (62, 48, 72), (206, 134, 68), glow_center=(0.24, 0.36), glow_rgb=(255, 220, 128), glow_strength=0.45)
	img = draw_hills_layer(img, 635, 65, 1.4, 0.3, (22, 42, 32, 255), pine_silhouettes=True, seed=10)
	d = ImageDraw.Draw(img)
	# Viaduct arch bridge
	d.rectangle((90, 665, 934, 880), fill=(68, 74, 72, 255), outline=GOLD_MID, width=4)
	for ax in [210, 445, 680]:
		d.chord((ax, 720, ax + 165, 920), 180, 360, fill=(14, 24, 20, 255))
	# Burgundy & gold steam-diesel locomotive facing left
	d.polygon([(195, 595), (275, 515), (765, 515), (795, 635), (175, 635)], fill=(142, 28, 42, 255), outline=GOLD_BRIGHT)
	d.rectangle((565, 395, 765, 525), fill=(156, 34, 48, 255), outline=GOLD_BRIGHT, width=5)
	d.rectangle((605, 425, 725, 485), fill=(255, 232, 138, 255))
	d.rectangle((310, 435, 365, 518), fill=(34, 38, 42, 255), outline=GOLD_MID, width=4)
	# Headlamp beam & wheels
	d.polygon([(205, 550), (65, 465), (65, 645)], fill=(255, 238, 152, 88))
	for wx in [295, 405, 515, 645, 735]:
		d.ellipse((wx - 36, 615, wx + 36, 687), fill=(36, 40, 44, 255), outline=GOLD_BRIGHT, width=6)
	img = apply_luxury_tile_frame(img, (212, 175, 55))
	save_512(img, os.path.join(TILES_DIR, "comp_expresso_minuano.png"))


def draw_comp_usina_jacui():
	img = make_sky_gradient((14, 42, 62), (38, 108, 146), (138, 208, 224), glow_center=(0.50, 0.28), glow_rgb=(220, 246, 255), glow_strength=0.45)
	img = draw_hills_layer(img, 510, 75, 1.5, 0.5, (20, 62, 46, 255), pine_silhouettes=True, seed=12)
	d = ImageDraw.Draw(img)
	# Curved monumental concrete dam
	d.polygon([(140, 465), (884, 465), (930, 745), (94, 745)], fill=(192, 202, 210, 255), outline=GOLD_MID)
	# Spillway water chutes with glowing cyan whitewater
	for sx in [280, 455, 630]:
		d.rectangle((sx, 485, sx + 110, 765), fill=(76, 208, 246, 235), outline=(235, 250, 255, 255), width=4)
	# Gold crest road & turbine transformer towers
	d.rectangle((140, 445, 884, 478), fill=GOLD_MID, outline=GOLD_BRIGHT, width=4)
	img = add_water_reflection(img, 745, (28, 132, 168), (14, 52, 74), (210, 248, 255), seed=12)
	img = apply_luxury_tile_frame(img, (76, 208, 246))
	save_512(img, os.path.join(TILES_DIR, "comp_usina_jacui.png"))


def draw_comp_viacao_fandangueira():
	img = make_sky_gradient((18, 48, 52), (56, 132, 126), (234, 174, 92), glow_center=(0.72, 0.34), glow_rgb=(255, 225, 140), glow_strength=0.50)
	img = add_clouds(img, seed=15)
	img = draw_hills_layer(img, 610, 68, 1.4, 1.1, (28, 72, 48, 255), pine_silhouettes=True, seed=15)
	d = ImageDraw.Draw(img)
	# Scenic highway
	d.polygon([(90, 930), (390, 620), (634, 620), (934, 930)], fill=(48, 52, 58, 255), outline=GOLD_MID)
	d.line([(512, 620), (512, 930)], fill=GOLD_BRIGHT, width=10)
	# Retro-modern teal & cream coach
	d.rounded_rectangle((245, 455, 780, 695), radius=42, fill=(32, 138, 126, 255), outline=GOLD_BRIGHT, width=8)
	d.rounded_rectangle((265, 440, 760, 495), radius=24, fill=CREAM_HI, outline=GOLD_MID, width=5)
	d.rounded_rectangle((295, 508, 730, 588), radius=14, fill=(24, 56, 78, 255), outline=CREAM_SOFT, width=4)
	# Headlights
	d.ellipse((285, 620, 345, 668), fill=(255, 238, 152, 255), outline=GOLD_MID, width=4)
	d.ellipse((679, 620, 739, 668), fill=(255, 238, 152, 255), outline=GOLD_MID, width=4)
	img = apply_luxury_tile_frame(img, (42, 168, 148))
	save_512(img, os.path.join(TILES_DIR, "comp_viacao_fandangueira.png"))


def draw_comp_estaleiro_rio_grande():
	img = make_sky_gradient((14, 28, 56), (34, 72, 124), (218, 148, 78), glow_center=(0.68, 0.40), glow_rgb=(255, 206, 120), glow_strength=0.45)
	d = ImageDraw.Draw(img)
	# Port gantry cranes on left
	d.line([(205, 680), (205, 260), (465, 340)], fill=GOLD_MID, width=14)
	d.line([(205, 340), (385, 680)], fill=GOLD_DEEP, width=10)
	# Merchant cargo ship silhouette
	d.polygon([(215, 665), (845, 665), (895, 575), (245, 575)], fill=(24, 48, 86, 255), outline=GOLD_BRIGHT)
	d.rectangle((265, 558, 845, 582), fill=(208, 42, 48, 255))
	d.rectangle((315, 445, 485, 558), fill=CREAM_HI, outline=GOLD_MID, width=4)
	d.rectangle((345, 472, 455, 502), fill=(68, 178, 230, 255))
	d.rectangle((535, 495, 765, 558), fill=GOLD_MID, outline=GOLD_DEEP, width=4)
	d.rectangle((400, 365, 445, 445), fill=(208, 42, 48, 255), outline=GOLD_BRIGHT, width=4)
	img = add_water_reflection(img, 665, (24, 66, 112), (10, 28, 52), (255, 210, 128), seed=25)
	img = apply_luxury_tile_frame(img, (86, 152, 224))
	save_512(img, os.path.join(TILES_DIR, "comp_estaleiro_rio_grande.png"))


def draw_comp_cooperativa_agricola():
	img = make_sky_gradient((24, 58, 42), (76, 146, 86), (240, 204, 112), glow_center=(0.74, 0.34), glow_rgb=(255, 232, 146), glow_strength=0.45)
	img = draw_hills_layer(img, 680, 48, 1.1, 0.2, (164, 128, 42, 255), pine_silhouettes=False, seed=28)
	d = ImageDraw.Draw(img)
	d.rectangle((0, 710, HI, HI), fill=(116, 86, 28, 255))
	# Twin silver silos + cone roofs
	for sx, w, top in [(265, 165, 310), (445, 155, 345)]:
		d.rectangle((sx, top, sx + w, 725), fill=(208, 218, 226, 255), outline=GOLD_MID, width=5)
		d.polygon([(sx - 12, top), (sx + w // 2, top - 115), (sx + w + 12, top)], fill=(38, 116, 62, 255), outline=GOLD_BRIGHT)
	# Barn with gold gable trim
	d.rectangle((610, 505, 845, 725), fill=(166, 48, 38, 255), outline=GOLD_MID, width=5)
	d.polygon([(588, 505), (728, 395), (868, 505)], fill=(120, 32, 24, 255), outline=GOLD_BRIGHT)
	d.rectangle((690, 575, 765, 725), fill=CREAM_HI)
	img = apply_luxury_tile_frame(img, (82, 183, 136))
	save_512(img, os.path.join(TILES_DIR, "comp_cooperativa_agricola.png"))


def draw_comp_aeroporto():
	img = make_sky_gradient((14, 34, 64), (42, 98, 168), (222, 168, 108), glow_center=(0.35, 0.42), glow_rgb=(180, 235, 255), glow_strength=0.40)
	img = add_clouds(img, seed=35)
	d = ImageDraw.Draw(img)
	# Runway with perspective approach lights
	d.polygon([(90, 930), (360, 700), (664, 700), (934, 930)], fill=(34, 42, 52, 255))
	for ry in [740, 795, 860]:
		d.rectangle((496, ry, 528, ry + 26), fill=GOLD_BRIGHT)
	# Modern Airport Control Tower on left
	d.polygon([(285, 720), (325, 380), (395, 380), (435, 720)], fill=(214, 224, 234, 255), outline=GOLD_MID)
	d.polygon([(245, 295), (475, 295), (430, 380), (290, 380)], fill=(76, 212, 248, 255), outline=GOLD_BRIGHT)
	d.rounded_rectangle((235, 265, 485, 298), radius=10, fill=GOLD_MID, outline=GOLD_BRIGHT, width=5)
	d.line([(360, 185), (360, 265)], fill=CREAM_HI, width=10)
	d.ellipse((346, 168, 374, 196), fill=(255, 68, 56, 255))
	# Climbing jetliner silhouette
	d.polygon([(525, 395), (795, 265), (845, 285), (610, 415)], fill=CREAM_HI, outline=GOLD_MID)
	d.polygon([(635, 345), (565, 255), (695, 325)], fill=CREAM_SOFT)
	img = apply_luxury_tile_frame(img, (76, 201, 240))
	save_512(img, os.path.join(TILES_DIR, "comp_aeroporto_salgado_filho.png"))


# ---------------------------------------------------------
# 22 PROPERTIES (Group-Harmonious Bespoke Landmarks)
# ---------------------------------------------------------
def prop_canvas(group_rgb, top_rgb, mid_rgb, bot_rgb, sun_xy=(512, 340), horizon_y=640, pine=True, seed=40):
	img = make_sky_gradient(top_rgb, mid_rgb, bot_rgb, glow_center=(sun_xy[0] / HI, sun_xy[1] / HI), glow_rgb=(255, 224, 148), glow_strength=0.48)
	img = add_sun_or_moon(img, sun_xy[0], sun_xy[1], 78)
	img = add_clouds(img, seed=seed)
	img = draw_hills_layer(img, horizon_y, 58, 1.3, seed * 0.25, (int(group_rgb[0] * 0.28 + 12), int(group_rgb[1] * 0.34 + 24), int(group_rgb[2] * 0.28 + 16), 255), pine_silhouettes=pine, seed=seed)
	return img


def finish_prop(img, accent_rgb, filename):
	img = apply_luxury_tile_frame(img, accent_rgb)
	save_512(img, os.path.join(TILES_DIR, f"{filename}.png"))


def draw_properties():
	# MARROM (#8B4513)
	m_rgb = (176, 108, 58)
	img = prop_canvas(m_rgb, (38, 22, 16), (112, 62, 36), (222, 152, 82), (512, 300), 660, False, 1)
	d = ImageDraw.Draw(img)
	d.rectangle((0, 680, HI, HI), fill=(62, 46, 36, 255))
	d.polygon([(140, 685), (275, 365), (420, 415), (420, 685)], fill=(128, 72, 42, 255), outline=GOLD_MID)
	d.polygon([(884, 685), (749, 345), (595, 415), (595, 685)], fill=(112, 62, 36, 255), outline=GOLD_MID)
	d.ellipse((455, 610, 569, 735), fill=(154, 88, 38, 255), outline=GOLD_BRIGHT, width=6)
	d.line([(535, 610), (595, 510)], fill=(224, 232, 240, 255), width=12)
	finish_prop(img, m_rgb, "prop_beco_do_chimarrao")

	img = prop_canvas(m_rgb, (42, 28, 20), (124, 72, 42), (218, 158, 94), (700, 290), 660, False, 3)
	d = ImageDraw.Draw(img)
	d.rectangle((0, 695, HI, HI), fill=(54, 42, 28, 255))
	d.rectangle((235, 425, 789, 705), fill=(156, 98, 54, 255), outline=GOLD_MID, width=6)
	d.polygon([(195, 425), (512, 255), (829, 425)], fill=(138, 46, 28, 255), outline=GOLD_BRIGHT)
	d.rounded_rectangle((432, 515, 592, 705), radius=14, fill=(255, 224, 134, 255), outline=GOLD_DEEP, width=6)
	finish_prop(img, m_rgb, "prop_vila_da_bombacha")

	# AZUL_CLARO (#5BC0EB)
	ac_rgb = (91, 192, 235)
	img = prop_canvas(ac_rgb, (24, 68, 108), (82, 162, 208), (235, 212, 148), (680, 310), 650, True, 6)
	img = add_water_reflection(img, 700, (68, 152, 194), (24, 68, 92), (255, 232, 162), 6)
	d = ImageDraw.Draw(img)
	d.ellipse((390, 565, 580, 660), fill=(48, 66, 74, 255), outline=GOLD_BRIGHT, width=5)
	d.polygon([(555, 545), (655, 558), (565, 578)], fill=(218, 56, 52, 255))
	d.polygon([(465, 505), (370, 445), (485, 528)], fill=(20, 28, 34, 255))
	finish_prop(img, ac_rgb, "prop_passo_do_quero_quero")

	img = prop_canvas(ac_rgb, (26, 78, 118), (94, 174, 214), (228, 208, 136), (340, 300), 640, True, 8)
	d = ImageDraw.Draw(img)
	d.rectangle((0, 680, HI, HI), fill=(44, 96, 46, 255))
	# Lone Ombu tree & ranch fence
	d.ellipse((345, 365, 685, 565), fill=(28, 78, 36, 255), outline=GOLD_MID, width=5)
	d.rectangle((488, 515, 538, 695), fill=(92, 54, 24, 255))
	for fx in range(180, 860, 110):
		d.rectangle((fx, 635, fx + 22, 745), fill=(116, 68, 32, 255))
	d.rectangle((160, 665, 860, 682), fill=(138, 86, 44, 255))
	finish_prop(img, ac_rgb, "prop_rincao_da_coxilha")

	img = prop_canvas(ac_rgb, (28, 72, 112), (96, 168, 206), (238, 202, 132), (690, 285), 650, True, 9)
	d = ImageDraw.Draw(img)
	d.rectangle((0, 695, HI, HI), fill=(38, 84, 42, 255))
	d.rectangle((220, 465, 804, 695), fill=CREAM_HI, outline=GOLD_MID, width=6)
	d.polygon([(175, 465), (512, 315), (849, 465)], fill=(168, 60, 32, 255), outline=GOLD_BRIGHT)
	for px in [295, 415, 609, 729]:
		d.rectangle((px - 10, 465, px + 10, 695), fill=(104, 58, 26, 255))
	finish_prop(img, ac_rgb, "prop_estancia_do_guapo")

	# ROSA (#EC4899)
	r_rgb = (236, 72, 153)
	img = prop_canvas(r_rgb, (48, 22, 56), (168, 62, 126), (242, 168, 124), (512, 300), 630, True, 11)
	d = ImageDraw.Draw(img)
	d.ellipse((325, 365, 705, 585), fill=(42, 76, 42, 255), outline=GOLD_MID, width=5)
	d.rectangle((486, 520, 538, 740), fill=(76, 46, 26, 255))
	finish_prop(img, r_rgb, "prop_serra_do_umbu")

	img = prop_canvas(r_rgb, (62, 24, 62), (178, 74, 136), (244, 178, 122), (710, 275), 590, False, 13)
	d = ImageDraw.Draw(img)
	for vy in range(600, 900, 62):
		d.line([(90, vy), (934, vy - 48)], fill=(48, 112, 52, 255), width=20)
	d.rectangle((210, 445, 535, 620), fill=(116, 98, 86, 255), outline=GOLD_MID, width=5)
	d.polygon([(185, 445), (372, 345), (560, 445)], fill=(142, 48, 38, 255), outline=GOLD_BRIGHT)
	# Wine barrel highlight
	d.ellipse((635, 625, 795, 775), fill=(122, 58, 28, 255), outline=GOLD_BRIGHT, width=8)
	finish_prop(img, r_rgb, "prop_vale_dos_vinhedos")

	img = prop_canvas(r_rgb, (58, 26, 58), (168, 68, 122), (242, 164, 118), (512, 260), 680, True, 14)
	d = ImageDraw.Draw(img)
	# Dramatic sheer canyon cliffs framing misty gorge
	d.polygon([(0, 295), (395, 335), (455, 890), (0, 890)], fill=(52, 38, 44, 255), outline=GOLD_MID)
	d.polygon([(HI, 275), (625, 335), (575, 890), (HI, 890)], fill=(44, 32, 38, 255), outline=GOLD_MID)
	d.rectangle((455, 685, 575, 920), fill=(154, 212, 232, 195))
	finish_prop(img, r_rgb, "prop_canion_itaimbezinho")

	# LARANJA (#F97316)
	l_rgb = (249, 115, 22)
	img = prop_canvas(l_rgb, (54, 26, 14), (176, 82, 28), (246, 186, 98), (512, 290), 660, True, 16)
	d = ImageDraw.Draw(img)
	d.rectangle((0, 710, HI, HI), fill=(86, 58, 28, 255))
	# Red-sandstone Sao Miguel mission facade
	d.polygon([(230, 710), (265, 355), (512, 215), (759, 355), (794, 710)], fill=(178, 86, 46, 255), outline=GOLD_BRIGHT)
	d.chord((422, 465, 602, 765), 180, 360, fill=(26, 16, 12, 255))
	d.rectangle((498, 145, 526, 230), fill=GOLD_BRIGHT)
	d.rectangle((468, 168, 556, 194), fill=GOLD_BRIGHT)
	finish_prop(img, l_rgb, "prop_missoes_jesuiticas")

	img = prop_canvas(l_rgb, (58, 30, 16), (186, 92, 36), (244, 192, 112), (512, 285), 670, False, 18)
	d = ImageDraw.Draw(img)
	d.rectangle((0, 690, HI, HI), fill=(52, 62, 46, 255))
	d.polygon([(462, 690), (492, 205), (532, 205), (562, 690)], fill=CREAM_HI, outline=GOLD_BRIGHT)
	d.rounded_rectangle((360, 625, 664, 715), radius=12, fill=GOLD_MID, outline=GOLD_BRIGHT, width=6)
	finish_prop(img, l_rgb, "prop_fronteira_da_paz")

	img = prop_canvas(l_rgb, (48, 42, 14), (168, 108, 32), (244, 198, 92), (720, 290), 640, False, 19)
	d = ImageDraw.Draw(img)
	d.rectangle((0, 650, HI, HI), fill=(176, 134, 38, 255))
	for row in range(675, HI, 44):
		d.line([(80, row), (944, row)], fill=(96, 72, 22, 150), width=8)
	for sx in [275, 420]:
		d.rectangle((sx, 365, sx + 120, 665), fill=(214, 222, 230, 255), outline=GOLD_MID, width=4)
		d.polygon([(sx - 10, 365), (sx + 60, 280), (sx + 130, 365)], fill=(212, 112, 34, 255), outline=GOLD_BRIGHT)
	finish_prop(img, l_rgb, "prop_capital_da_soja")

	# VERMELHO (#EF4444)
	vm_rgb = (239, 68, 68)
	img = prop_canvas(vm_rgb, (46, 16, 22), (168, 42, 48), (242, 154, 96), (512, 285), 670, False, 21)
	d = ImageDraw.Draw(img)
	# Viaduto Otavio Rocha Art-Deco monumental stone arches
	d.rectangle((90, 445, 934, 820), fill=(138, 128, 118, 255), outline=GOLD_MID, width=5)
	for ax in [210, 428, 646]:
		d.chord((ax, 530, ax + 165, 860), 180, 360, fill=(32, 18, 22, 255), outline=GOLD_BRIGHT, width=5)
	d.rectangle((90, 425, 934, 465), fill=GOLD_MID, outline=GOLD_BRIGHT, width=4)
	finish_prop(img, vm_rgb, "prop_avenida_borges")

	img = prop_canvas(vm_rgb, (52, 18, 26), (178, 48, 52), (246, 168, 108), (512, 260), 640, True, 23)
	img = add_water_reflection(img, 715, (64, 42, 48), (28, 18, 22), (255, 198, 124), 23)
	d = ImageDraw.Draw(img)
	# Monumento ao Expedicionario grand stone triumphal arch
	d.rectangle((345, 305, 679, 715), fill=(214, 206, 192, 255), outline=GOLD_BRIGHT, width=6)
	d.chord((422, 425, 602, 745), 180, 360, fill=(46, 24, 28, 255))
	finish_prop(img, vm_rgb, "prop_parque_da_redencao")

	img = prop_canvas(vm_rgb, (58, 14, 20), (192, 44, 38), (248, 152, 72), (620, 340), 615, False, 24)
	img = add_water_reflection(img, 635, (142, 48, 42), (38, 18, 24), (255, 204, 112), 24)
	d = ImageDraw.Draw(img)
	# Iconic Usina do Gasometro silhouette & Guaiba boardwalk
	d.rectangle((245, 425, 475, 635), fill=(68, 26, 28, 255), outline=GOLD_MID, width=4)
	d.polygon([(395, 175), (435, 175), (448, 425), (382, 425)], fill=(54, 20, 24, 255), outline=GOLD_BRIGHT)
	finish_prop(img, vm_rgb, "prop_orla_do_guaiba")

	# AMARELO (#EAB308)
	am_rgb = (234, 179, 8)
	img = prop_canvas(am_rgb, (14, 36, 28), (58, 98, 52), (222, 184, 78), (512, 270), 580, True, 26)
	img = add_water_reflection(img, 625, (18, 48, 38), (8, 20, 16), (255, 220, 118), 26)
	d = ImageDraw.Draw(img)
	# Swan boat silhouette gliding across Lago Negro
	d.chord((365, 675, 635, 765), 0, 180, fill=CREAM_HI, outline=GOLD_BRIGHT, width=5)
	d.line([(598, 690), (618, 625), (624, 582), (650, 576)], fill=CREAM_HI, width=22, joint="curve")
	d.ellipse((636, 562, 676, 594), fill=CREAM_HI, outline=GOLD_MID, width=3)
	d.polygon([(674, 574), (696, 582), (674, 588)], fill=(230, 138, 42, 255))
	finish_prop(img, am_rgb, "prop_lago_negro")

	img = prop_canvas(am_rgb, (26, 24, 34), (78, 58, 34), (228, 178, 82), (512, 320), 690, False, 27)
	d = ImageDraw.Draw(img)
	# Glass-and-iron arched canopy of Rua Coberta
	d.rectangle((140, 265, 884, 820), fill=(42, 30, 24, 255))
	d.chord((180, 165, 844, 620), 180, 360, outline=GOLD_BRIGHT, width=16)
	for lx in range(260, 780, 90):
		d.ellipse((lx - 22, 365, lx + 22, 415), fill=(255, 232, 134, 255))
	d.rectangle((195, 620, 829, 820), fill=(116, 74, 42, 255), outline=GOLD_MID, width=5)
	finish_prop(img, am_rgb, "prop_rua_coberta")

	img = prop_canvas(am_rgb, (22, 48, 34), (76, 112, 62), (228, 192, 92), (512, 240), 540, True, 29)
	d = ImageDraw.Draw(img)
	# Towering basalt cliff & plunging 130m Cascata do Caracol
	d.polygon([(140, 315), (435, 315), (415, 785), (140, 785)], fill=(48, 42, 38, 255))
	d.polygon([(585, 315), (884, 315), (884, 785), (605, 785)], fill=(42, 38, 34, 255))
	d.rectangle((435, 315, 585, 825), fill=(168, 234, 252, 240), outline=CREAM_HI, width=6)
	d.ellipse((310, 755, 714, 875), fill=(224, 248, 255, 190))
	finish_prop(img, am_rgb, "prop_cascata_do_caracol")

	# VERDE (#10B981)
	vd_rgb = (16, 185, 129)
	img = prop_canvas(vd_rgb, (14, 48, 48), (44, 138, 116), (234, 212, 146), (320, 320), 615, False, 31)
	img = add_water_reflection(img, 635, (28, 142, 132), (14, 68, 66), (255, 232, 156), 31)
	d = ImageDraw.Draw(img)
	# Golden sand spit + striped Praia do Cassino lighthouse
	d.polygon([(420, 745), (934, 645), (934, 925), (280, 925)], fill=(214, 184, 116, 255))
	d.polygon([(645, 675), (675, 295), (725, 295), (755, 675)], fill=CREAM_HI, outline=GOLD_BRIGHT)
	d.polygon([(660, 485), (740, 485), (732, 395), (668, 395)], fill=(208, 42, 48, 255))
	d.polygon([(700, 275), (140, 140), (140, 380)], fill=(255, 238, 142, 85))
	finish_prop(img, vd_rgb, "prop_praia_do_cassino")

	img = prop_canvas(vd_rgb, (16, 52, 54), (48, 146, 122), (226, 206, 142), (700, 290), 620, False, 32)
	img = add_water_reflection(img, 645, (22, 128, 118), (12, 54, 58), (226, 252, 236), 32)
	d = ImageDraw.Draw(img)
	# Towering Guarita basalt sea stacks
	d.polygon([(195, 695), (265, 285), (495, 315), (565, 695)], fill=(58, 62, 56, 255), outline=GOLD_MID)
	d.polygon([(585, 695), (655, 395), (815, 425), (855, 695)], fill=(48, 54, 48, 255), outline=GOLD_MID)
	finish_prop(img, vd_rgb, "prop_guarita_de_torres")

	img = prop_canvas(vd_rgb, (16, 48, 42), (56, 132, 102), (238, 184, 96), (512, 300), 615, False, 34)
	img = add_water_reflection(img, 635, (36, 116, 102), (16, 52, 48), (255, 214, 126), 34)
	d = ImageDraw.Draw(img)
	# Wooden Embarcadero pier & historic warehouse gables
	d.rectangle((140, 445, 765, 625), fill=(116, 72, 44, 255), outline=GOLD_MID, width=5)
	for wx in [210, 415, 620]:
		d.polygon([(wx - 75, 445), (wx, 345), (wx + 75, 445)], fill=(142, 62, 38, 255), outline=GOLD_BRIGHT)
	d.polygon([(140, 910), (380, 645), (644, 645), (884, 910)], fill=(92, 58, 30, 255), outline=GOLD_MID)
	finish_prop(img, vd_rgb, "prop_cais_embarcadero")

	# AZUL_ESCURO (#1D4ED8)
	ae_rgb = (59, 130, 246)
	img = prop_canvas(ae_rgb, (10, 22, 58), (26, 66, 148), (118, 168, 232), (720, 270), 650, True, 37)
	d = ImageDraw.Draw(img)
	d.rectangle((0, 700, HI, HI), fill=(20, 62, 46, 255))
	# Historic windmill illuminated at twilight
	d.polygon([(395, 715), (435, 365), (589, 365), (629, 715)], fill=CREAM_HI, outline=GOLD_BRIGHT)
	d.polygon([(425, 365), (512, 245), (599, 365)], fill=(156, 48, 38, 255), outline=GOLD_BRIGHT)
	for ang in [45, 135, 225, 315]:
		rad = math.radians(ang)
		x2 = int(512 + 235 * math.cos(rad))
		y2 = int(385 + 235 * math.sin(rad))
		d.line([(512, 385), (x2, y2)], fill=GOLD_BRIGHT, width=16)
	finish_prop(img, ae_rgb, "prop_moinhos_de_vento")

	img = prop_canvas(ae_rgb, (12, 24, 64), (36, 74, 158), (218, 178, 96), (512, 260), 665, True, 39)
	d = ImageDraw.Draw(img)
	d.rectangle((0, 700, HI, HI), fill=(26, 68, 42, 255))
	# Aristocratic Palace Estancia Real with twin spires & golden emblem
	d.rectangle((195, 455, 829, 705), fill=CREAM_HI, outline=GOLD_BRIGHT, width=8)
	d.polygon([(170, 455), (512, 285), (854, 455)], fill=(34, 62, 132, 255), outline=GOLD_BRIGHT)
	d.rectangle((462, 225, 562, 705), fill=(242, 228, 186, 255), outline=GOLD_BRIGHT, width=6)
	d.polygon([(452, 225), (512, 135), (572, 225)], fill=GOLD_MID, outline=GOLD_BRIGHT)
	for wx in [265, 345, 640, 720]:
		d.rounded_rectangle((wx, 515, wx + 46, 610), radius=14, fill=(255, 224, 128, 255), outline=GOLD_MID, width=4)
	finish_prop(img, ae_rgb, "prop_estancia_real_do_pampa")


def main():
	os.makedirs(TILES_DIR, exist_ok=True)
	os.makedirs(PAWNS_DIR, exist_ok=True)

	# 6 Pawn Medallions
	draw_pawn_cuia()
	draw_pawn_chapeu()
	draw_pawn_cavalo()
	draw_pawn_espeto()
	draw_pawn_facao()
	draw_pawn_quero_quero()

	# 7 Special / Tax / Chance Tiles
	draw_galpao_central()
	draw_feriadao_20_setembro()
	draw_xadrez()
	draw_va_para_xadrez()
	draw_sorte_ou_azar()
	draw_imposto_erva_mate()
	draw_taxa_churrasco()

	# 6 Companies
	draw_comp_expresso_minuano()
	draw_comp_usina_jacui()
	draw_comp_viacao_fandangueira()
	draw_comp_estaleiro_rio_grande()
	draw_comp_cooperativa_agricola()
	draw_comp_aeroporto()

	# 22 Properties
	draw_properties()

	tiles_count = len([f for f in os.listdir(TILES_DIR) if f.endswith(".png")])
	pawns_count = len([f for f in os.listdir(PAWNS_DIR) if f.endswith(".png")])
	print(f"[2D ART QA] Generated luxury 512x512 assets -> tiles={tiles_count}, pawns={pawns_count}, total={tiles_count + pawns_count}")


if __name__ == "__main__":
	main()
