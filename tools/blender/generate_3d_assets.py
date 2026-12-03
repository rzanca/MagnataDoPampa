import math
import os
import sys
import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
MODELS_DIR = os.path.abspath(os.path.join(SCRIPT_DIR, "..", "..", "assets", "models"))


def clear_scene():
	bpy.ops.wm.read_factory_settings(use_empty=True)
	for obj in list(bpy.data.objects):
		bpy.data.objects.remove(obj, do_unlink=True)
	for mesh in list(bpy.data.meshes):
		bpy.data.meshes.remove(mesh, do_unlink=True)
	for mat in list(bpy.data.materials):
		bpy.data.materials.remove(mat, do_unlink=True)


def make_mat(name, rgba, roughness=0.42, metallic=0.08, emission=None, emission_strength=0.0):
	if name in bpy.data.materials:
		return bpy.data.materials[name]
	mat = bpy.data.materials.new(name=name)
	mat.use_nodes = True
	bsdf = mat.node_tree.nodes.get("Principled BSDF")
	if bsdf:
		bsdf.inputs["Base Color"].default_value = rgba
		bsdf.inputs["Roughness"].default_value = roughness
		bsdf.inputs["Metallic"].default_value = metallic
		if emission is not None and "Emission Color" in bsdf.inputs:
			bsdf.inputs["Emission Color"].default_value = emission
			bsdf.inputs["Emission Strength"].default_value = emission_strength
	return mat


def finalize_bmesh(bm, name, mat, smooth=True, location=(0, 0, 0), rotation=(0, 0, 0)):
	bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
	mesh = bpy.data.meshes.new(name)
	bm.to_mesh(mesh)
	bm.free()
	if smooth:
		for poly in mesh.polygons:
			poly.use_smooth = True
	obj = bpy.data.objects.new(name, mesh)
	bpy.context.scene.collection.objects.link(obj)
	obj.location = location
	obj.rotation_euler = rotation
	obj.data.materials.append(mat)
	return obj


def add_box(name, size, loc, mat, bevel=0.0, rot=(0, 0, 0)):
	bm = bmesh.new()
	bmesh.ops.create_cube(bm, size=1.0)
	bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
	if bevel > 0.0:
		bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=2, affect='EDGES', clamp_overlap=True)
	return finalize_bmesh(bm, name, mat, smooth=(bevel > 0.0), location=loc, rotation=rot)


def add_cylinder(name, r_top, r_bot, height, segs, loc, mat, rot=(0, 0, 0), smooth=True, bevel_caps=0.0):
	bm = bmesh.new()
	bmesh.ops.create_cone(
		bm,
		cap_ends=True,
		cap_tris=False,
		segments=segs,
		radius1=r_bot,
		radius2=r_top,
		depth=height,
	)
	if bevel_caps > 0.0:
		cap_edges = [e for e in bm.edges if len(e.link_faces) == 2 and abs(e.link_faces[0].normal.z) > 0.7]
		if cap_edges:
			bmesh.ops.bevel(bm, geom=cap_edges, offset=bevel_caps, segments=2, affect='EDGES', clamp_overlap=True)
	return finalize_bmesh(bm, name, mat, smooth=smooth, location=loc, rotation=rot)


def add_sphere(name, radius, segs, rings, loc, mat, scale=(1, 1, 1), rot=(0, 0, 0)):
	bm = bmesh.new()
	bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=radius)
	bmesh.ops.scale(bm, vec=Vector(scale), verts=bm.verts)
	return finalize_bmesh(bm, name, mat, smooth=True, location=loc, rotation=rot)


def add_torus(name, major_r, minor_r, maj_segs, min_segs, loc, mat, rot=(0, 0, 0), scale=(1, 1, 1)):
	bm = bmesh.new()
	rings = []
	for i in range(maj_segs):
		ang = 2.0 * math.pi * i / maj_segs
		cx, cy = math.cos(ang), math.sin(ang)
		ring = []
		for j in range(min_segs):
			ang2 = 2.0 * math.pi * j / min_segs
			r = major_r + minor_r * math.cos(ang2)
			z = minor_r * math.sin(ang2)
			ring.append(bm.verts.new((r * cx, r * cy, z)))
		rings.append(ring)
	for i in range(maj_segs):
		ni = (i + 1) % maj_segs
		for j in range(min_segs):
			nj = (j + 1) % min_segs
			bm.faces.new((rings[i][j], rings[ni][j], rings[ni][nj], rings[i][nj]))
	bmesh.ops.scale(bm, vec=Vector(scale), verts=bm.verts)
	return finalize_bmesh(bm, name, mat, smooth=True, location=loc, rotation=rot)


def add_gabled_roof(name, width_x, depth_y, eave_h, peak_h, loc, mat):
	"""Crisp pitched gabled roof with ridge along X and slopes facing -Y / +Y."""
	bm = bmesh.new()
	hx = width_x * 0.5
	hy = depth_y * 0.5
	# Base corners
	v0 = bm.verts.new((-hx, -hy, 0.0))
	v1 = bm.verts.new((hx, -hy, 0.0))
	v2 = bm.verts.new((hx, hy, 0.0))
	v3 = bm.verts.new((-hx, hy, 0.0))
	# Eave upper corners
	e0 = bm.verts.new((-hx, -hy, eave_h))
	e1 = bm.verts.new((hx, -hy, eave_h))
	e2 = bm.verts.new((hx, hy, eave_h))
	e3 = bm.verts.new((-hx, hy, eave_h))
	# Ridge
	r0 = bm.verts.new((-hx, 0.0, peak_h))
	r1 = bm.verts.new((hx, 0.0, peak_h))

	bm.faces.new((v0, v3, v2, v1))
	bm.faces.new((v0, v1, e1, e0))
	bm.faces.new((v2, v3, e3, e2))
	bm.faces.new((e0, e1, r1, r0))
	bm.faces.new((e2, e3, r0, r1))
	bm.faces.new((v3, v0, e0, r0, e3))
	bm.faces.new((v1, v2, e2, r1, e1))
	return finalize_bmesh(bm, name, mat, smooth=False, location=loc)


def add_hipped_roof(name, bot_x, bot_y, top_x, top_y, height, loc, mat):
	"""True bmesh four-sided hipped roof prism."""
	bm = bmesh.new()
	hbx, hby = bot_x * 0.5, bot_y * 0.5
	htx, hty = top_x * 0.5, top_y * 0.5
	b = [
		bm.verts.new((-hbx, -hby, 0.0)),
		bm.verts.new((hbx, -hby, 0.0)),
		bm.verts.new((hbx, hby, 0.0)),
		bm.verts.new((-hbx, hby, 0.0)),
	]
	t = [
		bm.verts.new((-htx, -hty, height)),
		bm.verts.new((htx, -hty, height)),
		bm.verts.new((htx, hty, height)),
		bm.verts.new((-htx, hty, height)),
	]
	bm.faces.new((b[3], b[2], b[1], b[0]))
	bm.faces.new((t[0], t[1], t[2], t[3]))
	for i in range(4):
		ni = (i + 1) % 4
		bm.faces.new((b[i], b[ni], t[ni], t[i]))
	return finalize_bmesh(bm, name, mat, smooth=False, location=loc)


def add_lathe_mesh(name, profile_rz, segs, loc, mat, rot=(0, 0, 0), smooth=True):
	"""Revolve a [(r, z), ...] profile around local Z."""
	bm = bmesh.new()
	rings = []
	for r, z in profile_rz:
		if r <= 0.0005:
			v = bm.verts.new((0.0, 0.0, z))
			rings.append([v])
		else:
			ring = []
			for i in range(segs):
				ang = 2.0 * math.pi * i / segs
				ring.append(bm.verts.new((r * math.cos(ang), r * math.sin(ang), z)))
			rings.append(ring)
	for k in range(len(rings) - 1):
		r0, r1 = rings[k], rings[k + 1]
		if len(r0) == 1 and len(r1) > 1:
			c = r0[0]
			for i in range(segs):
				ni = (i + 1) % segs
				bm.faces.new((c, r1[i], r1[ni]))
		elif len(r0) > 1 and len(r1) == 1:
			c = r1[0]
			for i in range(segs):
				ni = (i + 1) % segs
				bm.faces.new((r0[ni], r0[i], c))
		elif len(r0) > 1 and len(r1) > 1:
			for i in range(segs):
				ni = (i + 1) % segs
				bm.faces.new((r0[i], r0[ni], r1[ni], r1[i]))
	return finalize_bmesh(bm, name, mat, smooth=smooth, location=loc, rotation=rot)


def join_objects(objs, final_name):
	"""Join mesh objects into one single MeshInstance node while preserving all material slots."""
	valid = [o for o in objs if o is not None and o.type == 'MESH']
	if not valid:
		return None
	if len(valid) == 1:
		valid[0].name = final_name
		return valid[0]
	bpy.ops.object.select_all(action='DESELECT')
	for o in valid:
		o.select_set(True)
	bpy.context.view_layer.objects.active = valid[0]
	bpy.ops.object.join()
	joined = bpy.context.view_layer.objects.active
	joined.name = final_name
	return joined


def export_glb(filename, objs):
	os.makedirs(MODELS_DIR, exist_ok=True)
	path = os.path.join(MODELS_DIR, filename)
	bpy.ops.object.select_all(action='DESELECT')
	for obj in objs:
		if obj is not None:
			obj.select_set(True)
	bpy.ops.export_scene.gltf(
		filepath=path,
		export_format='GLB',
		use_selection=True,
		export_apply=True,
		export_yup=True,
		export_materials='EXPORT',
		export_normals=True,
	)
	print(f"[EXPORT] {filename} -> {os.path.getsize(path)} bytes")


def add_slim_pawn_collar(gold_mat, dark_mat):
	"""Minimal gold/ebony mounting collar sitting cleanly inside Board3D's pedestal socket."""
	p1 = add_cylinder("CollarBase", 0.132, 0.140, 0.022, 24, (0, 0, 0.011), gold_mat, bevel_caps=0.004)
	p2 = add_cylinder("CollarTrim", 0.118, 0.130, 0.014, 24, (0, 0, 0.029), dark_mat, bevel_caps=0.003)
	return [p1, p2]


# ---------------------------------------------------------
# 1. CASA CAMPEIRA & ESTANCIA HOTEL
# ---------------------------------------------------------
def build_casa_campeira():
	clear_scene()
	stone = make_mat("StonePlinth", (0.29, 0.27, 0.24, 1.0), 0.72, 0.05)
	wall = make_mat("LimeWall", (0.94, 0.90, 0.81, 1.0), 0.56, 0.02)
	timber = make_mat("DarkTimber", (0.26, 0.15, 0.08, 1.0), 0.50, 0.04)
	terracotta = make_mat("Terracotta", (0.68, 0.23, 0.11, 1.0), 0.44, 0.05)
	win_glow = make_mat("WarmWindow", (1.0, 0.84, 0.42, 1.0), 0.18, 0.02, (1.0, 0.78, 0.32, 1.0), 1.35)
	gold = make_mat("BrassTrim", (0.85, 0.67, 0.22, 1.0), 0.24, 0.78)
	brick = make_mat("BrickChimney", (0.50, 0.20, 0.14, 1.0), 0.65, 0.02)

	parts = [
		add_box("Plinth", (0.195, 0.195, 0.036), (0, 0, 0.018), stone, bevel=0.006),
		add_box("Body", (0.168, 0.162, 0.185), (0, 0, 0.128), wall, bevel=0.005),
		# Front door on -Y (Godot +Z)
		add_box("Door", (0.046, 0.014, 0.095), (0, -0.079, 0.084), timber, bevel=0.002),
		add_sphere("DoorKnob", 0.006, 10, 8, (0.014, -0.087, 0.082), gold),
		# Timber veranda posts & lintel
		add_box("PillarL", (0.016, 0.016, 0.175), (-0.078, -0.078, 0.124), timber),
		add_box("PillarR", (0.016, 0.016, 0.175), (0.078, -0.078, 0.124), timber),
		# Windows on sides & upper front
		add_box("WinSideL", (0.012, 0.058, 0.048), (-0.084, 0.008, 0.132), win_glow),
		add_box("WinSideR", (0.012, 0.058, 0.048), (0.084, 0.008, 0.132), win_glow),
		add_box("WinBack", (0.068, 0.012, 0.048), (0, 0.080, 0.132), win_glow),
		# True pitched gabled roof + ridge + chimney
		add_gabled_roof("Roof", 0.214, 0.214, 0.018, 0.112, (0, 0, 0.218), terracotta),
		add_box("RidgeCap", (0.218, 0.022, 0.018), (0, 0, 0.332), gold, bevel=0.003),
		add_box("Chimney", (0.036, 0.036, 0.092), (0.056, 0.040, 0.312), brick, bevel=0.003),
		add_box("ChimneyCap", (0.044, 0.044, 0.014), (0.056, 0.040, 0.362), stone),
	]
	joined = join_objects(parts, "CasaCampeira")
	export_glb("casa_campeira.glb", [joined])


def build_estancia_hotel():
	clear_scene()
	stone = make_mat("HotelPlinth", (0.88, 0.85, 0.78, 1.0), 0.45, 0.06)
	crimson = make_mat("HotelCrimson", (0.64, 0.12, 0.16, 1.0), 0.36, 0.12)
	cream = make_mat("HotelCream", (0.95, 0.91, 0.83, 1.0), 0.42, 0.04)
	win_glow = make_mat("HotelWinGlow", (1.0, 0.86, 0.44, 1.0), 0.15, 0.05, (1.0, 0.78, 0.30, 1.0), 1.45)
	gold = make_mat("HotelGold", (0.92, 0.72, 0.22, 1.0), 0.20, 0.84)
	copper_roof = make_mat("HotelCopperRoof", (0.48, 0.14, 0.12, 1.0), 0.35, 0.28)

	parts = [
		add_box("Plinth", (0.64, 0.28, 0.052), (0, 0, 0.026), stone, bevel=0.008),
		add_box("MainManor", (0.56, 0.22, 0.36), (0, 0, 0.232), crimson, bevel=0.008),
		# Cornice & belt course
		add_box("BeltCourse", (0.59, 0.242, 0.028), (0, 0, 0.238), cream, bevel=0.004),
		add_box("Cornice", (0.61, 0.256, 0.040), (0, 0, 0.422), cream, bevel=0.005),
		# Front (-Y) entrance portico with gold pillars
		add_box("PorticoBase", (0.18, 0.06, 0.036), (0, -0.125, 0.042), stone, bevel=0.004),
		add_cylinder("Pillar1", 0.015, 0.018, 0.175, 12, (-0.065, -0.130, 0.146), cream),
		add_cylinder("Pillar2", 0.015, 0.018, 0.175, 12, (0.065, -0.130, 0.146), cream),
		add_box("GrandDoor", (0.068, 0.018, 0.125), (0, -0.112, 0.115), gold, bevel=0.003),
		# Two floors of warm glowing windows
		add_box("WinBand1", (0.574, 0.17, 0.050), (0, 0, 0.150), win_glow),
		add_box("WinBand2", (0.574, 0.17, 0.050), (0, 0, 0.320), win_glow),
		# Main hipped roof + upper belvedere tower
		add_hipped_roof("MainRoof", 0.62, 0.27, 0.40, 0.12, 0.095, (0, 0, 0.440), copper_roof),
		add_box("Belvedere", (0.30, 0.175, 0.145), (0, 0, 0.562), cream, bevel=0.006),
		add_box("BelvedereWin", (0.312, 0.135, 0.055), (0, 0, 0.565), win_glow),
		add_hipped_roof("TowerRoof", 0.34, 0.21, 0.03, 0.03, 0.155, (0, 0, 0.635), gold),
		add_sphere("SpireOrb", 0.032, 16, 12, (0, 0, 0.805), gold),
		add_cylinder("FinialSpire", 0.004, 0.012, 0.085, 10, (0, 0, 0.855), gold),
	]
	joined = join_objects(parts, "EstanciaHotel")
	export_glb("estancia_hotel.glb", [joined])


# ---------------------------------------------------------
# 2. DADO PAMPA (chamfered ivory + aligned pips 1..6)
# ---------------------------------------------------------
def build_dado_pampa():
	clear_scene()
	ivory = make_mat("DadoIvory", (0.97, 0.94, 0.87, 1.0), 0.22, 0.06)
	crimson = make_mat("PipRed", (0.78, 0.09, 0.14, 1.0), 0.26, 0.18)
	obsidian = make_mat("PipDark", (0.09, 0.11, 0.10, 1.0), 0.28, 0.12)
	gold_rim = make_mat("PipGold", (0.88, 0.68, 0.20, 1.0), 0.22, 0.82)

	cube = add_box("DieCube", (0.66, 0.66, 0.66), (0, 0, 0), ivory, bevel=0.064)
	for poly in cube.data.polygons:
		n = poly.normal
		poly.use_smooth = max(abs(n.x), abs(n.y), abs(n.z)) <= 0.98
	edge_split = cube.modifiers.new(name="DieEdgeSplit", type='EDGE_SPLIT')
	edge_split.use_edge_angle = True
	edge_split.split_angle = math.radians(32.0)
	bpy.context.view_layer.objects.active = cube
	cube.select_set(True)
	bpy.ops.object.modifier_apply(modifier=edge_split.name)

	parts = [cube]
	h = 0.331
	off = 0.168

	def pip(name, pos, rot, mat, r=0.052):
		parts.append(add_cylinder(name, r, r, 0.012, 18, pos, mat, rot=rot, bevel_caps=0.0025))

	# 1 -> +Z Blender (+Y Godot) with gold accent ring
	parts.append(add_torus("Pip1Ring", 0.066, 0.009, 20, 8, (0, 0, h), gold_rim))
	pip("Pip1", (0, 0, h), (0, 0, 0), crimson, r=0.058)

	# 6 -> -Z Blender (-Y Godot)
	for idx, (px, py) in enumerate([(-off, -off), (-off, 0), (-off, off), (off, -off), (off, 0), (off, off)]):
		pip(f"Pip6_{idx}", (px, py, -h), (math.pi, 0, 0), obsidian)

	# 2 -> -Y Blender (+Z Godot)
	pip("Pip2_0", (-off, -h, off), (math.pi * 0.5, 0, 0), obsidian)
	pip("Pip2_1", (off, -h, -off), (math.pi * 0.5, 0, 0), obsidian)

	# 5 -> +Y Blender (-Z Godot)
	for idx, (px, pz) in enumerate([(0, 0), (-off, -off), (-off, off), (off, -off), (off, off)]):
		pip(f"Pip5_{idx}", (px, h, pz), (-math.pi * 0.5, 0, 0), obsidian)

	# 3 -> +X Blender (+X Godot)
	for idx, (py, pz) in enumerate([(0, 0), (-off, -off), (off, off)]):
		pip(f"Pip3_{idx}", (h, py, pz), (0, math.pi * 0.5, 0), obsidian)

	# 4 -> -X Blender (-X Godot)
	for idx, (py, pz) in enumerate([(-off, -off), (-off, off), (off, -off), (off, off)]):
		pip(f"Pip4_{idx}", (-h, py, pz), (0, -math.pi * 0.5, 0), obsidian)

	joined = join_objects(parts, "DadoPampa")
	export_glb("dado_pampa.glb", [joined])


# ---------------------------------------------------------
# 3. 6 GAUCHO PAWNS (Front = -Y Blender -> +Z Godot)
# ---------------------------------------------------------
def build_pawn_cuia():
	clear_scene()
	primary = make_mat("PlayerPrimary", (0.14, 0.58, 0.34, 1.0), 0.30, 0.14)
	silver = make_mat("SilverEngraved", (0.84, 0.87, 0.90, 1.0), 0.16, 0.90)
	gold = make_mat("GoldDetail", (0.90, 0.71, 0.22, 1.0), 0.22, 0.85)
	dark = make_mat("EbonyTrim", (0.10, 0.12, 0.11, 1.0), 0.45, 0.10)
	erva = make_mat("ErvaMate", (0.18, 0.48, 0.16, 1.0), 0.78, 0.02)

	parts = add_slim_pawn_collar(gold, dark)
	# Turned gourd profile (foot -> waist -> rounded bowl -> flared rim)
	gourd_profile = [
		(0.0, 0.036), (0.095, 0.036), (0.088, 0.068), (0.056, 0.118),
		(0.110, 0.205), (0.138, 0.295), (0.122, 0.375), (0.098, 0.410),
		(0.116, 0.432), (0.092, 0.440), (0.0, 0.420),
	]
	parts.append(add_lathe_mesh("CuiaBowl", gourd_profile, 28, (0, 0, 0), primary))
	# Silver decorative bocal lip & foot ring
	parts.append(add_torus("BocalRing", 0.112, 0.015, 28, 10, (0, 0, 0.428), silver))
	parts.append(add_torus("FootGoldRing", 0.096, 0.011, 24, 8, (0, 0, 0.050), gold))
	# Green packed mate mound
	parts.append(add_sphere("ErvaMound", 0.098, 20, 12, (0, 0, 0.415), erva, scale=(1.0, 1.0, 0.42)))
	# Bomba tilted slightly toward front-right
	parts.append(add_cylinder("BombaStem", 0.013, 0.011, 0.24, 14, (0.064, -0.020, 0.490), silver, rot=(0.14, 0.48, 0.0)))
	parts.append(add_torus("BombaStone", 0.019, 0.008, 16, 8, (0.092, -0.028, 0.542), gold, rot=(0.14, 0.48, 0.0)))
	parts.append(add_cylinder("BombaMouth", 0.020, 0.013, 0.032, 14, (0.118, -0.036, 0.592), silver, rot=(0.14, 0.48, 0.0)))
	export_glb("pawn_cuia.glb", [join_objects(parts, "PawnCuia")])


def build_pawn_chapeu():
	clear_scene()
	primary = make_mat("PlayerPrimary", (0.18, 0.48, 0.72, 1.0), 0.34, 0.10)
	leather = make_mat("HatLeather", (0.24, 0.13, 0.06, 1.0), 0.46, 0.08)
	gold = make_mat("HatGoldBuckle", (0.90, 0.71, 0.22, 1.0), 0.20, 0.85)
	dark = make_mat("HatDark", (0.11, 0.13, 0.12, 1.0), 0.44, 0.12)

	parts = add_slim_pawn_collar(gold, dark)
	# Stand pillar under the tilted hat
	parts.append(add_cylinder("PedestalStem", 0.060, 0.088, 0.135, 20, (0, 0, 0.102), dark, bevel_caps=0.006))

	# Swept contoured gaucho brim using sculpted torus-disc ring
	bm = bmesh.new()
	segs = 32
	rings = []
	for r, z_off, curl in [(0.118, 0.172, 0.0), (0.175, 0.168, 0.014), (0.232, 0.182, 0.036), (0.242, 0.194, 0.044)]:
		ring = []
		for i in range(segs):
			ang = 2.0 * math.pi * i / segs
			px = r * math.cos(ang)
			py = r * math.sin(ang) * 0.90
			# Swoop up cleanly on sides (X), dip slightly on front (-Y) and back (+Y)
			side_lift = curl * (math.cos(ang) ** 2) - 0.014 * (math.sin(ang) ** 2)
			ring.append(bm.verts.new((px, py, z_off + side_lift)))
		rings.append(ring)
	for k in range(len(rings) - 1):
		for i in range(segs):
			ni = (i + 1) % segs
			bm.faces.new((rings[k][i], rings[k][ni], rings[k + 1][ni], rings[k + 1][i]))
	bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=0.022)
	brim = finalize_bmesh(bm, "ChapeuBrim", primary, smooth=True)
	parts.append(brim)

	# Crown with slight taper and pinched top
	crown_profile = [
		(0.0, 0.170), (0.126, 0.174), (0.122, 0.250),
		(0.108, 0.340), (0.082, 0.378), (0.040, 0.366), (0.0, 0.362),
	]
	parts.append(add_lathe_mesh("ChapeuCrown", crown_profile, 28, (0, 0, 0), primary, rot=(0, 0, 0)))
	# Leather hatband + gold front (-Y) buckle
	parts.append(add_cylinder("HatBand", 0.125, 0.129, 0.036, 28, (0, 0, 0.205), leather))
	parts.append(add_box("GoldBuckle", (0.046, 0.020, 0.040), (0, -0.126, 0.205), gold, bevel=0.004))
	export_glb("pawn_chapeu.glb", [join_objects(parts, "PawnChapeu")])


def build_pawn_cavalo():
	clear_scene()
	primary = make_mat("PlayerPrimary", (0.76, 0.26, 0.18, 1.0), 0.32, 0.12)
	mane_mat = make_mat("HorseMane", (0.13, 0.10, 0.08, 1.0), 0.54, 0.05)
	gold = make_mat("HorseBridle", (0.92, 0.72, 0.22, 1.0), 0.22, 0.85)
	dark = make_mat("HorseBase", (0.12, 0.14, 0.12, 1.0), 0.44, 0.10)

	parts = add_slim_pawn_collar(gold, dark)
	# Sculpted Stallion facing -Y (Godot +Z!)
	parts.append(add_cylinder("NeckBase", 0.088, 0.125, 0.145, 24, (0, 0.015, 0.105), primary, bevel_caps=0.012))
	parts.append(add_sphere("Chest", 0.104, 22, 14, (0, -0.022, 0.168), primary, scale=(0.82, 1.12, 1.08)))
	parts.append(add_cylinder("ArchedNeck", 0.068, 0.095, 0.220, 22, (0, -0.005, 0.278), primary, rot=(0.30, 0.0, 0.0)))
	parts.append(add_sphere("Skull", 0.072, 20, 14, (0, -0.072, 0.398), primary, scale=(0.76, 1.08, 0.92), rot=(0.24, 0.0, 0.0)))
	parts.append(add_cylinder("Muzzle", 0.036, 0.058, 0.145, 18, (0, -0.145, 0.342), primary, rot=(1.12, 0.0, 0.0), bevel_caps=0.008))
	# Flowing sculpted mane ridges along +Y back of crest
	for idx, (my, mz, sz) in enumerate([(0.062, 0.388, 0.058), (0.078, 0.326, 0.064), (0.082, 0.258, 0.066), (0.076, 0.194, 0.060)]):
		parts.append(add_sphere(f"Mane{idx}", sz, 14, 10, (0, my, mz), mane_mat, scale=(0.48, 0.92, 1.15)))
	# Perked ears
	parts.append(add_cylinder("EarL", 0.005, 0.022, 0.078, 12, (-0.036, -0.030, 0.466), primary, rot=(0.10, -0.22, 0)))
	parts.append(add_cylinder("EarR", 0.005, 0.022, 0.078, 12, (0.036, -0.030, 0.466), primary, rot=(0.10, 0.22, 0)))
	# Gold halter & chest medallion
	parts.append(add_torus("Halter", 0.054, 0.008, 18, 8, (0, -0.132, 0.352), gold, rot=(1.12, 0.0, 0.0)))
	parts.append(add_sphere("ChestMedal", 0.024, 14, 10, (0, -0.134, 0.165), gold, scale=(1.0, 0.45, 1.0)))
	export_glb("pawn_cavalo.glb", [join_objects(parts, "PawnCavalo")])


def build_pawn_espeto():
	clear_scene()
	primary = make_mat("PlayerPrimary", (0.82, 0.56, 0.14, 1.0), 0.32, 0.22)
	wood = make_mat("HandleWood", (0.38, 0.20, 0.09, 1.0), 0.46, 0.06)
	steel = make_mat("SkewerSteel", (0.82, 0.85, 0.88, 1.0), 0.16, 0.92)
	roast = make_mat("RoastBeef", (0.52, 0.19, 0.11, 1.0), 0.55, 0.04)
	fat_crust = make_mat("RoastCrust", (0.88, 0.73, 0.46, 1.0), 0.48, 0.04)
	gold = make_mat("EspetoGold", (0.90, 0.70, 0.20, 1.0), 0.22, 0.85)
	dark = make_mat("EspetoDark", (0.11, 0.13, 0.12, 1.0), 0.44, 0.10)

	parts = add_slim_pawn_collar(gold, dark)
	# Tinted emblem mount plinth
	parts.append(add_cylinder("MountPlinth", 0.096, 0.112, 0.046, 24, (0, 0, 0.058), primary, bevel_caps=0.006))
	# Carved hardwood handle + gold bolster
	parts.append(add_cylinder("Handle", 0.030, 0.026, 0.118, 16, (0, 0, 0.136), wood, bevel_caps=0.005))
	parts.append(add_box("GuardPlate", (0.088, 0.032, 0.020), (0, 0, 0.200), gold, bevel=0.004))
	# Skewer steel shaft & tip
	parts.append(add_box("SkewerBlade", (0.026, 0.010, 0.320), (0, 0, 0.365), steel))
	parts.append(add_cylinder("SkewerTip", 0.002, 0.016, 0.052, 10, (0, 0, 0.545), steel))
	# Marbled picanha/costela roast pierced cleanly on blade
	parts.append(add_box("RoastCut", (0.138, 0.096, 0.165), (0, 0, 0.352), roast, bevel=0.024))
	parts.append(add_box("RoastFatCap", (0.144, 0.032, 0.155), (0, -0.038, 0.352), fat_crust, bevel=0.012))
	export_glb("pawn_espeto.glb", [join_objects(parts, "PawnEspeto")])


def build_pawn_facao():
	clear_scene()
	primary = make_mat("PlayerPrimary", (0.60, 0.22, 0.56, 1.0), 0.30, 0.20)
	horn = make_mat("DarkHorn", (0.14, 0.11, 0.09, 1.0), 0.34, 0.12)
	steel = make_mat("DamascusSteel", (0.86, 0.89, 0.92, 1.0), 0.14, 0.95)
	gold = make_mat("GoldFittings", (0.92, 0.72, 0.22, 1.0), 0.20, 0.86)
	dark = make_mat("DarkBase", (0.11, 0.13, 0.12, 1.0), 0.44, 0.10)

	parts = add_slim_pawn_collar(gold, dark)
	# Tinted scabbard foot
	parts.append(add_cylinder("GripStand", 0.088, 0.106, 0.044, 24, (0, 0, 0.056), primary, bevel_caps=0.006))
	# Fluted horn grip with gold bands
	parts.append(add_cylinder("HornGrip", 0.032, 0.028, 0.135, 18, (0, 0, 0.144), horn))
	parts.append(add_torus("GripBand1", 0.033, 0.007, 18, 8, (0, 0, 0.105), gold))
	parts.append(add_torus("GripBand2", 0.034, 0.007, 18, 8, (0, 0, 0.175), gold))
	# Ornate S-crossguard
	parts.append(add_box("CrossGuard", (0.142, 0.038, 0.022), (0, 0, 0.220), gold, bevel=0.005))
	parts.append(add_sphere("GuardCollar", 0.034, 16, 10, (0, 0, 0.224), primary, scale=(1.1, 0.75, 0.75)))
	# Tapered facão blade with back spine ridge facing upright
	bm = bmesh.new()
	pts_bot = [(-0.024, -0.007, 0.228), (0.026, -0.004, 0.228), (0.026, 0.004, 0.228), (-0.024, 0.007, 0.228)]
	pts_mid = [(-0.028, -0.006, 0.435), (0.020, -0.003, 0.435), (0.020, 0.003, 0.435), (-0.028, 0.006, 0.435)]
	pts_tip = [(-0.004, -0.002, 0.565), (0.006, -0.001, 0.565), (0.006, 0.001, 0.565), (-0.004, 0.002, 0.565)]
	r0 = [bm.verts.new(p) for p in pts_bot]
	r1 = [bm.verts.new(p) for p in pts_mid]
	r2 = [bm.verts.new(p) for p in pts_tip]
	bm.faces.new((r0[3], r0[2], r0[1], r0[0]))
	bm.faces.new((r2[0], r2[1], r2[2], r2[3]))
	for i in range(4):
		ni = (i + 1) % 4
		bm.faces.new((r0[i], r0[ni], r1[ni], r1[i]))
		bm.faces.new((r1[i], r1[ni], r2[ni], r2[i]))
	parts.append(finalize_bmesh(bm, "FacaoBlade", steel, smooth=False))
	export_glb("pawn_facao.glb", [join_objects(parts, "PawnFacao")])


def build_pawn_quero_quero():
	clear_scene()
	primary = make_mat("PlayerPrimary", (0.20, 0.65, 0.58, 1.0), 0.34, 0.10)
	slate = make_mat("WingSlate", (0.28, 0.34, 0.37, 1.0), 0.42, 0.12)
	plumage = make_mat("WhiteBreast", (0.94, 0.93, 0.89, 1.0), 0.46, 0.04)
	beak = make_mat("CrimsonBeak", (0.86, 0.22, 0.20, 1.0), 0.28, 0.08)
	gold = make_mat("GoldBase", (0.90, 0.70, 0.20, 1.0), 0.22, 0.85)
	dark = make_mat("BirdDark", (0.11, 0.13, 0.12, 1.0), 0.44, 0.10)

	parts = add_slim_pawn_collar(gold, dark)
	# Legs & rock perch
	parts.append(add_cylinder("Perch", 0.088, 0.102, 0.044, 20, (0, 0, 0.056), slate, bevel_caps=0.005))
	parts.append(add_cylinder("LegL", 0.011, 0.011, 0.115, 10, (-0.032, 0.0, 0.125), beak))
	parts.append(add_cylinder("LegR", 0.011, 0.011, 0.115, 10, (0.032, 0.0, 0.125), beak))
	# Heroic standing Quero-Quero facing -Y (Godot +Z)
	parts.append(add_sphere("Torso", 0.095, 22, 16, (0, 0.012, 0.238), primary, scale=(0.86, 1.18, 0.92), rot=(0.24, 0, 0)))
	parts.append(add_sphere("BreastPatch", 0.072, 18, 12, (0, -0.048, 0.228), plumage, scale=(0.82, 0.65, 0.96), rot=(0.20, 0, 0)))
	parts.append(add_sphere("WingL", 0.056, 16, 12, (-0.078, 0.034, 0.246), slate, scale=(0.45, 1.35, 0.68), rot=(0.30, 0, -0.14)))
	parts.append(add_sphere("WingR", 0.056, 16, 12, (0.078, 0.034, 0.246), slate, scale=(0.45, 1.35, 0.68), rot=(0.30, 0, 0.14)))
	parts.append(add_box("Tail", (0.068, 0.115, 0.022), (0, 0.122, 0.195), dark, rot=(-0.48, 0, 0), bevel=0.005))
	# Head + sharp beak + signature swept crest plumes
	parts.append(add_sphere("Head", 0.060, 18, 14, (0, -0.052, 0.358), primary, scale=(0.88, 1.0, 0.95)))
	parts.append(add_cylinder("Beak", 0.004, 0.018, 0.088, 12, (0, -0.124, 0.348), beak, rot=(1.42, 0, 0)))
	parts.append(add_cylinder("Crest1", 0.003, 0.011, 0.115, 10, (0, 0.015, 0.405), dark, rot=(-0.78, 0, 0)))
	parts.append(add_cylinder("Crest2", 0.002, 0.008, 0.088, 10, (0, 0.008, 0.386), slate, rot=(-0.92, 0, 0)))
	export_glb("pawn_quero_quero.glb", [join_objects(parts, "PawnQueroQuero")])


# ---------------------------------------------------------
# 4. BOARD PROPS (Corners, Tax, Chance, 6 Companies)
# ---------------------------------------------------------
def build_prop_galpao():
	clear_scene()
	stone = make_mat("GalpaoStone", (0.34, 0.32, 0.28, 1.0), 0.72, 0.06)
	timber = make_mat("GalpaoWood", (0.42, 0.22, 0.10, 1.0), 0.48, 0.06)
	roof = make_mat("GalpaoRoof", (0.72, 0.25, 0.12, 1.0), 0.42, 0.08)
	gold = make_mat("GalpaoGold", (0.90, 0.70, 0.22, 1.0), 0.22, 0.84)
	glow = make_mat("GalpaoLantern", (1.0, 0.88, 0.48, 1.0), 0.16, 0.04, (1.0, 0.82, 0.38, 1.0), 1.8)

	parts = [
		add_box("BasePlinth", (1.08, 0.44, 0.072), (0, 0, 0.036), stone, bevel=0.010),
		add_box("PillarL", (0.115, 0.115, 0.54), (-0.36, 0, 0.34), timber, bevel=0.008),
		add_box("PillarR", (0.115, 0.115, 0.54), (0.36, 0, 0.34), timber, bevel=0.008),
		add_box("LintelBeam", (0.96, 0.155, 0.095), (0, 0, 0.58), timber, bevel=0.008),
		# Diagonal braces
		add_box("BraceL", (0.055, 0.055, 0.20), (-0.25, 0, 0.49), timber, rot=(0, -0.78, 0)),
		add_box("BraceR", (0.055, 0.055, 0.20), (0.25, 0, 0.49), timber, rot=(0, 0.78, 0)),
		# True pitched gabled roof (no shear!)
		add_gabled_roof("RoofGable", 1.12, 0.52, 0.036, 0.25, (0, 0, 0.62), roof),
		add_box("RoofRidge", (1.14, 0.045, 0.036), (0, 0, 0.875), gold, bevel=0.006),
		# Hanging brass lantern centered under beam
		add_cylinder("LanternChain", 0.010, 0.010, 0.065, 8, (0, 0, 0.50), gold),
		add_cylinder("LanternCore", 0.052, 0.042, 0.095, 8, (0, 0, 0.425), glow),
		add_cylinder("LanternCap", 0.014, 0.072, 0.042, 8, (0, 0, 0.488), gold),
	]
	export_glb("prop_galpao.glb", [join_objects(parts, "PropGalpao")])


def build_prop_20_setembro():
	"""Monument with articulated DIAGONAL RS tricolor flag split into FlagSeg0, FlagSeg1, FlagSeg2."""
	clear_scene()
	stone = make_mat("MonStone", (0.31, 0.34, 0.31, 1.0), 0.62, 0.08)
	bronze = make_mat("MonBronze", (0.74, 0.54, 0.18, 1.0), 0.26, 0.72)
	steel = make_mat("MonSteel", (0.80, 0.83, 0.86, 1.0), 0.18, 0.90)
	gold = make_mat("MonGold", (0.94, 0.76, 0.24, 1.0), 0.18, 0.88)
	rs_green = make_mat("RSGreen", (0.04, 0.44, 0.21, 1.0), 0.48, 0.04)
	rs_red = make_mat("RSRed", (0.78, 0.11, 0.16, 1.0), 0.48, 0.04)
	rs_yellow = make_mat("RSYellow", (0.96, 0.76, 0.10, 1.0), 0.44, 0.06)

	pedestal_parts = [
		add_cylinder("BaseStep1", 0.31, 0.36, 0.095, 8, (0, 0, 0.048), stone, bevel_caps=0.008),
		add_cylinder("BaseStep2", 0.20, 0.25, 0.095, 8, (0, 0, 0.140), bronze, bevel_caps=0.008),
		add_cylinder("FlagPole", 0.028, 0.040, 1.48, 16, (0, 0, 0.880), steel),
		add_torus("PoleCollar", 0.046, 0.012, 16, 8, (0, 0, 1.595), gold),
		add_sphere("FinialSphere", 0.056, 16, 12, (0, 0, 1.660), gold),
	]
	pedestal = join_objects(pedestal_parts, "MonumentPedestal")

	# Build FlagSeg0, FlagSeg1, FlagSeg2 along +X (with diagonal RS color zones!)
	# Each segment's origin is at its hinge X edge so Godot wave rotation pivots smoothly.
	flag_w = 0.84
	flag_h = 0.50
	thickness = 0.020
	seg_w = flag_w / 3.0
	flag_objs = []

	for seg_idx in range(3):
		bm = bmesh.new()
		nx = 8
		nz = 10
		x_start_global = seg_idx * seg_w
		for ix in range(nx):
			for iz in range(nz):
				u0 = (x_start_global + seg_w * (ix / nx)) / flag_w
				u1 = (x_start_global + seg_w * ((ix + 1) / nx)) / flag_w
				v0 = iz / nz
				v1 = (iz + 1) / nz
				uc = (u0 + u1) * 0.5
				vc = (v0 + v1) * 0.5
				# RS flag diagonal rule from top-left (u=0, v=1) & bottom-right:
				# Diagonal goes from bottom-left (0,0) to top-right (1,1) -> diff = v - u
				diff = vc - uc
				if diff > 0.17:
					mat_idx = 0  # Top-left triangle: Green
				elif diff < -0.17:
					mat_idx = 2  # Bottom-right triangle: Yellow
				else:
					mat_idx = 1  # Center diagonal stripe: Red

				lx0 = seg_w * (ix / nx)
				lx1 = seg_w * ((ix + 1) / nx)
				lz0 = (v0 - 0.5) * flag_h
				lz1 = (v1 - 0.5) * flag_h
				hy = thickness * 0.5
				verts = [
					bm.verts.new((lx0, -hy, lz0)), bm.verts.new((lx1, -hy, lz0)),
					bm.verts.new((lx1, -hy, lz1)), bm.verts.new((lx0, -hy, lz1)),
					bm.verts.new((lx0, hy, lz0)), bm.verts.new((lx1, hy, lz0)),
					bm.verts.new((lx1, hy, lz1)), bm.verts.new((lx0, hy, lz1)),
				]
				f1 = bm.faces.new((verts[0], verts[1], verts[2], verts[3]))
				f2 = bm.faces.new((verts[7], verts[6], verts[5], verts[4]))
				f1.material_index = mat_idx
				f2.material_index = mat_idx
				if ix == 0:
					fe = bm.faces.new((verts[4], verts[0], verts[3], verts[7]))
					fe.material_index = mat_idx
				if ix == nx - 1:
					fe = bm.faces.new((verts[1], verts[5], verts[6], verts[2]))
					fe.material_index = mat_idx
				if iz == 0:
					fe = bm.faces.new((verts[4], verts[5], verts[1], verts[0]))
					fe.material_index = mat_idx
				if iz == nz - 1:
					fe = bm.faces.new((verts[3], verts[2], verts[6], verts[7]))
					fe.material_index = mat_idx

		bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0001)
		bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
		mesh = bpy.data.meshes.new(f"FlagSeg{seg_idx}Mesh")
		bm.to_mesh(mesh)
		bm.free()
		mesh.materials.append(rs_green)
		mesh.materials.append(rs_red)
		mesh.materials.append(rs_yellow)
		seg_obj = bpy.data.objects.new(f"FlagSeg{seg_idx}", mesh)
		bpy.context.scene.collection.objects.link(seg_obj)
		seg_obj.location = (0.022 + x_start_global, 0.0, 1.33)
		flag_objs.append(seg_obj)

	export_glb("prop_20_setembro.glb", [pedestal] + flag_objs)


def build_prop_sorte_azar():
	clear_scene()
	parchment = make_mat("CardParchment", (0.95, 0.90, 0.78, 1.0), 0.42, 0.04)
	deep_green = make_mat("CardGreen", (0.06, 0.25, 0.14, 1.0), 0.34, 0.08)
	gold = make_mat("CardGold", (0.94, 0.76, 0.24, 1.0), 0.20, 0.85)

	parts = [
		add_box("Tray", (0.40, 0.28, 0.024), (0, 0, 0.012), gold, bevel=0.005),
		add_box("Stack1", (0.34, 0.22, 0.036), (0, 0, 0.042), parchment, bevel=0.005),
		add_box("Stack2", (0.34, 0.22, 0.034), (0.01, -0.01, 0.076), parchment, rot=(0, 0, 0.10), bevel=0.005),
		add_box("TopCard", (0.34, 0.22, 0.022), (-0.01, 0.01, 0.105), deep_green, rot=(0, 0, -0.14), bevel=0.004),
		add_torus("LuckyHorseShoe", 0.056, 0.012, 18, 8, (-0.01, 0.01, 0.120), gold, rot=(0, 0, -0.14)),
		add_sphere("CenterStar", 0.022, 12, 10, (-0.01, 0.01, 0.122), gold),
	]
	export_glb("prop_sorte_azar.glb", [join_objects(parts, "PropSorteAzar")])


def build_prop_imposto():
	clear_scene()
	wood = make_mat("VaultWood", (0.28, 0.16, 0.08, 1.0), 0.46, 0.06)
	brass = make_mat("VaultBrass", (0.88, 0.68, 0.20, 1.0), 0.20, 0.86)
	gold_coin = make_mat("GoldCoin", (0.96, 0.78, 0.22, 1.0), 0.18, 0.90)
	wax = make_mat("TaxWax", (0.78, 0.14, 0.18, 1.0), 0.30, 0.08)

	parts = [
		add_box("VaultBase", (0.38, 0.25, 0.12), (0, 0, 0.06), wood, bevel=0.010),
		add_box("VaultLid", (0.39, 0.26, 0.052), (0, 0, 0.146), wood, bevel=0.010),
		add_box("StrapL", (0.034, 0.27, 0.178), (-0.12, 0, 0.089), brass, bevel=0.004),
		add_box("StrapR", (0.034, 0.27, 0.178), (0.12, 0, 0.089), brass, bevel=0.004),
		add_box("LockPlate", (0.068, 0.024, 0.062), (0, -0.132, 0.118), brass, bevel=0.004),
		add_cylinder("WaxSeal", 0.044, 0.048, 0.020, 18, (0, 0.01, 0.180), wax),
	]
	for h_i in range(4):
		parts.append(add_cylinder(f"CoinA_{h_i}", 0.046, 0.046, 0.018, 18, (0.14, -0.095, 0.010 + h_i * 0.019), gold_coin))
	for h_i in range(3):
		parts.append(add_cylinder(f"CoinB_{h_i}", 0.044, 0.044, 0.018, 18, (-0.14, -0.100, 0.010 + h_i * 0.019), gold_coin))
	export_glb("prop_imposto.glb", [join_objects(parts, "PropImposto")])


def build_prop_cooperativa():
	clear_scene()
	steel = make_mat("CoopSteel", (0.80, 0.83, 0.86, 1.0), 0.24, 0.78)
	roof = make_mat("CoopRoof", (0.16, 0.42, 0.24, 1.0), 0.36, 0.14)
	gold = make_mat("CoopGold", (0.90, 0.70, 0.22, 1.0), 0.22, 0.84)

	parts = [
		add_box("Pad", (0.38, 0.22, 0.028), (0, 0, 0.014), roof, bevel=0.004),
		add_cylinder("SiloL", 0.095, 0.098, 0.25, 20, (-0.092, 0, 0.152), steel),
		add_cylinder("SiloConeL", 0.012, 0.104, 0.088, 20, (-0.092, 0, 0.318), roof),
		add_cylinder("SiloR", 0.082, 0.084, 0.21, 20, (0.095, 0, 0.132), steel),
		add_cylinder("SiloConeR", 0.010, 0.090, 0.076, 20, (0.095, 0, 0.272), roof),
		add_box("Catwalk", (0.21, 0.042, 0.026), (0, 0, 0.265), gold, bevel=0.003),
		add_torus("CoopEmblem", 0.055, 0.010, 18, 8, (-0.092, -0.096, 0.165), gold, rot=(math.pi * 0.5, 0, 0)),
	]
	export_glb("prop_companhia.glb", [join_objects(parts, "PropCooperativa")])


def build_prop_usina_jacui():
	clear_scene()
	concrete = make_mat("UsinaConcrete", (0.74, 0.76, 0.78, 1.0), 0.56, 0.06)
	steel = make_mat("UsinaSteel", (0.36, 0.42, 0.48, 1.0), 0.26, 0.76)
	water = make_mat("UsinaCyan", (0.18, 0.78, 0.96, 1.0), 0.14, 0.18, (0.20, 0.80, 1.0, 1.0), 1.4)
	gold = make_mat("UsinaGold", (0.90, 0.70, 0.22, 1.0), 0.22, 0.84)

	parts = [
		add_box("DamBase", (0.36, 0.22, 0.045), (0, 0, 0.022), concrete, bevel=0.006),
		add_cylinder("TurbineTower", 0.086, 0.118, 0.27, 22, (-0.055, 0, 0.175), concrete),
		add_torus("EnergyHalo", 0.105, 0.018, 24, 10, (-0.055, 0, 0.245), water),
		add_box("PowerHouse", (0.14, 0.15, 0.15), (0.095, 0, 0.115), steel, bevel=0.006),
		add_box("SpillwayWater", (0.16, 0.05, 0.06), (0.095, -0.095, 0.065), water, bevel=0.004),
		add_cylinder("Pylon", 0.016, 0.022, 0.13, 8, (0.095, 0.02, 0.25), gold),
	]
	export_glb("prop_usina_jacui.glb", [join_objects(parts, "PropUsinaJacui")])


def build_prop_viacao_fandangueira():
	clear_scene()
	teal = make_mat("BusTeal", (0.12, 0.52, 0.45, 1.0), 0.26, 0.22)
	cream = make_mat("BusCream", (0.96, 0.94, 0.88, 1.0), 0.28, 0.10)
	glass = make_mat("BusGlass", (0.14, 0.24, 0.34, 1.0), 0.08, 0.35)
	tire = make_mat("BusTire", (0.10, 0.11, 0.11, 1.0), 0.65, 0.05)
	gold = make_mat("BusGold", (0.94, 0.76, 0.24, 1.0), 0.20, 0.82)

	parts = [
		add_box("BusBody", (0.38, 0.165, 0.145), (0, 0, 0.108), teal, bevel=0.014),
		add_box("BusRoof", (0.35, 0.150, 0.036), (0, 0, 0.194), cream, bevel=0.008),
		add_box("LuggageRack", (0.24, 0.115, 0.018), (0.02, 0, 0.218), gold, bevel=0.003),
		add_box("WindshieldBand", (0.39, 0.172, 0.055), (0, 0, 0.138), glass, bevel=0.004),
		# Wheels (front facing -Y and sides)
		add_cylinder("WheelFL", 0.038, 0.038, 0.032, 16, (-0.11, -0.075, 0.038), tire, rot=(math.pi * 0.5, 0, 0)),
		add_cylinder("WheelRL", 0.038, 0.038, 0.032, 16, (0.11, -0.075, 0.038), tire, rot=(math.pi * 0.5, 0, 0)),
		add_cylinder("WheelFR", 0.038, 0.038, 0.032, 16, (-0.11, 0.075, 0.038), tire, rot=(math.pi * 0.5, 0, 0)),
		add_cylinder("WheelRR", 0.038, 0.038, 0.032, 16, (0.11, 0.075, 0.038), tire, rot=(math.pi * 0.5, 0, 0)),
	]
	export_glb("prop_viacao_fandangueira.glb", [join_objects(parts, "PropViacao")])


def build_prop_expresso_minuano():
	clear_scene()
	burgundy = make_mat("TrainRed", (0.56, 0.12, 0.18, 1.0), 0.28, 0.24)
	iron = make_mat("TrainIron", (0.16, 0.18, 0.20, 1.0), 0.34, 0.72)
	gold = make_mat("TrainGold", (0.90, 0.70, 0.22, 1.0), 0.20, 0.86)
	lamp = make_mat("TrainLamp", (1.0, 0.88, 0.48, 1.0), 0.15, 0.05, (1.0, 0.82, 0.38, 1.0), 1.6)

	parts = [
		add_box("TrackBed", (0.44, 0.20, 0.022), (0, 0, 0.011), iron, bevel=0.004),
		add_box("Chassis", (0.38, 0.145, 0.055), (0, 0, 0.050), iron, bevel=0.006),
		add_cylinder("Boiler", 0.068, 0.068, 0.23, 20, (-0.055, 0, 0.138), burgundy, rot=(0, math.pi * 0.5, 0)),
		add_box("Cab", (0.135, 0.152, 0.180), (0.115, 0, 0.165), burgundy, bevel=0.008),
		add_box("CabRoof", (0.155, 0.168, 0.024), (0.115, 0, 0.262), gold, bevel=0.004),
		add_cylinder("Smokestack", 0.034, 0.024, 0.105, 14, (-0.120, 0, 0.235), iron),
		add_cylinder("HeadLamp", 0.024, 0.024, 0.022, 14, (-0.175, 0, 0.142), lamp, rot=(0, math.pi * 0.5, 0)),
		add_cylinder("CowCatcher", 0.020, 0.072, 0.068, 4, (-0.195, 0, 0.055), gold, rot=(0, math.pi * 0.25, 0)),
	]
	export_glb("prop_expresso_minuano.glb", [join_objects(parts, "PropExpresso")])


def build_prop_estaleiro_rio_grande():
	clear_scene()
	navy = make_mat("ShipNavy", (0.10, 0.22, 0.38, 1.0), 0.32, 0.22)
	white = make_mat("ShipWhite", (0.95, 0.96, 0.97, 1.0), 0.28, 0.08)
	crimson = make_mat("ShipRed", (0.82, 0.16, 0.18, 1.0), 0.30, 0.12)
	gold = make_mat("ShipGold", (0.90, 0.70, 0.22, 1.0), 0.20, 0.85)
	glass = make_mat("ShipGlass", (0.20, 0.65, 0.88, 1.0), 0.10, 0.30)

	# Tapered cargo hull
	parts = [
		add_hipped_roof("Hull", 0.36, 0.13, 0.44, 0.17, 0.095, (0, 0, 0.004), navy),
		add_box("DeckStrip", (0.40, 0.155, 0.018), (0, 0, 0.105), crimson, bevel=0.003),
		add_box("Bridge", (0.16, 0.125, 0.110), (-0.06, 0, 0.165), white, bevel=0.006),
		add_box("BridgeGlass", (0.168, 0.132, 0.036), (-0.06, 0, 0.190), glass),
		add_cylinder("Funnel", 0.028, 0.036, 0.135, 16, (0.065, 0, 0.180), crimson),
		add_torus("FunnelBand", 0.032, 0.007, 16, 8, (0.065, 0, 0.222), gold),
		add_box("ContainerCargo", (0.11, 0.105, 0.065), (0.115, 0, 0.145), gold, bevel=0.004),
	]
	export_glb("prop_estaleiro_rio_grande.glb", [join_objects(parts, "PropEstaleiro")])


def build_prop_aeroporto():
	clear_scene()
	concrete = make_mat("AirConcrete", (0.86, 0.88, 0.90, 1.0), 0.38, 0.10)
	glass = make_mat("AirGlass", (0.22, 0.76, 0.96, 1.0), 0.10, 0.28, (0.18, 0.68, 0.92, 1.0), 0.65)
	gold = make_mat("AirGold", (0.90, 0.70, 0.22, 1.0), 0.20, 0.85)
	beacon = make_mat("AirBeacon", (1.0, 0.26, 0.22, 1.0), 0.20, 0.10, (1.0, 0.20, 0.18, 1.0), 1.8)

	parts = [
		add_cylinder("TowerBase", 0.11, 0.13, 0.040, 16, (0, 0, 0.020), gold, bevel_caps=0.005),
		add_cylinder("TowerShaft", 0.056, 0.088, 0.245, 12, (0, 0, 0.160), concrete),
		add_cylinder("ObsDeckGlass", 0.125, 0.084, 0.095, 12, (0, 0, 0.325), glass),
		add_cylinder("RoofCap", 0.132, 0.136, 0.030, 12, (0, 0, 0.388), gold, bevel_caps=0.004),
		add_cylinder("RadarDome", 0.015, 0.046, 0.055, 16, (0, 0, 0.425), concrete),
		add_cylinder("Antenna", 0.004, 0.007, 0.095, 8, (0, 0, 0.495), gold),
		add_sphere("BeaconLight", 0.016, 12, 10, (0, 0, 0.548), beacon),
	]
	export_glb("prop_aeroporto.glb", [join_objects(parts, "PropAeroporto")])


def _parse_only_filter():
	if "--" not in sys.argv:
		return None
	args = sys.argv[sys.argv.index("--") + 1:]
	for i, arg in enumerate(args):
		if arg == "--only" and i + 1 < len(args):
			return args[i + 1].strip()
	return None


def main():
	builders = [
		("casa_campeira", build_casa_campeira),
		("estancia_hotel", build_estancia_hotel),
		("dado_pampa", build_dado_pampa),
		("pawn_cuia", build_pawn_cuia),
		("pawn_chapeu", build_pawn_chapeu),
		("pawn_cavalo", build_pawn_cavalo),
		("pawn_espeto", build_pawn_espeto),
		("pawn_facao", build_pawn_facao),
		("pawn_quero_quero", build_pawn_quero_quero),
		("prop_galpao", build_prop_galpao),
		("prop_20_setembro", build_prop_20_setembro),
		("prop_sorte_azar", build_prop_sorte_azar),
		("prop_imposto", build_prop_imposto),
		("prop_cooperativa", build_prop_cooperativa),
		("prop_usina_jacui", build_prop_usina_jacui),
		("prop_viacao_fandangueira", build_prop_viacao_fandangueira),
		("prop_expresso_minuano", build_prop_expresso_minuano),
		("prop_estaleiro_rio_grande", build_prop_estaleiro_rio_grande),
		("prop_aeroporto", build_prop_aeroporto),
	]
	only_name = _parse_only_filter()
	ran = 0
	for name, fn in builders:
		if only_name and only_name != name:
			continue
		fn()
		ran += 1
	print(f"[BLENDER QA] Generated {ran} GLB asset(s) in {MODELS_DIR}")


if __name__ == "__main__":
	main()
