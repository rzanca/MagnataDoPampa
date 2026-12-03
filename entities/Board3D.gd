extends Node2D

signal tile_clicked(tile_index: int)
signal dice_clicked
signal hop_step_played

@export var viewport_position: Vector2 = Vector2(18.0, 18.0)
@export var viewport_size: Vector2 = Vector2(1426.0, 1044.0)

# Casas mais profundas radialmente (2.75 vs 2.0 anterior) e centro proporcionalmente mais compacto
const CORNER_SIZE: float = 2.75
const STEP_SIZE: float = 1.0
const BOARD_TOTAL_SIZE: float = CORNER_SIZE * 2.0 + STEP_SIZE * 9.0 # 14.5
const BOARD_HALF: float = BOARD_TOTAL_SIZE * 0.5 # 7.25
const TILE_GAP: float = 0.11
const TILE_HEIGHT: float = 0.20
const TILE_TOP_Y: float = 0.10
const STRIPE_THICK: float = 0.22
const JAIL_TILE_INDEX: int = 10
const JAIL_CELL_LOCAL_OFFSET: Vector3 = Vector3(0.36, 0.0, -0.34)

const ISO_CAM_POS: Vector3 = Vector3(8.4, 15.8, 12.8)
const ISO_CAM_TARGET: Vector3 = Vector3(0.0, -0.15, 0.15)
const ISO_CAM_OFFSET: Vector3 = ISO_CAM_POS - ISO_CAM_TARGET
const DEFAULT_CAM_YAW_DEG: float = 33.58
const DEFAULT_CAM_PITCH_DEG: float = 46.4
const ISO_CAM_DIST: float = 21.95
const ISO_CAM_SIZE: float = 16.4
const TOP_CAM_POS: Vector3 = Vector3(0.0, 20.0, 0.001)
const TOP_CAM_SIZE: float = 15.35
const MIN_ZOOM_SCALE: float = 0.44
const MAX_ZOOM_SCALE: float = 1.45
const PAN_MAX_RADIUS: float = 6.5

const TILE_DEFAULT_BG: Color = Color("#151F1A")
const TILE_HOVER_BG: Color = Color("#25392E")
const TILE_MORTGAGED_BG: Color = Color("#241B1C")
const TILE_SPECIAL_BG: Color = Color("#18211C")
const TILE_COMPANY_BG: Color = Color("#13232C")
const TILE_ART_NORMAL_TINT: Color = Color(1.0, 1.0, 1.0, 1.0)
const TILE_ART_HOVER_TINT: Color = Color(1.18, 1.18, 1.10, 1.0)
const TILE_ART_MORTGAGED_TINT: Color = Color(0.46, 0.43, 0.40, 1.0)

const TOKEN_COLORS: Array[Color] = [
	Color("#E11D48"),
	Color("#10B981"),
	Color("#FACC15"),
	Color("#2563EB"),
	Color("#C026D3"),
	Color("#F1F5F9")
]

var _frame_panel: PanelContainer
var _viewport_container: SubViewportContainer
var _sub_viewport: SubViewport
var _world_root: Node3D
var _env_outer_root: Node3D
var _camera: Camera3D
var _board_root: Node3D
var _tokens_root: Node3D
var _center_root: Node3D
var _fx_root: Node3D
var _scene_env: Environment = null
var _sun_light: DirectionalLight3D = null
var _fill_light: DirectionalLight3D = null
var _felt_mat: StandardMaterial3D = null
var _lamp_glow_mats: Array[StandardMaterial3D] = []
var _season_tween: Tween = null
var _applied_season_id: String = "__init__"

var _tiles_cache: Array[Dictionary] = []
var _tile_bounds_xz: Array[Rect2] = []
var _tile_centers_3d: Array[Vector3] = []
var _tile_base_materials: Array[StandardMaterial3D] = []
var _tile_art_materials: Dictionary[int, StandardMaterial3D] = {}
var _tile_default_colors: Array[Color] = []
var _owner_overlays: Dictionary[int, Node3D] = {}
var _building_overlays: Dictionary[int, Node3D] = {}
var _tile_value_labels: Dictionary[int, Label3D] = {}
var _tile_base_font_sizes: Dictionary[int, int] = {}
var _owners_cache: Dictionary[int, int] = {}
var _buildings_cache: Dictionary[int, int] = {}
var _last_building_levels: Dictionary[int, int] = {}
var _mortgaged_cache: Dictionary[int, bool] = {}
var _board_built: bool = false
var _group_tiles_cache: Dictionary[String, Array] = {}
var _prev_owner_sig: Dictionary[int, String] = {}
var _prev_building_sig: Dictionary[int, int] = {}

var _player_colors: Dictionary[int, Color] = {}
var _player_teams: Dictionary[int, Dictionary] = {}
var _token_nodes: Dictionary[int, Node3D] = {}
var _token_sculpts: Dictionary[int, Node3D] = {}
var _model_scene_cache: Dictionary[String, PackedScene] = {}
var _token_medallions: Dictionary[int, Node3D] = {}
var _token_stems: Dictionary[int, MeshInstance3D] = {}
var _token_halos: Dictionary[int, MeshInstance3D] = {}
var _token_jail_rings: Dictionary[int, MeshInstance3D] = {}
var _jailed_player_ids: Array[int] = []
var _active_player_id: int = -1
var _halo_tween: Tween = null
var _total_players_count: int = 0

var _flag_segments: Array[Node3D] = []
var _jail_beacon_mat: StandardMaterial3D = null
var _go_jail_spinner: Node3D = null
var _ambient_time: float = 0.0

const DICE_REST_Y: float = 0.41
const DICE_MIN_SEPARATION_XZ: float = 0.92
const DICE_DECK_CENTER_XZ: Vector2 = Vector2(1.52, 0.90)
const DICE_DECK_CLEARANCE_XZ: float = 1.65

var _dice_nodes: Array[Node3D] = []
var _dice_roll_tween: Tween = null
var _deck_root: Node3D
var _anim_card_node: Node3D
var _anim_card_label: Label3D

var _is_2d_view: bool = false
var _camera_follow_enabled: bool = true
var _user_overrode_move_camera: bool = false
var _user_zoom_scale: float = 1.0
var _user_pan_offset: Vector3 = Vector3.ZERO
var _cam_yaw_deg: float = DEFAULT_CAM_YAW_DEG
var _cam_pitch_deg: float = DEFAULT_CAM_PITCH_DEG
var _is_panning_camera: bool = false
var _is_orbiting_camera: bool = false
var _pan_last_mouse_pos: Vector2 = Vector2.ZERO
var _orbit_last_mouse_pos: Vector2 = Vector2.ZERO
var _graphics_quality: String = "high"
var _left_press_pos: Vector2 = Vector2.ZERO
var _left_press_moved: bool = false
var _had_multitouch: bool = false
var _touch_points: Dictionary[int, Vector2] = {}
var _pinch_prev_dist: float = 0.0
var _hovered_tile: int = -1
var _anim_token: int = 0
var _moving_player_id: int = -1
var _latest_players_snapshot: Array[Dictionary] = []
var _camera_tween: Tween = null
var _camera_return_tween: Tween = null
var _token_pose_tweens: Array[Tween] = []
var _active_tweens: Array[Tween] = []
var _bold_font: SystemFont = null

func _ready() -> void:
	_bold_font = SystemFont.new()
	_bold_font.font_names = PackedStringArray(["Segoe UI", "Arial", "Liberation Sans", "sans-serif"])
	_bold_font.font_weight = 800
	_build_viewport_shell()
	_setup_scene_lighting_and_camera()

func _process(delta: float) -> void:
	_ambient_time += delta
	# Ondulação suave da Bandeira do Rio Grande do Sul na casa 20 de Setembro
	for i: int in range(_flag_segments.size()):
		var seg: Node3D = _flag_segments[i]
		if seg == null or not is_instance_valid(seg):
			continue
		var phase: float = _ambient_time * 3.1 - float(i) * 0.85
		var amp: float = 4.2 + float(i) * 2.2
		seg.rotation_degrees.y = sin(phase) * amp
		seg.rotation_degrees.z = cos(phase * 0.7) * (1.2 + float(i) * 0.5)

	# Giroflex sutil no canto Vá pro Xadrez
	if _go_jail_spinner != null and is_instance_valid(_go_jail_spinner):
		_go_jail_spinner.rotation_degrees.y = fmod(_ambient_time * 135.0, 360.0)

	# Destaque pulsante no sinalizador da cela e nos peões presos no Xadrez
	var has_jailed: bool = not _jailed_player_ids.is_empty()
	var pulse_01: float = 0.5 + 0.5 * sin(_ambient_time * 4.4)
	if _jail_beacon_mat != null:
		_jail_beacon_mat.emission_energy_multiplier = (0.35 + pulse_01 * 1.15) if has_jailed else 0.08
	if has_jailed:
		var ring_scale_xz: float = 0.96 + pulse_01 * 0.12
		for pid: int in _jailed_player_ids:
			var j_ring: MeshInstance3D = _token_jail_rings.get(pid, null)
			if j_ring != null and is_instance_valid(j_ring) and j_ring.visible:
				j_ring.scale = Vector3(ring_scale_xz, 0.30, ring_scale_xz)

func _build_viewport_shell() -> void:
	_frame_panel = PanelContainer.new()
	_frame_panel.position = viewport_position
	_frame_panel.size = viewport_size

	var frame_style: StyleBoxFlat = StyleBoxFlat.new()
	frame_style.bg_color = Color("#0F1813")
	frame_style.border_color = Color("#D4AF37")
	frame_style.set_border_width_all(2)
	frame_style.set_corner_radius_all(12)
	_frame_panel.add_theme_stylebox_override("panel", frame_style)
	add_child(_frame_panel)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 4)
	margin.add_theme_constant_override("margin_right", 4)
	margin.add_theme_constant_override("margin_top", 4)
	margin.add_theme_constant_override("margin_bottom", 4)
	_frame_panel.add_child(margin)

	_viewport_container = SubViewportContainer.new()
	_viewport_container.stretch = true
	_viewport_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_viewport_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_viewport_container.mouse_filter = Control.MOUSE_FILTER_STOP
	_viewport_container.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_viewport_container.gui_input.connect(_on_viewport_gui_input)
	_viewport_container.mouse_exited.connect(_on_viewport_mouse_exited)
	margin.add_child(_viewport_container)

	_sub_viewport = SubViewport.new()
	_sub_viewport.size = Vector2i(maxi(320, roundi(viewport_size.x - 8.0)), maxi(240, roundi(viewport_size.y - 8.0)))
	_sub_viewport.own_world_3d = true
	_sub_viewport.handle_input_locally = false
	_sub_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	set_graphics_quality(_graphics_quality)
	_viewport_container.add_child(_sub_viewport)

	_world_root = Node3D.new()
	_world_root.name = "WorldRoot"
	_sub_viewport.add_child(_world_root)

	_env_outer_root = Node3D.new()
	_env_outer_root.name = "OuterGalpaoEnvironment"
	_world_root.add_child(_env_outer_root)

	_board_root = Node3D.new()
	_board_root.name = "BoardTiles"
	_world_root.add_child(_board_root)

	_center_root = Node3D.new()
	_center_root.name = "CenterPieces"
	_world_root.add_child(_center_root)

	_tokens_root = Node3D.new()
	_tokens_root.name = "Tokens"
	_world_root.add_child(_tokens_root)

	_fx_root = Node3D.new()
	_fx_root.name = "BoardFX"
	_world_root.add_child(_fx_root)

func is_board_built() -> bool:
	return _board_built

func set_rendering_active(active: bool) -> void:
	set_process(active)
	if _sub_viewport != null and is_instance_valid(_sub_viewport):
		_sub_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED

func _setup_scene_lighting_and_camera() -> void:
	var env_node: WorldEnvironment = WorldEnvironment.new()
	_scene_env = Environment.new()
	var sky_mat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#1A2D23")
	sky_mat.sky_horizon_color = Color("#2C3B2D")
	sky_mat.ground_bottom_color = Color("#0D1510")
	sky_mat.ground_horizon_color = Color("#18251C")
	sky_mat.sun_angle_max = 22.0
	var env_sky: Sky = Sky.new()
	env_sky.sky_material = sky_mat
	_scene_env.sky = env_sky
	_scene_env.background_mode = Environment.BG_COLOR
	_scene_env.background_color = Color("#0D1510")
	_scene_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_scene_env.ambient_light_color = Color("#DCE6DF")
	_scene_env.ambient_light_energy = 0.72
	_scene_env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env_node.environment = _scene_env
	_world_root.add_child(env_node)

	_sun_light = DirectionalLight3D.new()
	_sun_light.light_energy = 1.05
	_sun_light.light_color = Color("#FFF7E6")
	_sun_light.shadow_enabled = true
	_sun_light.rotation_degrees = Vector3(-54.0, 34.0, 0.0)
	_world_root.add_child(_sun_light)

	_fill_light = DirectionalLight3D.new()
	_fill_light.light_energy = 0.35
	_fill_light.light_color = Color("#B7E4C7")
	_fill_light.shadow_enabled = false
	_fill_light.rotation_degrees = Vector3(-35.0, -135.0, 0.0)
	_world_root.add_child(_fill_light)

	_build_outer_3d_environment()

	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.near = 0.5
	_camera.far = 90.0
	_camera.current = true
	_world_root.add_child(_camera)
	_apply_camera_pose_immediate(false)

func _build_outer_3d_environment() -> void:
	if _env_outer_root == null:
		return
	for ch: Node in _env_outer_root.get_children():
		ch.queue_free()
	_lamp_glow_mats.clear()

	# Chão do Pampa e pranchado de madeira campeira sob a mesa
	var pasture_mat: StandardMaterial3D = _make_material(Color("#122419"), 0.92, 0.0)
	var stone_mat: StandardMaterial3D = _make_material(Color("#363D38"), 0.80, 0.05)
	var plank_a_mat: StandardMaterial3D = _make_material(Color("#3D281A"), 0.72, 0.04)
	var plank_b_mat: StandardMaterial3D = _make_material(Color("#322014"), 0.74, 0.04)
	var iron_mat: StandardMaterial3D = _make_material(Color("#1B2124"), 0.38, 0.65)
	var brass_mat: StandardMaterial3D = _make_material(Color("#D4AF37"), 0.28, 0.78)
	var ceramic_mat: StandardMaterial3D = _make_material(Color("#2E6F5E"), 0.36, 0.12)
	var silver_mat: StandardMaterial3D = _make_material(Color("#D5DEE6"), 0.22, 0.85)
	var leather_mat: StandardMaterial3D = _make_material(Color("#5C331D"), 0.58, 0.08)

	var ground_mesh: MeshInstance3D = MeshInstance3D.new()
	var ground_box: BoxMesh = BoxMesh.new()
	ground_box.size = Vector3(54.0, 0.24, 54.0)
	ground_mesh.mesh = ground_box
	ground_mesh.position = Vector3(0.0, -0.78, 0.0)
	ground_mesh.material_override = pasture_mat
	_env_outer_root.add_child(ground_mesh)

	# Coxilhas estilizadas no horizonte distante fora da mesa
	var hill_mat: StandardMaterial3D = _make_material(Color("#183324"), 0.88, 0.0)
	var hill_positions: Array[Vector3] = [
		Vector3(-15.5, -0.65, -14.5),
		Vector3(-4.0, -0.65, -17.5),
		Vector3(10.5, -0.65, -16.0),
		Vector3(-17.0, -0.65, 2.0),
		Vector3(16.5, -0.65, -5.0)
	]
	for hp: Vector3 in hill_positions:
		var h_cyl: CylinderMesh = CylinderMesh.new()
		h_cyl.top_radius = 2.8
		h_cyl.bottom_radius = 6.2
		h_cyl.height = 1.65
		h_cyl.radial_segments = 16
		_add_mesh_part(_env_outer_root, h_cyl, hp, hill_mat, Vector3.ZERO, Vector3(1.4, 0.75, 1.1))

	# Mesa rústica de galpão em tábuas alternadas ao redor do tabuleiro
	var deck_rim: BoxMesh = BoxMesh.new()
	deck_rim.size = Vector3(23.6, 0.20, 23.6)
	_add_mesh_part(_env_outer_root, deck_rim, Vector3(0.0, -0.58, 0.0), stone_mat)

	var plank_count: int = 10
	var plank_span: float = 22.8
	var plank_w: float = plank_span / float(plank_count)
	for i: int in range(plank_count):
		var px: float = -plank_span * 0.5 + plank_w * (float(i) + 0.5)
		var plank_m: BoxMesh = BoxMesh.new()
		plank_m.size = Vector3(plank_w - 0.07, 0.14, plank_span)
		var p_mat: StandardMaterial3D = plank_a_mat if (i % 2 == 0) else plank_b_mat
		_add_mesh_part(_env_outer_root, plank_m, Vector3(px, -0.44, 0.0), p_mat)

	# Frisos laterais de vigas de madeira da mesa do galpão
	for rail_z: float in [-11.55, 11.55]:
		var beam_x: BoxMesh = BoxMesh.new()
		beam_x.size = Vector3(23.6, 0.24, 0.45)
		_add_mesh_part(_env_outer_root, beam_x, Vector3(0.0, -0.38, rail_z), plank_b_mat)
	for rail_x: float in [-11.55, 11.55]:
		var beam_z: BoxMesh = BoxMesh.new()
		beam_z.size = Vector3(0.45, 0.24, 23.6)
		_add_mesh_part(_env_outer_root, beam_z, Vector3(rail_x, -0.38, 0.0), plank_b_mat)

	# 4 Lampiões coloniais nos cantos externos da mesa (fora da área clicável)
	var lantern_corners: Array[Vector3] = [
		Vector3(-9.35, -0.37, -9.35),
		Vector3(9.35, -0.37, -9.35),
		Vector3(-9.35, -0.37, 9.35),
		Vector3(9.35, -0.37, 9.35)
	]
	for lc: Vector3 in lantern_corners:
		var post_root: Node3D = Node3D.new()
		post_root.position = lc
		_env_outer_root.add_child(post_root)

		var plinth_m: CylinderMesh = CylinderMesh.new()
		plinth_m.top_radius = 0.26
		plinth_m.bottom_radius = 0.34
		plinth_m.height = 0.14
		plinth_m.radial_segments = 12
		_add_mesh_part(post_root, plinth_m, Vector3(0.0, 0.07, 0.0), stone_mat)

		var pole_m: CylinderMesh = CylinderMesh.new()
		pole_m.top_radius = 0.075
		pole_m.bottom_radius = 0.095
		pole_m.height = 0.95
		pole_m.radial_segments = 10
		_add_mesh_part(post_root, pole_m, Vector3(0.0, 0.56, 0.0), iron_mat)

		var glow_mat: StandardMaterial3D = _make_vivid_material(Color("#FFCA68"), 0.20, 0.06, 0.92)
		_lamp_glow_mats.append(glow_mat)
		var lamp_core: CylinderMesh = CylinderMesh.new()
		lamp_core.top_radius = 0.16
		lamp_core.bottom_radius = 0.13
		lamp_core.height = 0.26
		lamp_core.radial_segments = 8
		_add_mesh_part(post_root, lamp_core, Vector3(0.0, 1.15, 0.0), glow_mat)

		var cap_cone: CylinderMesh = CylinderMesh.new()
		cap_cone.top_radius = 0.03
		cap_cone.bottom_radius = 0.24
		cap_cone.height = 0.16
		cap_cone.radial_segments = 8
		_add_mesh_part(post_root, cap_cone, Vector3(0.0, 1.34, 0.0), iron_mat)

	# Adereço 1: Bandeja de Mate & Garrafa Térmica na asa esquerda da mesa
	var mate_tray: Node3D = Node3D.new()
	mate_tray.position = Vector3(-9.45, -0.37, 2.35)
	mate_tray.rotation_degrees = Vector3(0.0, 18.0, 0.0)
	_env_outer_root.add_child(mate_tray)

	var tray_board: BoxMesh = BoxMesh.new()
	tray_board.size = Vector3(1.55, 0.08, 1.12)
	_add_mesh_part(mate_tray, tray_board, Vector3(0.0, 0.04, 0.0), leather_mat)

	var thermos_body: CylinderMesh = CylinderMesh.new()
	thermos_body.top_radius = 0.22
	thermos_body.bottom_radius = 0.24
	thermos_body.height = 0.88
	thermos_body.radial_segments = 20
	_add_mesh_part(mate_tray, thermos_body, Vector3(-0.34, 0.48, -0.10), ceramic_mat)

	var thermos_cap: CylinderMesh = CylinderMesh.new()
	thermos_cap.top_radius = 0.18
	thermos_cap.bottom_radius = 0.22
	thermos_cap.height = 0.18
	_add_mesh_part(mate_tray, thermos_cap, Vector3(-0.34, 1.00, -0.10), silver_mat)

	var cuia_side: SphereMesh = SphereMesh.new()
	cuia_side.radius = 0.17
	cuia_side.height = 0.30
	_add_mesh_part(mate_tray, cuia_side, Vector3(0.28, 0.22, 0.18), plank_a_mat)
	var bomba_side: CylinderMesh = CylinderMesh.new()
	bomba_side.top_radius = 0.018
	bomba_side.bottom_radius = 0.018
	bomba_side.height = 0.36
	_add_mesh_part(mate_tray, bomba_side, Vector3(0.35, 0.40, 0.18), silver_mat, Vector3(0.0, 0.0, -24.0))

	# Pilhas de moedas PILA decorativas fora do tabuleiro
	var coin_mesh: CylinderMesh = CylinderMesh.new()
	coin_mesh.top_radius = 0.14
	coin_mesh.bottom_radius = 0.14
	coin_mesh.height = 0.045
	for c_h: int in range(4):
		_add_mesh_part(mate_tray, coin_mesh, Vector3(0.42, 0.10 + float(c_h) * 0.048, -0.26), brass_mat)

	# Adereço 2: Baú de Escrituras & Ouro na asa direita da mesa
	var chest_node: Node3D = Node3D.new()
	chest_node.position = Vector3(9.45, -0.37, -3.40)
	chest_node.rotation_degrees = Vector3(0.0, -22.0, 0.0)
	_env_outer_root.add_child(chest_node)

	var chest_box: BoxMesh = BoxMesh.new()
	chest_box.size = Vector3(1.22, 0.56, 0.86)
	_add_mesh_part(chest_node, chest_box, Vector3(0.0, 0.28, 0.0), leather_mat)
	var chest_lid: CylinderMesh = CylinderMesh.new()
	chest_lid.top_radius = 0.43
	chest_lid.bottom_radius = 0.43
	chest_lid.height = 1.22
	chest_lid.radial_segments = 14
	_add_mesh_part(chest_node, chest_lid, Vector3(0.0, 0.56, 0.0), plank_a_mat, Vector3(0.0, 0.0, 90.0))
	var chest_lock: BoxMesh = BoxMesh.new()
	chest_lock.size = Vector3(0.18, 0.20, 0.08)
	_add_mesh_part(chest_node, chest_lock, Vector3(0.0, 0.50, 0.44), brass_mat)

func apply_season_visuals(season_id: String, animate: bool = true) -> void:
	if season_id == _applied_season_id:
		return
	_applied_season_id = season_id

	var target_sun_col: Color = Color("#FFF7E6")
	var target_sun_energy: float = 1.05
	var target_fill_col: Color = Color("#B7E4C7")
	var target_ambient_col: Color = Color("#DCE6DF")
	var target_ambient_energy: float = 0.74
	var target_bg_col: Color = Color("#0D1510")
	var target_felt_col: Color = Color("#152A1E")
	var target_lamp_energy: float = 0.92

	match season_id:
		"PRIMAVERA":
			target_sun_col = Color("#FFF9EA")
			target_sun_energy = 1.08
			target_fill_col = Color("#A8F0C6")
			target_ambient_col = Color("#DCF2E4")
			target_ambient_energy = 0.78
			target_bg_col = Color("#0D1812")
			target_felt_col = Color("#163222")
			target_lamp_energy = 0.85
		"VERAO":
			target_sun_col = Color("#FFE6AD")
			target_sun_energy = 1.18
			target_fill_col = Color("#F5D88C")
			target_ambient_col = Color("#EDE6CF")
			target_ambient_energy = 0.82
			target_bg_col = Color("#12170E")
			target_felt_col = Color("#1B331C")
			target_lamp_energy = 0.80
		"OUTONO":
			target_sun_col = Color("#FFC68A")
			target_sun_energy = 1.02
			target_fill_col = Color("#E89B6C")
			target_ambient_col = Color("#E2D4C5")
			target_ambient_energy = 0.72
			target_bg_col = Color("#15120D")
			target_felt_col = Color("#212B19")
			target_lamp_energy = 1.15
		"INVERNO":
			target_sun_col = Color("#D6EBFF")
			target_sun_energy = 0.94
			target_fill_col = Color("#8EC5EA")
			target_ambient_col = Color("#C2D8EB")
			target_ambient_energy = 0.68
			target_bg_col = Color("#0B1319")
			target_felt_col = Color("#12262A")
			target_lamp_energy = 1.38

	if _season_tween != null and _season_tween.is_valid():
		_season_tween.kill()
	if not animate or not is_inside_tree():
		if _sun_light != null:
			_sun_light.light_color = target_sun_col
			_sun_light.light_energy = target_sun_energy
		if _fill_light != null:
			_fill_light.light_color = target_fill_col
		if _scene_env != null:
			_scene_env.ambient_light_color = target_ambient_col
			_scene_env.ambient_light_energy = target_ambient_energy
			_scene_env.background_color = target_bg_col
		if _felt_mat != null:
			_felt_mat.albedo_color = target_felt_col
		for lm: StandardMaterial3D in _lamp_glow_mats:
			if lm != null:
				lm.emission_energy_multiplier = target_lamp_energy
		return

	_season_tween = create_tween()
	_season_tween.set_parallel(true)
	_season_tween.set_trans(Tween.TRANS_SINE)
	_season_tween.set_ease(Tween.EASE_IN_OUT)
	if _sun_light != null:
		_season_tween.tween_property(_sun_light, "light_color", target_sun_col, 0.75)
		_season_tween.tween_property(_sun_light, "light_energy", target_sun_energy, 0.75)
	if _fill_light != null:
		_season_tween.tween_property(_fill_light, "light_color", target_fill_col, 0.75)
	if _scene_env != null:
		_season_tween.tween_property(_scene_env, "ambient_light_color", target_ambient_col, 0.75)
		_season_tween.tween_property(_scene_env, "ambient_light_energy", target_ambient_energy, 0.75)
		_season_tween.tween_property(_scene_env, "background_color", target_bg_col, 0.75)
	if _felt_mat != null:
		_season_tween.tween_property(_felt_mat, "albedo_color", target_felt_col, 0.75)
	for lm: StandardMaterial3D in _lamp_glow_mats:
		if lm != null:
			_season_tween.tween_property(lm, "emission_energy_multiplier", target_lamp_energy, 0.75)

func set_graphics_quality(quality_id: String) -> void:
	_graphics_quality = quality_id if (quality_id == "low" or quality_id == "medium" or quality_id == "high") else "high"
	if _sub_viewport == null:
		return
	match _graphics_quality:
		"low":
			_sub_viewport.msaa_3d = Viewport.MSAA_DISABLED
			_sub_viewport.scaling_3d_scale = 0.78
		"medium":
			_sub_viewport.msaa_3d = Viewport.MSAA_2X
			_sub_viewport.scaling_3d_scale = 0.90
		_:
			_sub_viewport.msaa_3d = Viewport.MSAA_4X
			_sub_viewport.scaling_3d_scale = 1.0

func _get_iso_orbit_offset() -> Vector3:
	var yaw_rad: float = deg_to_rad(_cam_yaw_deg)
	var pitch_rad: float = deg_to_rad(_cam_pitch_deg)
	var horiz: float = cos(pitch_rad) * ISO_CAM_DIST
	return Vector3(
		sin(yaw_rad) * horiz,
		sin(pitch_rad) * ISO_CAM_DIST,
		cos(yaw_rad) * horiz
	)

func _get_iso_quaternion() -> Quaternion:
	var off: Vector3 = _get_iso_orbit_offset()
	var t: Transform3D = Transform3D(Basis.IDENTITY, off).looking_at(Vector3.ZERO, Vector3.UP)
	return t.basis.get_rotation_quaternion()

func _get_top_quaternion() -> Quaternion:
	var q_top: Quaternion = Quaternion.from_euler(Vector3(-PI * 0.5, 0.0, 0.0))
	return q_top

func _get_medallion_iso_quaternion() -> Quaternion:
	var q_yaw: Quaternion = Quaternion(Vector3.UP, deg_to_rad(33.5))
	var q_tilt: Quaternion = Quaternion(Vector3.RIGHT, deg_to_rad(42.0))
	return q_yaw * q_tilt

func _kill_token_pose_tweens() -> void:
	for tw: Tween in _token_pose_tweens:
		if tw != null and tw.is_valid():
			tw.kill()
	_token_pose_tweens.clear()

func _sync_token_medallions_to_camera(to_2d: bool, animate: bool) -> void:
	_kill_token_pose_tweens()
	var target_pos: Vector3 = Vector3(0.0, 0.115, 0.0) if to_2d else Vector3(0.0, 0.39, 0.0)
	var target_quat: Quaternion = Quaternion.IDENTITY if to_2d else _get_medallion_iso_quaternion()
	var target_scale: Vector3 = Vector3(0.95, 0.95, 0.95) if to_2d else Vector3(1.06, 1.06, 1.06)
	var target_stem_scale: Vector3 = Vector3(0.01, 0.01, 0.01) if to_2d else Vector3.ONE

	for pid: int in _token_medallions.keys():
		var med: Node3D = _token_medallions[pid]
		var stem: MeshInstance3D = _token_stems.get(pid, null)
		var sculpt: Node3D = _token_sculpts.get(pid, null)
		var has_sculpt: bool = (sculpt != null and is_instance_valid(sculpt))
		if med == null or not is_instance_valid(med):
			continue
		if has_sculpt:
			sculpt.visible = not to_2d
		if not animate or not is_inside_tree():
			med.position = target_pos
			med.quaternion = target_quat
			med.scale = target_scale
			med.visible = to_2d or not has_sculpt
			if stem != null and is_instance_valid(stem):
				stem.scale = target_stem_scale
				stem.visible = (not to_2d) and not has_sculpt
		else:
			med.visible = to_2d or not has_sculpt
			if stem != null and is_instance_valid(stem):
				stem.visible = (not to_2d) and not has_sculpt
			var tw: Tween = create_tween()
			_token_pose_tweens.append(tw)
			tw.set_parallel(true)
			tw.set_trans(Tween.TRANS_CUBIC)
			tw.set_ease(Tween.EASE_IN_OUT)
			tw.tween_property(med, "position", target_pos, 0.42)
			tw.tween_property(med, "quaternion", target_quat, 0.42)
			tw.tween_property(med, "scale", target_scale, 0.42)
			if stem != null and is_instance_valid(stem) and not has_sculpt:
				tw.tween_property(stem, "scale", target_stem_scale, 0.36)

func set_viewport_rect(rect: Rect2) -> void:
	viewport_position = rect.position
	viewport_size = Vector2(maxf(320.0, rect.size.x), maxf(240.0, rect.size.y))
	if _frame_panel != null:
		_frame_panel.position = viewport_position
		_frame_panel.size = viewport_size
	if _sub_viewport != null and (_viewport_container == null or not _viewport_container.stretch):
		var target_w: int = maxi(320, roundi(viewport_size.x - 8.0))
		var target_h: int = maxi(240, roundi(viewport_size.y - 8.0))
		if _sub_viewport.size.x != target_w or _sub_viewport.size.y != target_h:
			_sub_viewport.size = Vector2i(target_w, target_h)
	if _camera != null and (_camera_tween == null or not _camera_tween.is_valid()):
		_camera.size = _get_effective_cam_size(_is_2d_view)

func _get_unscaled_cam_size(to_2d: bool) -> float:
	var aspect: float = 1.36
	if viewport_size.y > 0.0:
		aspect = maxf(320.0, viewport_size.x - 8.0) / maxf(240.0, viewport_size.y - 8.0)
	elif _sub_viewport != null and _sub_viewport.size.y > 0:
		aspect = float(_sub_viewport.size.x) / float(_sub_viewport.size.y)
	if to_2d:
		return maxf(TOP_CAM_SIZE, 15.6 / maxf(0.55, aspect))
	return maxf(ISO_CAM_SIZE, 20.8 / maxf(0.55, aspect))

func _get_effective_cam_size(to_2d: bool) -> float:
	return _get_unscaled_cam_size(to_2d) * clampf(_user_zoom_scale, MIN_ZOOM_SCALE, MAX_ZOOM_SCALE)

func _get_camera_base_pos(to_2d: bool) -> Vector3:
	if to_2d:
		return TOP_CAM_POS + _user_pan_offset
	return ISO_CAM_TARGET + _get_iso_orbit_offset() + _user_pan_offset

func _apply_camera_pose_immediate(to_2d: bool) -> void:
	_is_2d_view = to_2d
	if _env_outer_root != null:
		_env_outer_root.visible = not to_2d
	if _camera == null:
		return
	if to_2d:
		_camera.position = _get_camera_base_pos(true)
		_camera.quaternion = _get_top_quaternion()
		_camera.size = _get_effective_cam_size(true)
	else:
		_camera.position = _get_camera_base_pos(false)
		_camera.quaternion = _get_iso_quaternion()
		_camera.size = _get_effective_cam_size(false)
	_sync_token_medallions_to_camera(to_2d, false)

func is_2d_camera_active() -> bool:
	return _is_2d_view

func _kill_camera_tweens() -> void:
	if _camera_tween != null and _camera_tween.is_valid():
		_camera_tween.kill()
	_camera_tween = null
	if _camera_return_tween != null and _camera_return_tween.is_valid():
		_camera_return_tween.kill()
	_camera_return_tween = null

func is_camera_follow_enabled() -> bool:
	return _camera_follow_enabled

func set_camera_follow_enabled(enabled: bool) -> void:
	_camera_follow_enabled = enabled
	if not _camera_follow_enabled:
		reset_camera_framing(true)

func toggle_camera_follow() -> bool:
	set_camera_follow_enabled(not _camera_follow_enabled)
	return _camera_follow_enabled

func _take_manual_camera_control() -> void:
	if _moving_player_id >= 0 and not _user_overrode_move_camera and not _is_2d_view and _camera != null:
		var current_pan: Vector3 = _camera.position - _get_iso_orbit_offset() - ISO_CAM_TARGET
		_user_pan_offset = Vector3(
			clampf(current_pan.x, -PAN_MAX_RADIUS, PAN_MAX_RADIUS),
			0.0,
			clampf(current_pan.z, -PAN_MAX_RADIUS, PAN_MAX_RADIUS)
		)
		var base_sz: float = maxf(0.1, _get_unscaled_cam_size(false))
		_user_zoom_scale = clampf(_camera.size / base_sz, MIN_ZOOM_SCALE, MAX_ZOOM_SCALE)
		_user_overrode_move_camera = true
	_kill_camera_tweens()

func reset_camera_framing(animate: bool = true) -> void:
	if _moving_player_id >= 0:
		_user_overrode_move_camera = true
	_user_zoom_scale = 1.0
	_user_pan_offset = Vector3.ZERO
	_cam_yaw_deg = DEFAULT_CAM_YAW_DEG
	_cam_pitch_deg = DEFAULT_CAM_PITCH_DEG
	_is_panning_camera = false
	_is_orbiting_camera = false
	set_camera_2d_mode(_is_2d_view, animate)

func orbit_camera_by(delta_yaw_deg: float, delta_pitch_deg: float, animate: bool = false) -> void:
	if _moving_player_id >= 0:
		_user_overrode_move_camera = true
	if _is_2d_view:
		_is_2d_view = false
		if _env_outer_root != null:
			_env_outer_root.visible = true
	_cam_yaw_deg = fposmod(_cam_yaw_deg + delta_yaw_deg, 360.0)
	_cam_pitch_deg = clampf(_cam_pitch_deg + delta_pitch_deg, 28.0, 76.0)
	if _camera == null:
		return
	var target_pos: Vector3 = _get_camera_base_pos(false)
	var target_quat: Quaternion = _get_iso_quaternion()
	if not animate or not is_inside_tree():
		_kill_camera_tweens()
		_camera.position = target_pos
		_camera.quaternion = target_quat
		_camera.size = _get_effective_cam_size(false)
		return
	_kill_camera_tweens()
	_camera_tween = create_tween()
	_camera_tween.set_parallel(true)
	_camera_tween.set_trans(Tween.TRANS_CUBIC)
	_camera_tween.set_ease(Tween.EASE_OUT)
	_camera_tween.tween_property(_camera, "position", target_pos, 0.24)
	_camera_tween.tween_property(_camera, "quaternion", target_quat, 0.24)

func rotate_camera_step(delta_yaw_deg: float) -> void:
	orbit_camera_by(delta_yaw_deg, 0.0, true)

func get_camera_yaw_deg() -> float:
	return _cam_yaw_deg

func get_user_zoom_scale() -> float:
	return _user_zoom_scale

func get_user_pan_offset() -> Vector3:
	return _user_pan_offset

func zoom_in() -> void:
	zoom_camera(0.86, true)

func zoom_out() -> void:
	zoom_camera(1.16, true)

func zoom_camera(factor: float, animate: bool = true) -> void:
	_take_manual_camera_control()
	_user_zoom_scale = clampf(_user_zoom_scale * factor, MIN_ZOOM_SCALE, MAX_ZOOM_SCALE)
	if _camera == null:
		return
	var target_size: float = _get_effective_cam_size(_is_2d_view)
	if not animate or not is_inside_tree():
		_camera.size = target_size
		return
	_camera_tween = create_tween()
	_camera_tween.set_trans(Tween.TRANS_SINE)
	_camera_tween.set_ease(Tween.EASE_OUT)
	_camera_tween.tween_property(_camera, "size", target_size, 0.16)

func pan_camera_by_screen_delta(screen_delta: Vector2) -> void:
	if _camera == null or screen_delta.length_squared() < 0.01:
		return
	_take_manual_camera_control()
	var view_h: float = maxf(240.0, viewport_size.y)
	var world_per_px: float = _camera.size / view_h
	var cam_right: Vector3 = _camera.global_basis.x
	cam_right.y = 0.0
	cam_right = cam_right.normalized() if cam_right.length_squared() > 0.0001 else Vector3.RIGHT
	var cam_down: Vector3 = -_camera.global_basis.y
	cam_down.y = 0.0
	if cam_down.length_squared() < 0.0001:
		cam_down = Vector3(0.0, 0.0, 1.0)
	else:
		cam_down = cam_down.normalized()
	var move_xz: Vector3 = (-cam_right * screen_delta.x - cam_down * screen_delta.y) * world_per_px
	_user_pan_offset = Vector3(
		clampf(_user_pan_offset.x + move_xz.x, -PAN_MAX_RADIUS, PAN_MAX_RADIUS),
		0.0,
		clampf(_user_pan_offset.z + move_xz.z, -PAN_MAX_RADIUS, PAN_MAX_RADIUS)
	)
	_camera.position = _get_camera_base_pos(_is_2d_view)

func _focus_camera_on_world_pos(world_pos: Vector3, zoom_factor: float = 0.50, duration: float = 0.22) -> void:
	if _is_2d_view or not _camera_follow_enabled or _camera == null or not is_inside_tree():
		return
	_kill_camera_tweens()
	# Foco aproximado acompanhando o peão sem perder a leitura do lance
	var damped_x: float = clampf(world_pos.x * 0.80, -5.2, 5.2)
	var damped_z: float = clampf(world_pos.z * 0.80, -5.2, 5.2)
	var focus_target: Vector3 = Vector3(damped_x, ISO_CAM_TARGET.y, damped_z + 0.15)
	var cam_dest: Vector3 = focus_target + _get_iso_orbit_offset()
	var cam_size: float = _get_effective_cam_size(false) * clampf(zoom_factor, 0.44, 1.0)

	_camera_tween = create_tween()
	_camera_tween.set_parallel(true)
	_camera_tween.set_trans(Tween.TRANS_SINE)
	_camera_tween.set_ease(Tween.EASE_OUT)
	_camera_tween.tween_property(_camera, "position", cam_dest, duration)
	_camera_tween.tween_property(_camera, "size", cam_size, duration)

func _schedule_camera_overview_return(delay_sec: float = 0.55) -> void:
	if _is_2d_view or _camera == null or not is_inside_tree():
		return
	if _camera_return_tween != null and _camera_return_tween.is_valid():
		_camera_return_tween.kill()
	var target_size: float = _get_effective_cam_size(false)
	var target_pos: Vector3 = _get_camera_base_pos(false)
	_camera_return_tween = create_tween()
	_camera_return_tween.tween_interval(delay_sec)
	_camera_return_tween.tween_callback(func() -> void:
		if _is_2d_view or _camera == null or not is_inside_tree():
			return
		if _camera_tween != null and _camera_tween.is_valid():
			_camera_tween.kill()
		_camera_tween = create_tween()
		_camera_tween.set_parallel(true)
		_camera_tween.set_trans(Tween.TRANS_CUBIC)
		_camera_tween.set_ease(Tween.EASE_IN_OUT)
		_camera_tween.tween_property(_camera, "position", target_pos, 0.52)
		_camera_tween.tween_property(_camera, "size", target_size, 0.52)
	)

func set_camera_2d_mode(to_2d: bool, animate: bool = true) -> void:
	if _moving_player_id >= 0:
		_user_overrode_move_camera = true
	_is_2d_view = to_2d
	if _env_outer_root != null:
		_env_outer_root.visible = not to_2d
	if _camera == null:
		return
	_kill_camera_tweens()
	if not animate:
		_apply_camera_pose_immediate(to_2d)
		return

	var target_pos: Vector3 = _get_camera_base_pos(to_2d)
	var target_quat: Quaternion = _get_top_quaternion() if to_2d else _get_iso_quaternion()
	var target_size: float = _get_effective_cam_size(to_2d)

	_camera_tween = create_tween()
	_camera_tween.set_parallel(true)
	_camera_tween.set_trans(Tween.TRANS_CUBIC)
	_camera_tween.set_ease(Tween.EASE_IN_OUT)
	_camera_tween.tween_property(_camera, "position", target_pos, 0.45)
	_camera_tween.tween_property(_camera, "quaternion", target_quat, 0.45)
	_camera_tween.tween_property(_camera, "size", target_size, 0.45)
	_sync_token_medallions_to_camera(to_2d, true)

func toggle_camera_view() -> bool:
	set_camera_2d_mode(not _is_2d_view, true)
	return _is_2d_view

## Foca suavemente a câmera 3D no peão do jogador especificado (usado no Modo Espectador).
func focus_on_player(player_id: int, animate: bool = true) -> bool:
	var token_node: Node3D = _token_nodes.get(player_id, null)
	if token_node == null or not is_instance_valid(token_node) or not token_node.visible:
		return false
	if _is_2d_view:
		set_camera_2d_mode(false, animate)
	_camera_follow_enabled = true
	set_active_player(player_id)
	_focus_camera_on_world_pos(token_node.position, 0.58, 0.35 if animate else 0.01)
	return true

## Libera o acompanhamento automático de peão e restaura o enquadramento livre para o espectador.
func set_spectator_free_camera() -> void:
	_camera_follow_enabled = false
	reset_camera_framing(true)

func _clear_tactical_ping_fx() -> void:
	if _fx_root == null or not is_instance_valid(_fx_root):
		return
	for fx_child: Node in _fx_root.get_children():
		if fx_child != null and is_instance_valid(fx_child) and fx_child.is_in_group("tactical_ping_fx"):
			if not fx_child.is_queued_for_deletion():
				fx_child.queue_free()

func cancel_animations() -> void:
	_anim_token += 1
	_moving_player_id = -1
	_latest_players_snapshot.clear()
	_kill_camera_tweens()
	for tw: Tween in _active_tweens:
		if tw != null and tw.is_valid():
			tw.kill()
	_active_tweens.clear()
	if _halo_tween != null and _halo_tween.is_valid():
		_halo_tween.kill()
	_halo_tween = null
	if _dice_roll_tween != null and _dice_roll_tween.is_valid():
		_dice_roll_tween.kill()
	_dice_roll_tween = null
	_clear_tactical_ping_fx()
	if _fx_root != null:
		for fx_child: Node in _fx_root.get_children():
			if fx_child != null and is_instance_valid(fx_child) and not fx_child.is_queued_for_deletion():
				fx_child.queue_free()
	_apply_camera_pose_immediate(_is_2d_view)
	if _anim_card_node != null:
		_anim_card_node.visible = false

func reset_board_state() -> void:
	cancel_animations()
	_clear_tactical_ping_fx()
	set_active_player(-1)
	for token: Node3D in _token_nodes.values():
		if token != null and is_instance_valid(token):
			token.queue_free()
	_token_nodes.clear()
	_token_sculpts.clear()
	_token_medallions.clear()
	_token_stems.clear()
	_token_halos.clear()
	_token_jail_rings.clear()
	_jailed_player_ids.clear()
	_player_colors.clear()
	_last_building_levels.clear()
	_prev_owner_sig.clear()
	_prev_building_sig.clear()
	_total_players_count = 0
	var empty_owners: Dictionary[int, int] = {}
	var empty_mortgaged: Dictionary[int, bool] = {}
	var empty_buildings: Dictionary[int, int] = {}
	update_ownership(empty_owners, empty_mortgaged)
	update_buildings(empty_buildings)
	reset_camera_framing(false)

func _instantiate_glb_model(res_path: String) -> Node3D:
	if not ResourceLoader.exists(res_path):
		return null
	var scene: PackedScene = _model_scene_cache.get(res_path, null)
	if scene == null:
		var loaded: Resource = load(res_path)
		if loaded is PackedScene:
			scene = loaded as PackedScene
			_model_scene_cache[res_path] = scene
	if scene == null:
		return null
	var inst: Node = scene.instantiate()
	if inst is Node3D:
		return inst as Node3D
	if inst != null:
		inst.queue_free()
	return null

func _tint_glb_material(node: Node, target_mat_substr: String, mat_override: Material) -> void:
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.mesh != null:
			var surf_count: int = mi.mesh.get_surface_count()
			for s_idx: int in range(surf_count):
				var sm: Material = mi.get_active_material(s_idx)
				if sm != null and target_mat_substr in sm.resource_name:
					mi.set_surface_override_material(s_idx, mat_override)
	for child: Node in node.get_children():
		_tint_glb_material(child, target_mat_substr, mat_override)

func _register_tween(tw: Tween) -> void:
	var alive: Array[Tween] = []
	for existing: Tween in _active_tweens:
		if existing != null and existing.is_valid():
			alive.append(existing)
	alive.append(tw)
	_active_tweens = alive

func _make_material(col: Color, roughness: float = 0.65, metallic: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(col.r, col.g, col.b, alpha)
	mat.roughness = roughness
	mat.metallic = metallic
	if alpha < 0.99:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat

func _make_vivid_material(col: Color, roughness: float = 0.28, metallic: float = 0.12, emission_energy: float = 0.14) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = roughness
	mat.metallic = metallic
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = emission_energy
	return mat

func _boost_vivid_color(col: Color) -> Color:
	return Color.from_hsv(col.h, minf(1.0, col.s * 1.18 + 0.06), minf(1.0, col.v * 1.08 + 0.05))

func _prepare_board_shell(tiles: Array[Dictionary]) -> void:
	cancel_animations()
	_board_built = false
	for child: Node in _board_root.get_children():
		child.queue_free()
	for child: Node in _center_root.get_children():
		child.queue_free()

	_tiles_cache = tiles.duplicate(true)
	_tile_bounds_xz.clear()
	_tile_centers_3d.clear()
	_tile_base_materials.clear()
	_tile_art_materials.clear()
	_tile_default_colors.clear()
	_owner_overlays.clear()
	_building_overlays.clear()
	_tile_value_labels.clear()
	_tile_base_font_sizes.clear()
	_owners_cache.clear()
	_buildings_cache.clear()
	_mortgaged_cache.clear()
	_group_tiles_cache.clear()
	_prev_owner_sig.clear()
	_prev_building_sig.clear()
	_flag_segments.clear()
	_jail_beacon_mat = null
	_go_jail_spinner = null
	_hovered_tile = -1

	for i: int in range(_tiles_cache.size()):
		var t_meta: Dictionary = _tiles_cache[i]
		if str(t_meta.get("type", "")) != "PROPERTY":
			continue
		var g_name: String = str(t_meta.get("group", ""))
		if g_name == "":
			continue
		if not _group_tiles_cache.has(g_name):
			_group_tiles_cache[g_name] = []
		_group_tiles_cache[g_name].append(i)

	# Moldura externa de madeira nobre escura
	var table_mesh: MeshInstance3D = MeshInstance3D.new()
	var table_box: BoxMesh = BoxMesh.new()
	table_box.size = Vector3(BOARD_TOTAL_SIZE + 0.55, 0.36, BOARD_TOTAL_SIZE + 0.55)
	table_mesh.mesh = table_box
	table_mesh.position = Vector3(0.0, -0.22, 0.0)
	table_mesh.material_override = _make_material(Color("#2B1F16"), 0.72, 0.05)
	_board_root.add_child(table_mesh)

	# Leito escuro sob as casas para ressaltar os frisos/gaps de separação entre blocos
	var groove_bed: MeshInstance3D = MeshInstance3D.new()
	var groove_box: BoxMesh = BoxMesh.new()
	groove_box.size = Vector3(BOARD_TOTAL_SIZE + 0.06, 0.08, BOARD_TOTAL_SIZE + 0.06)
	groove_bed.mesh = groove_box
	groove_bed.position = Vector3(0.0, -0.02, 0.0)
	groove_bed.material_override = _make_material(Color("#0F1512"), 0.85, 0.02)
	_board_root.add_child(groove_bed)

	# Feltro central proporcionalmente mais compacto (9.0 x 9.0 dentro de 14.5 x 14.5)
	var center_span: float = BOARD_TOTAL_SIZE - CORNER_SIZE * 2.0
	var felt_mesh: MeshInstance3D = MeshInstance3D.new()
	var felt_box: BoxMesh = BoxMesh.new()
	felt_box.size = Vector3(center_span - 0.16, 0.14, center_span - 0.16)
	felt_mesh.mesh = felt_box
	felt_mesh.position = Vector3(0.0, 0.0, 0.0)
	_felt_mat = _make_material(Color("#152A1E"), 0.85, 0.0)
	felt_mesh.material_override = _felt_mat
	_board_root.add_child(felt_mesh)
	var cur_s: String = _applied_season_id
	_applied_season_id = "__reapply__"
	apply_season_visuals("" if cur_s == "__init__" else cur_s, false)

	# Moldura dourada elegante contornando o centro reduzido
	_add_gold_center_frame(center_span - 0.50)

	# Título central harmonizado no espaço superior do feltro
	var center_title: Label3D = Label3D.new()
	center_title.text = "MAGNATA DO PAMPA\nESTÂNCIA & NEGÓCIOS • RS"
	if _bold_font != null:
		center_title.font = _bold_font
	_configure_crisp_label3d(center_title, 52, 0.0098, 7)
	center_title.modulate = Color("#F5D06F")
	center_title.outline_modulate = Color("#09110D")
	center_title.position = Vector3(0.0, 0.088, -2.92)
	center_title.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_board_root.add_child(center_title)

	# Brasão oficial central em medalhão embutido sobre o feltro
	if ResourceLoader.exists("res://assets/brand/magnata_emblem.png"):
		var emblem_tex: Texture2D = load("res://assets/brand/magnata_emblem.png") as Texture2D
		if emblem_tex != null:
			var rim_mesh: MeshInstance3D = MeshInstance3D.new()
			var rim_cyl: CylinderMesh = CylinderMesh.new()
			rim_cyl.top_radius = 1.24
			rim_cyl.bottom_radius = 1.28
			rim_cyl.height = 0.022
			rim_cyl.radial_segments = 36
			rim_mesh.mesh = rim_cyl
			rim_mesh.position = Vector3(0.0, 0.078, -0.92)
			rim_mesh.material_override = _make_material(Color("#D4AF37"), 0.32, 0.55)
			_board_root.add_child(rim_mesh)

			var disc_mesh: MeshInstance3D = MeshInstance3D.new()
			var disc_plane: PlaneMesh = PlaneMesh.new()
			disc_plane.size = Vector2(2.22, 2.22)
			disc_mesh.mesh = disc_plane
			disc_mesh.position = Vector3(0.0, 0.092, -0.92)
			var emb_mat: StandardMaterial3D = StandardMaterial3D.new()
			emb_mat.albedo_texture = emblem_tex
			emb_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			emb_mat.roughness = 0.42
			emb_mat.metallic = 0.08
			disc_mesh.material_override = emb_mat
			_board_root.add_child(disc_mesh)

func _build_board_tile_chunk(tiles: Array[Dictionary], start_idx: int, end_idx: int) -> void:
	var clamped_end: int = mini(end_idx, tiles.size())
	for i: int in range(start_idx, clamped_end):
		var rect_xz: Rect2 = _get_tile_rect_xz(i)
		_tile_bounds_xz.append(rect_xz)
		var cx: float = rect_xz.position.x + rect_xz.size.x * 0.5
		var cz: float = rect_xz.position.y + rect_xz.size.y * 0.5
		_tile_centers_3d.append(Vector3(cx, TILE_TOP_Y, cz))

		var tile_node: Node3D = _create_tile_3d(i, rect_xz, tiles[i])
		_board_root.add_child(tile_node)

func _finalize_board_shell() -> void:
	_build_center_dice()
	_build_center_chance_deck()
	_board_built = true

func build_board(tiles: Array[Dictionary]) -> void:
	_prepare_board_shell(tiles)
	_build_board_tile_chunk(tiles, 0, tiles.size())
	_finalize_board_shell()

func build_board_async(tiles: Array[Dictionary], progress_cb: Callable = Callable()) -> void:
	_prepare_board_shell(tiles)
	if progress_cb.is_valid():
		progress_cb.call(0.18, "Preparando mesa de madeira nobre e feltro do Galpão...")
	var tree: SceneTree = get_tree()
	if tree != null and is_inside_tree():
		await tree.process_frame

	var total: int = tiles.size()
	var chunk_size: int = 10
	var idx: int = 0
	while idx < total:
		var next_idx: int = mini(idx + chunk_size, total)
		_build_board_tile_chunk(tiles, idx, next_idx)
		idx = next_idx
		if progress_cb.is_valid():
			var frac: float = float(idx) / float(maxi(1, total))
			progress_cb.call(0.22 + frac * 0.62, "Erguendo querências e monumentos (%d/%d)..." % [idx, total])
		if idx < total and tree != null and is_inside_tree():
			await tree.process_frame

	_finalize_board_shell()
	if progress_cb.is_valid():
		progress_cb.call(0.90, "Posicionando dados campeiros e baralho de Sorte/Revés...")
	if tree != null and is_inside_tree():
		await tree.process_frame

func _add_gold_center_frame(span: float) -> void:
	var half_s: float = span * 0.5
	var thickness: float = 0.08
	var gold_mat: StandardMaterial3D = _make_material(Color("#D4AF37"), 0.35, 0.45)
	var bars: Array[Dictionary] = [
		{ "pos": Vector3(0.0, 0.08, -half_s), "size": Vector3(span, 0.03, thickness) },
		{ "pos": Vector3(0.0, 0.08, half_s), "size": Vector3(span, 0.03, thickness) },
		{ "pos": Vector3(-half_s, 0.08, 0.0), "size": Vector3(thickness, 0.03, span) },
		{ "pos": Vector3(half_s, 0.08, 0.0), "size": Vector3(thickness, 0.03, span) }
	]
	for b: Dictionary in bars:
		var m: MeshInstance3D = MeshInstance3D.new()
		var bx: BoxMesh = BoxMesh.new()
		bx.size = b["size"]
		m.mesh = bx
		m.position = b["pos"]
		m.material_override = gold_mat
		_board_root.add_child(m)

func _get_tile_rect_xz(index: int) -> Rect2:
	if index == 0:
		return Rect2(BOARD_HALF - CORNER_SIZE, BOARD_HALF - CORNER_SIZE, CORNER_SIZE, CORNER_SIZE)
	elif index < 10:
		var k: float = float(index)
		var x: float = BOARD_HALF - CORNER_SIZE - k * STEP_SIZE
		return Rect2(x, BOARD_HALF - CORNER_SIZE, STEP_SIZE, CORNER_SIZE)
	elif index == 10:
		return Rect2(-BOARD_HALF, BOARD_HALF - CORNER_SIZE, CORNER_SIZE, CORNER_SIZE)
	elif index < 20:
		var k: float = float(index - 10)
		var z: float = BOARD_HALF - CORNER_SIZE - k * STEP_SIZE
		return Rect2(-BOARD_HALF, z, CORNER_SIZE, STEP_SIZE)
	elif index == 20:
		return Rect2(-BOARD_HALF, -BOARD_HALF, CORNER_SIZE, CORNER_SIZE)
	elif index < 30:
		var k: float = float(index - 20)
		var x: float = -BOARD_HALF + CORNER_SIZE + (k - 1.0) * STEP_SIZE
		return Rect2(x, -BOARD_HALF, STEP_SIZE, CORNER_SIZE)
	elif index == 30:
		return Rect2(BOARD_HALF - CORNER_SIZE, -BOARD_HALF, CORNER_SIZE, CORNER_SIZE)
	else:
		var k: float = float(index - 30)
		var z: float = -BOARD_HALF + CORNER_SIZE + (k - 1.0) * STEP_SIZE
		return Rect2(BOARD_HALF - CORNER_SIZE, z, CORNER_SIZE, STEP_SIZE)

func _try_load_tile_art(art_id: String) -> Texture2D:
	if art_id == "":
		return null
	var extensions: Array[String] = ["png", "webp", "svg"]
	for ext: String in extensions:
		var path: String = "res://assets/tiles/%s.%s" % [art_id, ext]
		if ResourceLoader.exists(path):
			var loaded: Resource = ResourceLoader.load(path)
			if loaded is Texture2D:
				return loaded as Texture2D
		var abs_path: String = ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_path):
			var img: Image = Image.load_from_file(abs_path)
			if img != null and not img.is_empty():
				return ImageTexture.create_from_image(img)
	return null

func _short_board_name(tile_data: Dictionary) -> String:
	var art_id: String = str(tile_data.get("art_id", ""))
	match art_id:
		"tile_galpao_central":
			return "PARTIDA"
		"tile_xadrez":
			return "XADREZ"
		"tile_feriadao_20_setembro":
			return "20 DE SETEMBRO"
		"tile_va_para_xadrez":
			return "VÁ PRO XADREZ"
		"tile_sorte_ou_azar":
			return "Sorte / Azar"
		"tile_imposto_erva_mate":
			return "Imp. Erva-Mate"
		"tile_taxa_churrasco":
			return "Taxa Churrasco"
		"comp_usina_jacui":
			return "Usina Jacuí"
		"comp_viacao_fandangueira":
			return "V. Fandangueira"
		"comp_estaleiro_rio_grande":
			return "Estaleiro RG"
		"comp_cooperativa_agricola":
			return "Coop. Agrícola"
		"comp_aeroporto_salgado_filho":
			return "Aeroporto POA"
		"prop_beco_do_chimarrao":
			return "Beco Chimarrão"
		"prop_vila_da_bombacha":
			return "Vila Bombacha"
		"prop_passo_do_quero_quero":
			return "Quero-Quero"
		"prop_rincao_da_coxilha":
			return "Rincão Coxilha"
		"prop_estancia_do_guapo":
			return "Estância Guapo"
		"prop_vale_dos_vinhedos":
			return "Vale Vinhedos"
		"prop_canion_itaimbezinho":
			return "Itaimbezinho"
		"prop_missoes_jesuiticas":
			return "Missões"
		"prop_fronteira_da_paz":
			return "Fronteira Paz"
		"prop_parque_da_redencao":
			return "Redenção"
		"prop_cascata_do_caracol":
			return "Cascata Caracol"
		"prop_praia_do_cassino":
			return "Praia Cassino"
		"prop_guarita_de_torres":
			return "Guarita Torres"
		"prop_cais_embarcadero":
			return "Embarcadero"
		"prop_moinhos_de_vento":
			return "Moinhos Vento"
		"prop_estancia_real_do_pampa":
			return "Estância Real"
		_:
			return str(tile_data.get("name", ""))

func _configure_crisp_label3d(lbl: Label3D, base_font_sz: int, base_pixel_sz: float, outline_sz: int = 8) -> void:
	# Dobra a densidade de texels e usa filtragem anisotrópica para eliminar serrilhado no tabuleiro 3D
	lbl.font_size = base_font_sz * 2
	lbl.pixel_size = base_pixel_sz * 0.5
	lbl.outline_size = outline_sz * 2
	lbl.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	lbl.alpha_cut = Label3D.ALPHA_CUT_DISABLED
	lbl.render_priority = 2

func _compute_tile_art_and_label_layout(tile_idx: int, has_stripe: bool, tile_w: float, tile_d: float) -> Dictionary:
	# Layout full-bleed sem distorção de proporção: arte de corpo inteiro, friso fino de grupo e tipografia ampla em alto contraste
	if tile_idx == 0 or tile_idx == 10 or tile_idx == 20 or tile_idx == 30:
		return {
			"is_corner": true,
			"art_size": Vector2(tile_w, tile_d),
			"art_pos": Vector3(0.0, TILE_TOP_Y + 0.005, 0.0),
			"name_pos": Vector3(0.0, TILE_TOP_Y + 0.022, tile_d * 0.5 - 0.27),
			"price_pos": Vector3(0.0, TILE_TOP_Y + 0.022, tile_d * 0.5 - 0.14),
			"lbl_width": tile_w - 0.16,
			"name_font_size": 38,
			"name_pixel_size": 0.0056,
			"price_font_size": 34,
			"price_pixel_size": 0.0056
		}
	if tile_idx < 10:
		# Base (0.89 x 2.64): faixa fina [-1.32..-1.10], arte full-bleed [-1.10..+0.20], rodapé escuro [+0.20..+1.32]
		var art_h: float = 1.30 if has_stripe else 1.44
		var art_z: float = (-tile_d * 0.5 + STRIPE_THICK + art_h * 0.5) if has_stripe else (-tile_d * 0.5 + art_h * 0.5)
		return {
			"is_corner": false,
			"art_size": Vector2(tile_w, art_h),
			"art_pos": Vector3(0.0, TILE_TOP_Y + 0.005, art_z),
			"name_pos": Vector3(0.0, TILE_TOP_Y + 0.020, 0.46 if has_stripe else 0.42),
			"price_pos": Vector3(0.0, TILE_TOP_Y + 0.020, 0.92 if has_stripe else 0.90),
			"lbl_width": tile_w - 0.05,
			"name_font_size": 27,
			"name_pixel_size": 0.0052,
			"price_font_size": 35,
			"price_pixel_size": 0.0056
		}
	if tile_idx < 20:
		# Esquerda (2.64 x 0.89): arte full-bleed à esquerda, painel escuro amplo de texto e faixa fina à direita
		var art_w: float = 1.18 if has_stripe else 1.26
		var art_x: float = -tile_w * 0.5 + art_w * 0.5
		return {
			"is_corner": false,
			"art_size": Vector2(art_w, tile_d),
			"art_pos": Vector3(art_x, TILE_TOP_Y + 0.005, 0.0),
			"name_pos": Vector3(0.48 if has_stripe else 0.63, TILE_TOP_Y + 0.020, -0.19),
			"price_pos": Vector3(0.48 if has_stripe else 0.63, TILE_TOP_Y + 0.020, 0.23),
			"lbl_width": 1.16 if has_stripe else 1.28,
			"name_font_size": 28,
			"name_pixel_size": 0.0053,
			"price_font_size": 36,
			"price_pixel_size": 0.0056
		}
	if tile_idx < 30:
		# Topo (0.89 x 2.64): arte full-bleed no topo [-1.32..-0.08], rodapé escuro [-0.08..+1.10], faixa fina [+1.10..+1.32]
		var art_h: float = 1.24 if has_stripe else 1.38
		var art_z: float = -tile_d * 0.5 + art_h * 0.5
		return {
			"is_corner": false,
			"art_size": Vector2(tile_w, art_h),
			"art_pos": Vector3(0.0, TILE_TOP_Y + 0.005, art_z),
			"name_pos": Vector3(0.0, TILE_TOP_Y + 0.020, 0.26 if has_stripe else 0.42),
			"price_pos": Vector3(0.0, TILE_TOP_Y + 0.020, 0.76 if has_stripe else 0.92),
			"lbl_width": tile_w - 0.05,
			"name_font_size": 27,
			"name_pixel_size": 0.0052,
			"price_font_size": 35,
			"price_pixel_size": 0.0056
		}
	# Direita (2.64 x 0.89): faixa fina à esquerda, painel escuro amplo de texto e arte full-bleed à direita
	var art_w_r: float = 1.18 if has_stripe else 1.26
	var art_x_r: float = tile_w * 0.5 - art_w_r * 0.5
	return {
		"is_corner": false,
		"art_size": Vector2(art_w_r, tile_d),
		"art_pos": Vector3(art_x_r, TILE_TOP_Y + 0.005, 0.0),
		"name_pos": Vector3(-0.48 if has_stripe else -0.63, TILE_TOP_Y + 0.020, -0.19),
		"price_pos": Vector3(-0.48 if has_stripe else -0.63, TILE_TOP_Y + 0.020, 0.23),
		"lbl_width": 1.16 if has_stripe else 1.28,
		"name_font_size": 28,
		"name_pixel_size": 0.0053,
		"price_font_size": 36,
		"price_pixel_size": 0.0056
	}

func _create_tile_3d(tile_idx: int, rect_xz: Rect2, tile_data: Dictionary) -> Node3D:
	var root: Node3D = Node3D.new()
	var cx: float = rect_xz.position.x + rect_xz.size.x * 0.5
	var cz: float = rect_xz.position.y + rect_xz.size.y * 0.5
	root.position = Vector3(cx, 0.0, cz)

	var tile_type: String = str(tile_data.get("type", ""))
	var is_corner: bool = (tile_idx == 0 or tile_idx == 10 or tile_idx == 20 or tile_idx == 30)
	var base_color: Color = TILE_DEFAULT_BG
	if tile_type == "COMPANY":
		base_color = TILE_COMPANY_BG
	elif tile_type != "PROPERTY":
		base_color = TILE_SPECIAL_BG

	var base_mat: StandardMaterial3D = _make_material(base_color, 0.72, 0.04)
	_tile_base_materials.append(base_mat)
	_tile_default_colors.append(base_color)

	# Gap visual nítido entre casas adjacentes (TILE_GAP = 0.11)
	var tile_w: float = maxf(0.2, rect_xz.size.x - TILE_GAP)
	var tile_d: float = maxf(0.2, rect_xz.size.y - TILE_GAP)

	# Plinto inferior escuro discreto (nos cantos fica rente ao bloco para zero borda branca/clara)
	var bevel: MeshInstance3D = MeshInstance3D.new()
	var bevel_box: BoxMesh = BoxMesh.new()
	var bevel_expand: float = 0.0 if is_corner else 0.02
	bevel_box.size = Vector3(tile_w + bevel_expand, TILE_HEIGHT * 0.55, tile_d + bevel_expand)
	bevel.mesh = bevel_box
	bevel.position = Vector3(0.0, -TILE_HEIGHT * 0.22, 0.0)
	bevel.material_override = _make_material(Color("#0E1511"), 0.82, 0.05)
	root.add_child(bevel)

	var slab: MeshInstance3D = MeshInstance3D.new()
	var slab_box: BoxMesh = BoxMesh.new()
	slab_box.size = Vector3(tile_w, TILE_HEIGHT, tile_d)
	slab.mesh = slab_box
	slab.position = Vector3(0.0, 0.0, 0.0)
	slab.material_override = base_mat
	root.add_child(slab)

	var color_hex: String = str(tile_data.get("color", ""))
	var has_stripe: bool = (color_hex != "")
	var layout: Dictionary = _compute_tile_art_and_label_layout(tile_idx, has_stripe, tile_w, tile_d)

	# Arte temática full-bleed com recorte central proporcional (sem esticar/distorcer a textura 1:1)
	var art_tex: Texture2D = _try_load_tile_art(str(tile_data.get("art_id", "")))
	if art_tex != null:
		var art_size: Vector2 = layout["art_size"]
		var art_plane: MeshInstance3D = MeshInstance3D.new()
		var quad: PlaneMesh = PlaneMesh.new()
		quad.size = art_size
		art_plane.mesh = quad
		art_plane.position = layout["art_pos"]
		art_plane.rotation = Vector3.ZERO
		var art_mat: StandardMaterial3D = StandardMaterial3D.new()
		art_mat.albedo_texture = art_tex
		art_mat.albedo_color = TILE_ART_NORMAL_TINT
		art_mat.roughness = 0.66
		art_mat.metallic = 0.02
		art_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if art_size.x < art_size.y:
			var u_scale: float = art_size.x / art_size.y
			art_mat.uv1_scale = Vector3(u_scale, 1.0, 1.0)
			art_mat.uv1_offset = Vector3((1.0 - u_scale) * 0.5, 0.0, 0.0)
		elif art_size.y < art_size.x:
			var v_scale: float = art_size.y / art_size.x
			art_mat.uv1_scale = Vector3(1.0, v_scale, 1.0)
			art_mat.uv1_offset = Vector3(0.0, (1.0 - v_scale) * 0.5, 0.0)
		art_plane.material_override = art_mat
		_tile_art_materials[tile_idx] = art_mat
		root.add_child(art_plane)

	# Nos 4 cantos: faixa escura translúcida elegante na base com filete dourado, sem nenhuma borda branca
	if is_corner:
		var ribbon_h: float = 0.52
		var ribbon_z: float = tile_d * 0.5 - ribbon_h * 0.5
		var corner_ribbon: MeshInstance3D = MeshInstance3D.new()
		var ribbon_quad: PlaneMesh = PlaneMesh.new()
		ribbon_quad.size = Vector2(tile_w, ribbon_h)
		corner_ribbon.mesh = ribbon_quad
		corner_ribbon.position = Vector3(0.0, TILE_TOP_Y + 0.011, ribbon_z)
		corner_ribbon.material_override = _make_material(Color("#08100C"), 0.80, 0.05, 0.86)
		root.add_child(corner_ribbon)

		var corner_hairline: MeshInstance3D = MeshInstance3D.new()
		var hairline_box: BoxMesh = BoxMesh.new()
		hairline_box.size = Vector3(tile_w, 0.010, 0.028)
		corner_hairline.mesh = hairline_box
		corner_hairline.position = Vector3(0.0, TILE_TOP_Y + 0.013, tile_d * 0.5 - ribbon_h)
		corner_hairline.material_override = _make_material(Color("#D4AF37"), 0.35, 0.45)
		root.add_child(corner_hairline)

	# Friso fino e elegante da cor do grupo na borda interna (com espaço garantido para casas/hotéis 3D)
	if has_stripe:
		var stripe: MeshInstance3D = MeshInstance3D.new()
		var stripe_box: BoxMesh = BoxMesh.new()
		if tile_idx > 0 and tile_idx < 10:
			stripe_box.size = Vector3(tile_w, 0.026, STRIPE_THICK)
			stripe.position = Vector3(0.0, TILE_TOP_Y + 0.013, -tile_d * 0.5 + STRIPE_THICK * 0.5)
		elif tile_idx > 10 and tile_idx < 20:
			stripe_box.size = Vector3(STRIPE_THICK, 0.026, tile_d)
			stripe.position = Vector3(tile_w * 0.5 - STRIPE_THICK * 0.5, TILE_TOP_Y + 0.013, 0.0)
		elif tile_idx > 20 and tile_idx < 30:
			stripe_box.size = Vector3(tile_w, 0.026, STRIPE_THICK)
			stripe.position = Vector3(0.0, TILE_TOP_Y + 0.013, tile_d * 0.5 - STRIPE_THICK * 0.5)
		elif tile_idx > 30:
			stripe_box.size = Vector3(STRIPE_THICK, 0.026, tile_d)
			stripe.position = Vector3(-tile_w * 0.5 + STRIPE_THICK * 0.5, TILE_TOP_Y + 0.013, 0.0)
		stripe.mesh = stripe_box
		stripe.material_override = _make_material(Color(color_hex), 0.42, 0.10)
		root.add_child(stripe)

	# Nome em fonte maior e preço de alto destaque sobre rodapé escuro de alto contraste
	var has_price_line: bool = (tile_type == "PROPERTY" or tile_type == "COMPANY" or tile_type == "TAX")
	var name_lbl: Label3D = Label3D.new()
	name_lbl.text = _short_board_name(tile_data)
	if _bold_font != null:
		name_lbl.font = _bold_font
	_configure_crisp_label3d(name_lbl, int(layout["name_font_size"]), float(layout["name_pixel_size"]), 8 if is_corner else 7)
	name_lbl.width = float(layout["lbl_width"]) / name_lbl.pixel_size
	name_lbl.line_spacing = -8.0
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.modulate = Color("#F8D568") if is_corner else Color("#FFFDF8")
	name_lbl.outline_modulate = Color("#080E0B")
	name_lbl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	var name_pos: Vector3 = layout["name_pos"]
	if not has_price_line and not is_corner:
		if tile_idx < 10 or (tile_idx > 20 and tile_idx < 30):
			name_pos.z += 0.22
		else:
			name_pos.z = 0.0
	name_lbl.position = name_pos
	root.add_child(name_lbl)

	if has_price_line:
		var price_lbl: Label3D = Label3D.new()
		if tile_type == "TAX":
			price_lbl.text = "-P$%d" % int(tile_data.get("amount", 0))
			price_lbl.modulate = Color("#FF7B7B")
		else:
			price_lbl.text = "P$%d" % int(tile_data.get("price", 0))
			price_lbl.modulate = Color("#F8D568")
		if _bold_font != null:
			price_lbl.font = _bold_font
		_configure_crisp_label3d(price_lbl, int(layout["price_font_size"]), float(layout["price_pixel_size"]), 8)
		price_lbl.outline_modulate = Color("#080E0B")
		price_lbl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		price_lbl.position = layout["price_pos"]
		root.add_child(price_lbl)
		_tile_value_labels[tile_idx] = price_lbl
		_tile_base_font_sizes[tile_idx] = price_lbl.font_size

	var owner_holder: Node3D = Node3D.new()
	owner_holder.name = "OwnerOverlay"
	root.add_child(owner_holder)
	_owner_overlays[tile_idx] = owner_holder

	var build_holder: Node3D = Node3D.new()
	build_holder.name = "BuildingOverlay"
	root.add_child(build_holder)
	_building_overlays[tile_idx] = build_holder

	_add_tile_landmark_3d(root, tile_idx, tile_data, tile_w, tile_d)

	return root

func _add_tile_landmark_3d(root: Node3D, tile_idx: int, tile_data: Dictionary, tile_w: float, tile_d: float) -> void:
	# Marcos 3D estilizados e leves posicionados apenas na periferia segura (zero colisão com peões ou cliques)
	var tile_type: String = str(tile_data.get("type", ""))
	var art_id: String = str(tile_data.get("art_id", ""))
	var gold_mat: StandardMaterial3D = _make_vivid_material(Color("#F6C958"), 0.24, 0.72, 0.14)
	var steel_mat: StandardMaterial3D = _make_vivid_material(Color("#DCE7F0"), 0.18, 0.82, 0.08)
	var wood_mat: StandardMaterial3D = _make_vivid_material(Color("#8A4B24"), 0.48, 0.06, 0.06)
	var dark_mat: StandardMaterial3D = _make_vivid_material(Color("#1A221E"), 0.42, 0.20, 0.02)

	if tile_idx == 0:
		# Galpão Central / Partida: pórtico crioulo em GLB ou fallback procedural + seta dourada de saída
		var galpao_glb: Node3D = _instantiate_glb_model("res://assets/models/prop_galpao.glb")
		if galpao_glb != null:
			galpao_glb.position = Vector3(-0.36, TILE_TOP_Y, -0.78)
			root.add_child(galpao_glb)
		else:
			var lm: Node3D = Node3D.new()
			lm.position = Vector3(-0.36, TILE_TOP_Y, -0.78)
			root.add_child(lm)
			var stone_mat: StandardMaterial3D = _make_vivid_material(Color("#5C5A52"), 0.65, 0.08, 0.04)
			var roof_mat: StandardMaterial3D = _make_vivid_material(Color("#C24D27"), 0.38, 0.08, 0.14)
			var lantern_mat: StandardMaterial3D = _make_vivid_material(Color("#FFE58A"), 0.16, 0.05, 0.90)

			var plinth: BoxMesh = BoxMesh.new()
			plinth.size = Vector3(1.06, 0.07, 0.42)
			_add_mesh_part(lm, plinth, Vector3(0.0, 0.035, 0.0), stone_mat)

			var pillar: BoxMesh = BoxMesh.new()
			pillar.size = Vector3(0.11, 0.52, 0.11)
			_add_mesh_part(lm, pillar, Vector3(-0.36, 0.32, 0.0), wood_mat)
			_add_mesh_part(lm, pillar, Vector3(0.36, 0.32, 0.0), wood_mat)

			var beam: BoxMesh = BoxMesh.new()
			beam.size = Vector3(0.96, 0.09, 0.15)
			_add_mesh_part(lm, beam, Vector3(0.0, 0.56, 0.0), wood_mat)

			var roof: PrismMesh = PrismMesh.new()
			roof.size = Vector3(1.14, 0.30, 0.44)
			_add_mesh_part(lm, roof, Vector3(0.0, 0.74, 0.0), roof_mat)

			var crest: BoxMesh = BoxMesh.new()
			crest.size = Vector3(0.16, 0.16, 0.07)
			_add_mesh_part(lm, crest, Vector3(0.0, 0.56, 0.08), gold_mat, Vector3(0.0, 0.0, 45.0))

			var lantern: SphereMesh = SphereMesh.new()
			lantern.radius = 0.058
			lantern.height = 0.116
			_add_mesh_part(lm, lantern, Vector3(0.0, 0.45, 0.0), lantern_mat)

		# Seta dourada de direção de partida no quadrante superior direito
		var arrow_root: Node3D = Node3D.new()
		arrow_root.position = Vector3(0.68, TILE_TOP_Y + 0.016, -0.78)
		root.add_child(arrow_root)
		var shaft: BoxMesh = BoxMesh.new()
		shaft.size = Vector3(0.36, 0.022, 0.10)
		_add_mesh_part(arrow_root, shaft, Vector3(0.08, 0.011, 0.0), gold_mat)
		var head: PrismMesh = PrismMesh.new()
		head.size = Vector3(0.24, 0.24, 0.022)
		_add_mesh_part(arrow_root, head, Vector3(-0.18, 0.011, 0.0), gold_mat, Vector3(-90.0, 0.0, 90.0))
		return

	if tile_idx == JAIL_TILE_INDEX:
		# Xadrez: cela 3D espaçosa aberta por cima para acomodar peões presos visivelmente atrás das grades
		var lm: Node3D = Node3D.new()
		lm.position = Vector3(JAIL_CELL_LOCAL_OFFSET.x, TILE_TOP_Y, JAIL_CELL_LOCAL_OFFSET.z)
		root.add_child(lm)
		var cell_w: float = 1.38
		var cell_d: float = 1.18
		var cell_h: float = 0.66
		var iron_dark_mat: StandardMaterial3D = _make_vivid_material(Color("#2D3A42"), 0.34, 0.55, 0.05)
		var floor_mat: StandardMaterial3D = _make_vivid_material(Color("#1A2024"), 0.72, 0.14, 0.03)
		var caution_mat: StandardMaterial3D = _make_vivid_material(Color("#F4A261"), 0.36, 0.10, 0.22)

		var cell_floor: BoxMesh = BoxMesh.new()
		cell_floor.size = Vector3(cell_w, 0.036, cell_d)
		_add_mesh_part(lm, cell_floor, Vector3(0.0, 0.018, 0.0), floor_mat)

		# Filete âmbar demarcando a área interna da cela
		var curb_front: BoxMesh = BoxMesh.new()
		curb_front.size = Vector3(cell_w + 0.04, 0.042, 0.045)
		_add_mesh_part(lm, curb_front, Vector3(0.0, 0.021, cell_d * 0.5), caution_mat)
		var curb_left: BoxMesh = BoxMesh.new()
		curb_left.size = Vector3(0.045, 0.042, cell_d + 0.04)
		_add_mesh_part(lm, curb_left, Vector3(-cell_w * 0.5, 0.021, 0.0), caution_mat)

		# 4 pilares estruturais nos cantos da cela
		var post_m: BoxMesh = BoxMesh.new()
		post_m.size = Vector3(0.085, cell_h, 0.085)
		var hx: float = cell_w * 0.5 - 0.04
		var hz: float = cell_d * 0.5 - 0.04
		_add_mesh_part(lm, post_m, Vector3(-hx, cell_h * 0.5, -hz), iron_dark_mat)
		_add_mesh_part(lm, post_m, Vector3(hx, cell_h * 0.5, -hz), iron_dark_mat)
		_add_mesh_part(lm, post_m, Vector3(-hx, cell_h * 0.5, hz), iron_dark_mat)
		_add_mesh_part(lm, post_m, Vector3(hx, cell_h * 0.5, hz), iron_dark_mat)

		# Grades metálicas nas 4 laterais (espaçadas para boa leitura do medalhão do peão preso)
		var bar_m: CylinderMesh = CylinderMesh.new()
		bar_m.top_radius = 0.017
		bar_m.bottom_radius = 0.017
		bar_m.height = cell_h - 0.06
		bar_m.radial_segments = 10
		for bx: float in [-0.42, -0.21, 0.0, 0.21, 0.42]:
			_add_mesh_part(lm, bar_m, Vector3(bx, cell_h * 0.5, hz), steel_mat)
			_add_mesh_part(lm, bar_m, Vector3(bx, cell_h * 0.5, -hz), steel_mat)
		for bz: float in [-0.36, -0.12, 0.12, 0.36]:
			_add_mesh_part(lm, bar_m, Vector3(-hx, cell_h * 0.5, bz), steel_mat)
			_add_mesh_part(lm, bar_m, Vector3(hx, cell_h * 0.5, bz), steel_mat)

		# Aro superior aberto (moldura de ferro sem teto fechado para não cobrir peões no 2D/3D)
		var rail_x: BoxMesh = BoxMesh.new()
		rail_x.size = Vector3(cell_w, 0.055, 0.065)
		_add_mesh_part(lm, rail_x, Vector3(0.0, cell_h, hz), iron_dark_mat)
		_add_mesh_part(lm, rail_x, Vector3(0.0, cell_h, -hz), iron_dark_mat)
		var rail_z: BoxMesh = BoxMesh.new()
		rail_z.size = Vector3(0.065, 0.055, cell_d)
		_add_mesh_part(lm, rail_z, Vector3(-hx, cell_h, 0.0), iron_dark_mat)
		_add_mesh_part(lm, rail_z, Vector3(hx, cell_h, 0.0), iron_dark_mat)

		# Sinalizador âmbar no pilar frontal esquerdo da cela (pulsa quando há jogador preso)
		_jail_beacon_mat = _make_vivid_material(Color("#FF9F1C"), 0.18, 0.12, 0.08)
		var beacon_s: SphereMesh = SphereMesh.new()
		beacon_s.radius = 0.072
		beacon_s.height = 0.144
		_add_mesh_part(lm, beacon_s, Vector3(-hx, cell_h + 0.075, hz), _jail_beacon_mat)
		return

	if tile_idx == 20:
		# Feriadão 20 de Setembro: monumento em GLB (ou bandeira procedural articulada como fallback)
		var mon_glb: Node3D = _instantiate_glb_model("res://assets/models/prop_20_setembro.glb")
		if mon_glb != null:
			mon_glb.position = Vector3(-0.78, TILE_TOP_Y, -0.76)
			root.add_child(mon_glb)
			for s_i: int in range(3):
				var seg_node: Node = mon_glb.find_child("FlagSeg%d" % s_i, true, false)
				if seg_node is Node3D:
					_flag_segments.append(seg_node as Node3D)
			return
		var lm: Node3D = Node3D.new()
		lm.position = Vector3(-0.78, TILE_TOP_Y, -0.76)
		root.add_child(lm)
		var stone_mat: StandardMaterial3D = _make_vivid_material(Color("#4E5852"), 0.55, 0.12, 0.04)
		var bronze_mat: StandardMaterial3D = _make_vivid_material(Color("#B8892D"), 0.28, 0.62, 0.12)

		var base_step1: CylinderMesh = CylinderMesh.new()
		base_step1.top_radius = 0.30
		base_step1.bottom_radius = 0.35
		base_step1.height = 0.09
		base_step1.radial_segments = 8
		_add_mesh_part(lm, base_step1, Vector3(0.0, 0.045, 0.0), stone_mat)

		var base_step2: CylinderMesh = CylinderMesh.new()
		base_step2.top_radius = 0.19
		base_step2.bottom_radius = 0.24
		base_step2.height = 0.09
		base_step2.radial_segments = 8
		_add_mesh_part(lm, base_step2, Vector3(0.0, 0.13, 0.0), bronze_mat)

		var pole: CylinderMesh = CylinderMesh.new()
		pole.top_radius = 0.028
		pole.bottom_radius = 0.040
		pole.height = 1.46
		pole.radial_segments = 16
		_add_mesh_part(lm, pole, Vector3(0.0, 0.85, 0.0), steel_mat)

		var finial_ring: TorusMesh = TorusMesh.new()
		finial_ring.inner_radius = 0.032
		finial_ring.outer_radius = 0.056
		_add_mesh_part(lm, finial_ring, Vector3(0.0, 1.56, 0.0), gold_mat)

		var finial: SphereMesh = SphereMesh.new()
		finial.radius = 0.072
		finial.height = 0.144
		_add_mesh_part(lm, finial, Vector3(0.0, 1.63, 0.0), gold_mat)

		# Bandeira tricolor articulada em 4 segmentos (estendida para +X dentro da própria casa 20)
		var green_mat: StandardMaterial3D = _make_vivid_material(Color("#24A148"), 0.34, 0.05, 0.22)
		var red_mat: StandardMaterial3D = _make_vivid_material(Color("#E63946"), 0.34, 0.05, 0.24)
		var yellow_mat: StandardMaterial3D = _make_vivid_material(Color("#FFCA3A"), 0.34, 0.05, 0.22)
		var crest_white_mat: StandardMaterial3D = _make_vivid_material(Color("#FAF9F2"), 0.30, 0.06, 0.18)

		var flag_anchor: Node3D = Node3D.new()
		flag_anchor.position = Vector3(0.03, 1.24, 0.0)
		lm.add_child(flag_anchor)

		var seg_w: float = 0.265
		var seg_h: float = 0.195
		var seg_t: float = 0.034
		var parent_seg: Node3D = flag_anchor
		for seg_i: int in range(4):
			var seg_pivot: Node3D = Node3D.new()
			seg_pivot.position = Vector3(0.0 if seg_i == 0 else seg_w, 0.0, 0.0)
			parent_seg.add_child(seg_pivot)
			_flag_segments.append(seg_pivot)

			var strip_mesh: BoxMesh = BoxMesh.new()
			strip_mesh.size = Vector3(seg_w + 0.012, seg_h, seg_t)
			_add_mesh_part(seg_pivot, strip_mesh, Vector3(seg_w * 0.5, seg_h, 0.0), green_mat)
			_add_mesh_part(seg_pivot, strip_mesh, Vector3(seg_w * 0.5, 0.0, 0.0), red_mat)
			_add_mesh_part(seg_pivot, strip_mesh, Vector3(seg_w * 0.5, -seg_h, 0.0), yellow_mat)

			# Escudo central farroupilha no miolo da bandeira
			if seg_i == 1:
				var shield: BoxMesh = BoxMesh.new()
				shield.size = Vector3(0.16, 0.16, seg_t + 0.018)
				_add_mesh_part(seg_pivot, shield, Vector3(seg_w * 0.72, 0.0, 0.0), crest_white_mat, Vector3(0.0, 0.0, 45.0))
				var shield_core: BoxMesh = BoxMesh.new()
				shield_core.size = Vector3(0.085, 0.085, seg_t + 0.026)
				_add_mesh_part(seg_pivot, shield_core, Vector3(seg_w * 0.72, 0.0, 0.0), gold_mat, Vector3(0.0, 0.0, 45.0))

			parent_seg = seg_pivot
		return

	if tile_idx == 30:
		# Vá pro Xadrez: torre sinalizadora imponente com giroflex rotativo e barreira de advertência
		var lm: Node3D = Node3D.new()
		lm.position = Vector3(0.62, TILE_TOP_Y, -0.66)
		root.add_child(lm)
		var siren_red_mat: StandardMaterial3D = _make_vivid_material(Color("#FF3347"), 0.16, 0.12, 0.72)
		var warn_yellow_mat: StandardMaterial3D = _make_vivid_material(Color("#FFCA3A"), 0.34, 0.10, 0.24)

		var ped1: CylinderMesh = CylinderMesh.new()
		ped1.top_radius = 0.28
		ped1.bottom_radius = 0.34
		ped1.height = 0.16
		ped1.radial_segments = 24
		_add_mesh_part(lm, ped1, Vector3(0.0, 0.08, 0.0), dark_mat)

		var ped2: CylinderMesh = CylinderMesh.new()
		ped2.top_radius = 0.18
		ped2.bottom_radius = 0.22
		ped2.height = 0.26
		ped2.radial_segments = 24
		_add_mesh_part(lm, ped2, Vector3(0.0, 0.28, 0.0), steel_mat)

		var collar: TorusMesh = TorusMesh.new()
		collar.inner_radius = 0.20
		collar.outer_radius = 0.255
		_add_mesh_part(lm, collar, Vector3(0.0, 0.41, 0.0), gold_mat, Vector3.ZERO, Vector3(1.0, 0.55, 1.0))

		var dome: SphereMesh = SphereMesh.new()
		dome.radius = 0.20
		dome.height = 0.38
		_add_mesh_part(lm, dome, Vector3(0.0, 0.56, 0.0), siren_red_mat)

		_go_jail_spinner = Node3D.new()
		_go_jail_spinner.position = Vector3(0.0, 0.56, 0.0)
		lm.add_child(_go_jail_spinner)
		var beam_bar: BoxMesh = BoxMesh.new()
		beam_bar.size = Vector3(0.50, 0.07, 0.08)
		_add_mesh_part(_go_jail_spinner, beam_bar, Vector3.ZERO, warn_yellow_mat)

		# Barreira zebrada discreta no quadrante superior esquerdo da casa 30
		var barrier: Node3D = Node3D.new()
		barrier.position = Vector3(-0.36, TILE_TOP_Y, -0.82)
		root.add_child(barrier)
		var leg_b: BoxMesh = BoxMesh.new()
		leg_b.size = Vector3(0.06, 0.28, 0.06)
		_add_mesh_part(barrier, leg_b, Vector3(-0.30, 0.14, 0.0), dark_mat)
		_add_mesh_part(barrier, leg_b, Vector3(0.30, 0.14, 0.0), dark_mat)
		var plank_b: BoxMesh = BoxMesh.new()
		plank_b.size = Vector3(0.76, 0.12, 0.05)
		_add_mesh_part(barrier, plank_b, Vector3(0.0, 0.24, 0.0), warn_yellow_mat)
		var stripe_b: BoxMesh = BoxMesh.new()
		stripe_b.size = Vector3(0.14, 0.125, 0.056)
		_add_mesh_part(barrier, stripe_b, Vector3(-0.18, 0.24, 0.0), dark_mat)
		_add_mesh_part(barrier, stripe_b, Vector3(0.18, 0.24, 0.0), dark_mat)
		return

	# Companhias, Sorte ou Azar e Impostos: miniaturas 3D elegantes na borda interna
	if tile_type != "COMPANY" and tile_type != "TAX" and tile_type != "CHANCE":
		return

	var edge_anchor: Vector3 = Vector3.ZERO
	var edge_yaw: float = 0.0
	if tile_idx > 0 and tile_idx < 10:
		edge_anchor = Vector3(0.0, TILE_TOP_Y, -tile_d * 0.5 + 0.15)
		edge_yaw = 0.0
	elif tile_idx > 10 and tile_idx < 20:
		edge_anchor = Vector3(tile_w * 0.5 - 0.15, TILE_TOP_Y, 0.0)
		edge_yaw = -90.0
	elif tile_idx > 20 and tile_idx < 30:
		edge_anchor = Vector3(0.0, TILE_TOP_Y, tile_d * 0.5 - 0.15)
		edge_yaw = 180.0
	else:
		edge_anchor = Vector3(-tile_w * 0.5 + 0.15, TILE_TOP_Y, 0.0)
		edge_yaw = 90.0

	var prop_root: Node3D = Node3D.new()
	prop_root.position = edge_anchor
	prop_root.rotation_degrees = Vector3(0.0, edge_yaw, 0.0)
	root.add_child(prop_root)

	if tile_type == "CHANCE":
		var chance_glb: Node3D = _instantiate_glb_model("res://assets/models/prop_sorte_azar.glb")
		if chance_glb != null:
			prop_root.add_child(chance_glb)
		return

	if tile_type == "TAX":
		var tax_glb: Node3D = _instantiate_glb_model("res://assets/models/prop_imposto.glb")
		if tax_glb != null:
			prop_root.add_child(tax_glb)
			return
		# Pilha de moedas douradas com faixa rubi de imposto (fallback procedural)
		var coin_c: CylinderMesh = CylinderMesh.new()
		coin_c.top_radius = 0.11
		coin_c.bottom_radius = 0.11
		coin_c.height = 0.045
		_add_mesh_part(prop_root, coin_c, Vector3(-0.08, 0.025, 0.0), gold_mat)
		_add_mesh_part(prop_root, coin_c, Vector3(-0.07, 0.075, 0.0), gold_mat)
		_add_mesh_part(prop_root, coin_c, Vector3(0.09, 0.025, 0.0), gold_mat)
		var seal: CylinderMesh = CylinderMesh.new()
		seal.top_radius = 0.07
		seal.bottom_radius = 0.07
		seal.height = 0.05
		_add_mesh_part(prop_root, seal, Vector3(-0.07, 0.12, 0.0), _make_vivid_material(Color("#E63946"), 0.28, 0.12, 0.24))
		return

	match art_id:
		"comp_usina_jacui":
			var usina_glb: Node3D = _instantiate_glb_model("res://assets/models/prop_usina_jacui.glb")
			if usina_glb != null:
				prop_root.add_child(usina_glb)
				return
			var cyl: CylinderMesh = CylinderMesh.new()
			cyl.top_radius = 0.10
			cyl.bottom_radius = 0.13
			cyl.height = 0.28
			_add_mesh_part(prop_root, cyl, Vector3(0.0, 0.14, 0.0), steel_mat)
			var glow_r: TorusMesh = TorusMesh.new()
			glow_r.inner_radius = 0.10
			glow_r.outer_radius = 0.14
			_add_mesh_part(prop_root, glow_r, Vector3(0.0, 0.22, 0.0), _make_vivid_material(Color("#4CC9F0"), 0.20, 0.10, 0.55))
		"comp_viacao_fandangueira":
			var bus_glb: Node3D = _instantiate_glb_model("res://assets/models/prop_viacao_fandangueira.glb")
			if bus_glb != null:
				prop_root.add_child(bus_glb)
				return
			var bus: BoxMesh = BoxMesh.new()
			bus.size = Vector3(0.38, 0.17, 0.16)
			_add_mesh_part(prop_root, bus, Vector3(0.0, 0.10, 0.0), _make_vivid_material(Color("#2A9D8F"), 0.30, 0.18, 0.16))
			var roof_b: BoxMesh = BoxMesh.new()
			roof_b.size = Vector3(0.34, 0.04, 0.14)
			_add_mesh_part(prop_root, roof_b, Vector3(0.0, 0.20, 0.0), _make_vivid_material(Color("#F6F4EC"), 0.30, 0.05, 0.10))
		"comp_expresso_minuano":
			var train_glb: Node3D = _instantiate_glb_model("res://assets/models/prop_expresso_minuano.glb")
			if train_glb != null:
				prop_root.add_child(train_glb)
				return
			var loco: BoxMesh = BoxMesh.new()
			loco.size = Vector3(0.42, 0.16, 0.16)
			_add_mesh_part(prop_root, loco, Vector3(0.0, 0.09, 0.0), _make_vivid_material(Color("#8B2635"), 0.32, 0.22, 0.14))
			var stack_t: CylinderMesh = CylinderMesh.new()
			stack_t.top_radius = 0.04
			stack_t.bottom_radius = 0.03
			stack_t.height = 0.12
			_add_mesh_part(prop_root, stack_t, Vector3(0.11, 0.21, 0.0), steel_mat)
		"comp_estaleiro_rio_grande":
			var ship_glb: Node3D = _instantiate_glb_model("res://assets/models/prop_estaleiro_rio_grande.glb")
			if ship_glb != null:
				prop_root.add_child(ship_glb)
				return
			var hull: BoxMesh = BoxMesh.new()
			hull.size = Vector3(0.42, 0.10, 0.16)
			_add_mesh_part(prop_root, hull, Vector3(0.0, 0.05, 0.0), _make_vivid_material(Color("#1D3557"), 0.35, 0.15, 0.12))
			var cabin: BoxMesh = BoxMesh.new()
			cabin.size = Vector3(0.20, 0.12, 0.13)
			_add_mesh_part(prop_root, cabin, Vector3(-0.04, 0.15, 0.0), _make_vivid_material(Color("#F8F9FA"), 0.30, 0.05, 0.10))
			var funnel: CylinderMesh = CylinderMesh.new()
			funnel.top_radius = 0.032
			funnel.bottom_radius = 0.036
			funnel.height = 0.14
			_add_mesh_part(prop_root, funnel, Vector3(0.08, 0.18, 0.0), _make_vivid_material(Color("#E63946"), 0.30, 0.08, 0.18))
		"comp_cooperativa_agricola":
			var coop_glb: Node3D = _instantiate_glb_model("res://assets/models/prop_companhia.glb")
			if coop_glb != null:
				prop_root.add_child(coop_glb)
				return
			var silo: CylinderMesh = CylinderMesh.new()
			silo.top_radius = 0.10
			silo.bottom_radius = 0.10
			silo.height = 0.26
			_add_mesh_part(prop_root, silo, Vector3(-0.08, 0.13, 0.0), steel_mat)
			_add_mesh_part(prop_root, silo, Vector3(0.11, 0.11, 0.0), steel_mat, Vector3.ZERO, Vector3(0.85, 0.85, 0.85))
			var dome_s: SphereMesh = SphereMesh.new()
			dome_s.radius = 0.10
			dome_s.height = 0.12
			_add_mesh_part(prop_root, dome_s, Vector3(-0.08, 0.27, 0.0), gold_mat)
		_:
			# Aeroporto Salgado Filho: torre de controle moderna em GLB (ou fallback procedural)
			var air_glb: Node3D = _instantiate_glb_model("res://assets/models/prop_aeroporto.glb")
			if air_glb != null:
				prop_root.add_child(air_glb)
				return
			var stem_t: CylinderMesh = CylinderMesh.new()
			stem_t.top_radius = 0.055
			stem_t.bottom_radius = 0.085
			stem_t.height = 0.26
			_add_mesh_part(prop_root, stem_t, Vector3(0.0, 0.13, 0.0), steel_mat)
			var cab: CylinderMesh = CylinderMesh.new()
			cab.top_radius = 0.12
			cab.bottom_radius = 0.08
			cab.height = 0.10
			_add_mesh_part(prop_root, cab, Vector3(0.0, 0.30, 0.0), _make_vivid_material(Color("#4CC9F0"), 0.18, 0.20, 0.35))
			var cap_t: CylinderMesh = CylinderMesh.new()
			cap_t.top_radius = 0.13
			cap_t.bottom_radius = 0.13
			cap_t.height = 0.03
			_add_mesh_part(prop_root, cap_t, Vector3(0.0, 0.36, 0.0), gold_mat)

func _on_viewport_gui_input(event: InputEvent) -> void:
	if _camera == null or _tile_bounds_xz.is_empty():
		return
	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		if _is_orbiting_camera:
			var orb_delta: Vector2 = mm.position - _orbit_last_mouse_pos
			_orbit_last_mouse_pos = mm.position
			orbit_camera_by(-orb_delta.x * 0.38, orb_delta.y * 0.26, false)
			return
		if _is_panning_camera:
			if not _left_press_moved and mm.position.distance_to(_left_press_pos) > 8.0:
				_left_press_moved = true
				_pan_last_mouse_pos = mm.position
			if _left_press_moved:
				var delta_px: Vector2 = mm.position - _pan_last_mouse_pos
				_pan_last_mouse_pos = mm.position
				pan_camera_by_screen_delta(delta_px)
			return
		var hit_idx: int = _raycast_tile_at_screen_pos(mm.position)
		_set_hovered_tile(hit_idx)
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			zoom_camera(0.90, false)
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			zoom_camera(1.11, false)
			return
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_is_orbiting_camera = mb.pressed
			_orbit_last_mouse_pos = mb.position
			return
		if mb.button_index == MOUSE_BUTTON_MIDDLE:
			_is_panning_camera = mb.pressed
			_left_press_moved = mb.pressed
			_pan_last_mouse_pos = mb.position
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_left_press_pos = mb.position
				_left_press_moved = false
				_had_multitouch = (_touch_points.size() >= 2)
				_is_panning_camera = true
				_pan_last_mouse_pos = mb.position
			else:
				var should_click: bool = _is_panning_camera and not _left_press_moved and not _had_multitouch
				_is_panning_camera = false
				_left_press_moved = false
				if should_click:
					var hit_idx: int = _raycast_tile_at_screen_pos(mb.position)
					if hit_idx >= 0:
						tile_clicked.emit(hit_idx)
					elif _is_point_over_center_dice_screen(mb.position):
						dice_clicked.emit()
	elif event is InputEventMagnifyGesture:
		var mg: InputEventMagnifyGesture = event
		zoom_camera(1.0 / clampf(mg.factor, 0.75, 1.35), false)
	elif event is InputEventPanGesture:
		var pg: InputEventPanGesture = event
		pan_camera_by_screen_delta(-pg.delta * 26.0)
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		if st.pressed:
			_touch_points[st.index] = st.position
			if _touch_points.size() >= 2:
				_is_panning_camera = false
				_had_multitouch = true
				var pts_a: Array = _touch_points.values()
				_pinch_prev_dist = (pts_a[0] as Vector2).distance_to(pts_a[1] as Vector2)
		else:
			_touch_points.erase(st.index)
			if _touch_points.size() < 2:
				_pinch_prev_dist = 0.0
			if _touch_points.is_empty():
				_had_multitouch = false
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event
		_touch_points[sd.index] = sd.position
		if _touch_points.size() >= 2:
			_is_panning_camera = false
			var pts_b: Array = _touch_points.values()
			var p0: Vector2 = pts_b[0] as Vector2
			var p1: Vector2 = pts_b[1] as Vector2
			var cur_dist: float = p0.distance_to(p1)
			if _pinch_prev_dist > 12.0 and cur_dist > 12.0:
				var factor: float = clampf(_pinch_prev_dist / cur_dist, 0.80, 1.25)
				zoom_camera(factor, false)
			_pinch_prev_dist = cur_dist

func _is_point_over_center_dice_screen(local_pos: Vector2) -> bool:
	if _camera == null or _sub_viewport == null or _viewport_container == null:
		return false
	var c_size: Vector2 = _viewport_container.size
	var vp_pos: Vector2 = local_pos
	if c_size.x > 1.0 and c_size.y > 1.0:
		vp_pos = Vector2(
			local_pos.x * float(_sub_viewport.size.x) / c_size.x,
			local_pos.y * float(_sub_viewport.size.y) / c_size.y
		)
	var origin: Vector3 = _camera.project_ray_origin(vp_pos)
	var dir: Vector3 = _camera.project_ray_normal(vp_pos)
	var dice_plane: Plane = Plane(Vector3.UP, DICE_REST_Y)
	var hit: Variant = dice_plane.intersects_ray(origin, dir)
	if not (hit is Vector3):
		return false
	var hit_vec: Vector3 = hit
	var pt_xz: Vector2 = Vector2(hit_vec.x, hit_vec.z)
	for die: Node3D in _dice_nodes:
		if die != null and is_instance_valid(die):
			if pt_xz.distance_to(Vector2(die.position.x, die.position.z)) <= 0.68:
				return true
	return Rect2(-3.35, 0.05, 3.15, 2.35).has_point(pt_xz)

func _on_viewport_mouse_exited() -> void:
	_set_hovered_tile(-1)

func _raycast_tile_at_screen_pos(local_pos: Vector2) -> int:
	if _camera == null or _sub_viewport == null or _viewport_container == null:
		return -1
	var c_size: Vector2 = _viewport_container.size
	var vp_pos: Vector2 = local_pos
	if c_size.x > 1.0 and c_size.y > 1.0:
		vp_pos = Vector2(
			local_pos.x * float(_sub_viewport.size.x) / c_size.x,
			local_pos.y * float(_sub_viewport.size.y) / c_size.y
		)
	var origin: Vector3 = _camera.project_ray_origin(vp_pos)
	var dir: Vector3 = _camera.project_ray_normal(vp_pos)
	var board_plane: Plane = Plane(Vector3.UP, TILE_TOP_Y)
	var hit: Variant = board_plane.intersects_ray(origin, dir)
	if not (hit is Vector3):
		return -1
	var hit_vec: Vector3 = hit
	var pt_xz: Vector2 = Vector2(hit_vec.x, hit_vec.z)
	for i: int in range(_tile_bounds_xz.size()):
		if _tile_bounds_xz[i].has_point(pt_xz):
			return i
	return -1

func _set_hovered_tile(new_idx: int) -> void:
	if new_idx == _hovered_tile:
		return
	if _hovered_tile >= 0 and _hovered_tile < _tile_base_materials.size():
		var was_mortgaged: bool = _mortgaged_cache.get(_hovered_tile, false)
		_tile_base_materials[_hovered_tile].albedo_color = TILE_MORTGAGED_BG if was_mortgaged else _tile_default_colors[_hovered_tile]
		if _tile_art_materials.has(_hovered_tile):
			_tile_art_materials[_hovered_tile].albedo_color = TILE_ART_MORTGAGED_TINT if was_mortgaged else TILE_ART_NORMAL_TINT
	_hovered_tile = new_idx
	if _hovered_tile >= 0 and _hovered_tile < _tile_base_materials.size():
		_tile_base_materials[_hovered_tile].albedo_color = TILE_HOVER_BG
		if _tile_art_materials.has(_hovered_tile):
			_tile_art_materials[_hovered_tile].albedo_color = TILE_ART_HOVER_TINT

func get_player_color(player_id: int) -> Color:
	if _player_colors.has(player_id):
		return _player_colors[player_id]
	var safe_idx: int = absi(player_id) % TOKEN_COLORS.size()
	return TOKEN_COLORS[safe_idx]

func _are_allied_owners(owner_a: int, owner_b: int) -> bool:
	if owner_a < 0 or owner_b < 0:
		return false
	if owner_a == owner_b:
		return true
	var team_a: int = int((_player_teams.get(owner_a, {}) as Dictionary).get("team_id", -1))
	var team_b: int = int((_player_teams.get(owner_b, {}) as Dictionary).get("team_id", -1))
	return team_a >= 0 and team_a == team_b

func _compute_monopoly_tiles(owners_map: Dictionary[int, int]) -> Dictionary[int, bool]:
	var mono_tiles: Dictionary[int, bool] = {}
	if _tiles_cache.is_empty():
		return mono_tiles
	if _group_tiles_cache.is_empty():
		for i: int in range(_tiles_cache.size()):
			var t: Dictionary = _tiles_cache[i]
			if str(t.get("type", "")) != "PROPERTY":
				continue
			var g: String = str(t.get("group", ""))
			if g == "":
				continue
			if not _group_tiles_cache.has(g):
				_group_tiles_cache[g] = []
			_group_tiles_cache[g].append(i)

	for g: String in _group_tiles_cache.keys():
		var list: Array = _group_tiles_cache[g]
		if list.is_empty():
			continue
		var first_tid: int = int(list[0])
		if not owners_map.has(first_tid):
			continue
		var expected_owner: int = owners_map[first_tid]
		var all_same: bool = true
		for idx_var: Variant in list:
			var tid: int = int(idx_var)
			if not _are_allied_owners(owners_map.get(tid, -1), expected_owner):
				all_same = false
				break
		if all_same:
			for idx_var: Variant in list:
				mono_tiles[int(idx_var)] = true
	return mono_tiles

func update_ownership(owners_map: Dictionary[int, int], mortgaged_map: Dictionary[int, bool]) -> void:
	_owners_cache = owners_map.duplicate()
	_mortgaged_cache.clear()
	for m_tid: int in mortgaged_map.keys():
		if bool(mortgaged_map[m_tid]):
			_mortgaged_cache[m_tid] = true

	var mono_tiles: Dictionary[int, bool] = _compute_monopoly_tiles(owners_map)
	var mono_gold_mat: StandardMaterial3D = _make_vivid_material(Color("#FFD166"), 0.22, 0.70, 0.36)
	var any_changed: bool = false

	for tile_idx: int in _owner_overlays.keys():
		var has_owner: bool = owners_map.has(tile_idx)
		var owner_id: int = owners_map.get(tile_idx, -1)
		var is_mortgaged: bool = mortgaged_map.get(tile_idx, false) if has_owner else false
		var is_monopoly: bool = mono_tiles.get(tile_idx, false) and has_owner and not is_mortgaged
		var owner_color: Color = get_player_color(owner_id) if has_owner else Color.BLACK
		var sig: String = "NONE" if not has_owner else "%d|%s|%d|%d" % [owner_id, owner_color.to_html(false), 1 if is_mortgaged else 0, 1 if is_monopoly else 0]
		if _prev_owner_sig.get(tile_idx, "__unset__") == sig:
			continue
		_prev_owner_sig[tile_idx] = sig
		any_changed = true

		var overlay: Node3D = _owner_overlays[tile_idx]
		for child: Node in overlay.get_children():
			child.queue_free()

		if tile_idx < 0 or tile_idx >= _tile_bounds_xz.size():
			continue

		if not has_owner:
			if tile_idx < _tile_base_materials.size() and tile_idx != _hovered_tile:
				_tile_base_materials[tile_idx].albedo_color = _tile_default_colors[tile_idx]
			if _tile_art_materials.has(tile_idx) and tile_idx != _hovered_tile:
				_tile_art_materials[tile_idx].albedo_color = TILE_ART_NORMAL_TINT
			continue

		if tile_idx < _tile_base_materials.size() and tile_idx != _hovered_tile:
			_tile_base_materials[tile_idx].albedo_color = TILE_MORTGAGED_BG if is_mortgaged else _tile_default_colors[tile_idx]
		if _tile_art_materials.has(tile_idx) and tile_idx != _hovered_tile:
			_tile_art_materials[tile_idx].albedo_color = TILE_ART_MORTGAGED_TINT if is_mortgaged else TILE_ART_NORMAL_TINT

		var rect_xz: Rect2 = _tile_bounds_xz[tile_idx]
		var tile_w: float = rect_xz.size.x - TILE_GAP
		var tile_d: float = rect_xz.size.y - TILE_GAP
		var bar_alpha: float = 0.45 if is_mortgaged else 1.0

		var bar: MeshInstance3D = MeshInstance3D.new()
		var bar_box: BoxMesh = BoxMesh.new()
		var bar_t: float = 0.14
		var bar_pos: Vector3 = Vector3.ZERO
		if tile_idx > 0 and tile_idx < 10:
			bar_box.size = Vector3(tile_w, 0.044, bar_t)
			bar_pos = Vector3(0.0, TILE_TOP_Y + 0.022, tile_d * 0.5 - bar_t * 0.5)
		elif tile_idx > 10 and tile_idx < 20:
			bar_box.size = Vector3(bar_t, 0.044, tile_d)
			bar_pos = Vector3(-tile_w * 0.5 + bar_t * 0.5, TILE_TOP_Y + 0.022, 0.0)
		elif tile_idx > 20 and tile_idx < 30:
			bar_box.size = Vector3(tile_w, 0.044, bar_t)
			bar_pos = Vector3(0.0, TILE_TOP_Y + 0.022, -tile_d * 0.5 + bar_t * 0.5)
		else:
			bar_box.size = Vector3(bar_t, 0.044, tile_d)
			bar_pos = Vector3(tile_w * 0.5 - bar_t * 0.5, TILE_TOP_Y + 0.022, 0.0)
		bar.position = bar_pos
		bar.mesh = bar_box
		bar.material_override = _make_material(owner_color, 0.38, 0.10, bar_alpha)
		overlay.add_child(bar)

		# Indicador visual claro de Monopólio / Grupo Completo (filete dourado luminoso + emblema estrela)
		if is_monopoly:
			var is_h: bool = (tile_idx > 0 and tile_idx < 10) or (tile_idx > 20 and tile_idx < 30)
			var gold_trim: BoxMesh = BoxMesh.new()
			gold_trim.size = Vector3(tile_w, 0.024, 0.042) if is_h else Vector3(0.042, 0.024, tile_d)
			var trim_shift: Vector3 = Vector3.ZERO
			if tile_idx > 0 and tile_idx < 10:
				trim_shift = Vector3(0.0, 0.026, -bar_t * 0.5 - 0.015)
			elif tile_idx > 10 and tile_idx < 20:
				trim_shift = Vector3(bar_t * 0.5 + 0.015, 0.026, 0.0)
			elif tile_idx > 20 and tile_idx < 30:
				trim_shift = Vector3(0.0, 0.026, bar_t * 0.5 + 0.015)
			else:
				trim_shift = Vector3(-bar_t * 0.5 - 0.015, 0.026, 0.0)
			_add_mesh_part(overlay, gold_trim, bar_pos + trim_shift, mono_gold_mat)

			var star_gem: BoxMesh = BoxMesh.new()
			star_gem.size = Vector3(0.095, 0.040, 0.095)
			_add_mesh_part(overlay, star_gem, bar_pos + Vector3(0.0, 0.036, 0.0), mono_gold_mat, Vector3(0.0, 45.0, 0.0))

		if is_mortgaged:
			var hip_lbl: Label3D = Label3D.new()
			hip_lbl.text = "HIP"
			if _bold_font != null:
				hip_lbl.font = _bold_font
			_configure_crisp_label3d(hip_lbl, 32, 0.0058, 8)
			hip_lbl.modulate = Color("#FF595E")
			hip_lbl.outline_modulate = Color("#080E0B")
			hip_lbl.position = Vector3(0.0, TILE_TOP_Y + 0.045, 0.0)
			hip_lbl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
			overlay.add_child(hip_lbl)

	if any_changed:
		_refresh_tile_value_labels(mono_tiles)

func _refresh_tile_value_labels(mono_tiles_opt: Dictionary[int, bool] = {}) -> void:
	var mono_tiles: Dictionary[int, bool] = mono_tiles_opt
	if mono_tiles.is_empty() and not _owners_cache.is_empty():
		mono_tiles = _compute_monopoly_tiles(_owners_cache)

	for tile_idx: int in _tile_value_labels.keys():
		if tile_idx < 0 or tile_idx >= _tiles_cache.size():
			continue
		var lbl: Label3D = _tile_value_labels[tile_idx]
		if lbl == null or not is_instance_valid(lbl):
			continue
		var tile: Dictionary = _tiles_cache[tile_idx]
		var tile_type: String = str(tile.get("type", ""))
		if tile_type == "TAX":
			continue

		var base_fs: int = _tile_base_font_sizes.get(tile_idx, 72)
		if not _owners_cache.has(tile_idx):
			lbl.text = "P$%d" % int(tile.get("price", 0))
			lbl.font_size = base_fs
			lbl.modulate = Color("#F8D568")
		elif _mortgaged_cache.get(tile_idx, false):
			lbl.text = "HIPOT"
			lbl.font_size = maxi(48, base_fs - 8)
			lbl.modulate = Color("#FF758F")
		elif tile_type == "COMPANY":
			lbl.text = "Al.%dx" % int(tile.get("multiplier", 40))
			lbl.font_size = maxi(48, base_fs - 8)
			lbl.modulate = Color("#90E0EF")
		elif tile_type == "PROPERTY":
			var rent_list: Array = tile.get("rent", [])
			var b_lvl: int = clampi(int(_buildings_cache.get(tile_idx, 0)), 0, maxi(0, rent_list.size() - 1))
			var rent_val: int = int(rent_list[b_lvl]) if not rent_list.is_empty() else 0
			var is_mono: bool = mono_tiles.get(tile_idx, false)
			if b_lvl == 0 and is_mono:
				rent_val *= 2
			lbl.text = "Al.P$%d" % rent_val
			lbl.font_size = maxi(46, base_fs - 10)
			if b_lvl >= 5 or is_mono:
				lbl.modulate = Color("#FFD166")
			else:
				lbl.modulate = Color("#7BF1A8")

func update_buildings(buildings_map: Dictionary[int, int]) -> void:
	_buildings_cache = buildings_map.duplicate()
	var base_mat: StandardMaterial3D = _make_vivid_material(Color("#F0E9D6"), 0.46, 0.05, 0.08)
	var house_mat: StandardMaterial3D = _make_vivid_material(Color("#22B573"), 0.30, 0.08, 0.18)
	var door_mat: StandardMaterial3D = _make_vivid_material(Color("#2D1D14"), 0.52, 0.05, 0.02)
	var roof_mat: StandardMaterial3D = _make_vivid_material(Color("#C8552E"), 0.38, 0.06, 0.14)
	var window_mat: StandardMaterial3D = _make_vivid_material(Color("#FFF0A6"), 0.16, 0.05, 0.65)
	var hotel_mat: StandardMaterial3D = _make_vivid_material(Color("#D61F33"), 0.26, 0.14, 0.22)
	var hotel_trim_mat: StandardMaterial3D = _make_vivid_material(Color("#FFF8E8"), 0.30, 0.08, 0.12)
	var hotel_roof_mat: StandardMaterial3D = _make_vivid_material(Color("#FFD166"), 0.20, 0.72, 0.24)
	var any_changed: bool = false

	for tile_idx: int in _building_overlays.keys():
		var prev_level: int = _last_building_levels.get(tile_idx, 0)
		var level: int = buildings_map.get(tile_idx, 0)
		if _prev_building_sig.get(tile_idx, -1) == level:
			continue
		_prev_building_sig[tile_idx] = level
		_last_building_levels[tile_idx] = level
		any_changed = true

		var overlay: Node3D = _building_overlays[tile_idx]
		for child: Node in overlay.get_children():
			child.queue_free()

		if level <= 0 or tile_idx < 0 or tile_idx >= _tile_bounds_xz.size():
			continue

		var should_pop: bool = (level > prev_level) and is_inside_tree()
		var rect_xz: Rect2 = _tile_bounds_xz[tile_idx]
		var tile_w: float = rect_xz.size.x - TILE_GAP
		var tile_d: float = rect_xz.size.y - TILE_GAP
		var is_horiz_stripe: bool = (tile_idx > 0 and tile_idx < 10) or (tile_idx > 20 and tile_idx < 30)
		var stripe_center_offset: float = STRIPE_THICK * 0.5

		var anchor_pos: Vector3 = Vector3.ZERO
		if tile_idx > 0 and tile_idx < 10:
			anchor_pos = Vector3(0.0, TILE_TOP_Y + 0.026, -tile_d * 0.5 + stripe_center_offset)
		elif tile_idx > 10 and tile_idx < 20:
			anchor_pos = Vector3(tile_w * 0.5 - stripe_center_offset, TILE_TOP_Y + 0.026, 0.0)
		elif tile_idx > 20 and tile_idx < 30:
			anchor_pos = Vector3(0.0, TILE_TOP_Y + 0.026, tile_d * 0.5 - stripe_center_offset)
		else:
			anchor_pos = Vector3(-tile_w * 0.5 + stripe_center_offset, TILE_TOP_Y + 0.026, 0.0)

		var building_yaw: float = 0.0 if (tile_idx > 0 and tile_idx < 10) else (-90.0 if (tile_idx > 10 and tile_idx < 20) else (180.0 if (tile_idx > 20 and tile_idx < 30) else 90.0))
		if level >= 5:
			# Estância Luxo / Hotel 3D em GLB (ou fallback procedural)
			var hotel_node: Node3D = Node3D.new()
			hotel_node.position = anchor_pos
			var hotel_glb: Node3D = _instantiate_glb_model("res://assets/models/estancia_hotel.glb")
			if hotel_glb != null:
				hotel_glb.rotation_degrees = Vector3(0.0, building_yaw, 0.0)
				hotel_node.add_child(hotel_glb)
			else:
				var plinth: BoxMesh = BoxMesh.new()
				plinth.size = Vector3(0.62, 0.055, 0.25) if is_horiz_stripe else Vector3(0.25, 0.055, 0.62)
				_add_mesh_part(hotel_node, plinth, Vector3(0.0, 0.028, 0.0), hotel_trim_mat)

				var main_body: BoxMesh = BoxMesh.new()
				main_body.size = Vector3(0.56, 0.42, 0.22) if is_horiz_stripe else Vector3(0.22, 0.42, 0.56)
				_add_mesh_part(hotel_node, main_body, Vector3(0.0, 0.26, 0.0), hotel_mat)

				var win_band: BoxMesh = BoxMesh.new()
				win_band.size = Vector3(0.575, 0.06, 0.17) if is_horiz_stripe else Vector3(0.17, 0.06, 0.575)
				_add_mesh_part(hotel_node, win_band, Vector3(0.0, 0.36, 0.0), window_mat)
				_add_mesh_part(hotel_node, win_band, Vector3(0.0, 0.24, 0.0), window_mat)
				_add_mesh_part(hotel_node, win_band, Vector3(0.0, 0.12, 0.0), window_mat)

				var cornice: BoxMesh = BoxMesh.new()
				cornice.size = Vector3(0.60, 0.048, 0.25) if is_horiz_stripe else Vector3(0.25, 0.048, 0.60)
				_add_mesh_part(hotel_node, cornice, Vector3(0.0, 0.485, 0.0), hotel_trim_mat)

				var upper_tower: BoxMesh = BoxMesh.new()
				upper_tower.size = Vector3(0.32, 0.16, 0.21) if is_horiz_stripe else Vector3(0.21, 0.16, 0.32)
				_add_mesh_part(hotel_node, upper_tower, Vector3(0.0, 0.585, 0.0), hotel_mat)

				var roof: PrismMesh = PrismMesh.new()
				roof.size = Vector3(0.36, 0.16, 0.23) if is_horiz_stripe else Vector3(0.23, 0.16, 0.36)
				_add_mesh_part(hotel_node, roof, Vector3(0.0, 0.72, 0.0), hotel_roof_mat)

				var crown_gem: SphereMesh = SphereMesh.new()
				crown_gem.radius = 0.045
				crown_gem.height = 0.09
				_add_mesh_part(hotel_node, crown_gem, Vector3(0.0, 0.81, 0.0), hotel_roof_mat)

			overlay.add_child(hotel_node)
			if should_pop:
				_animate_building_pop(hotel_node, anchor_pos, true)
		else:
			# 1 a 4 casas campeiras em GLB sobre o friso fino (ou fallback procedural)
			var spacing: float = 0.21
			for h: int in range(level):
				var offset_val: float = (float(h) - float(level - 1) * 0.5) * spacing
				var house_node: Node3D = Node3D.new()
				var shift: Vector3 = Vector3(offset_val, 0.0, 0.0) if is_horiz_stripe else Vector3(0.0, 0.0, offset_val)
				var final_pos: Vector3 = anchor_pos + shift
				house_node.position = final_pos

				var casa_glb: Node3D = _instantiate_glb_model("res://assets/models/casa_campeira.glb")
				if casa_glb != null:
					casa_glb.rotation_degrees = Vector3(0.0, building_yaw, 0.0)
					house_node.add_child(casa_glb)
				else:
					var h_base: BoxMesh = BoxMesh.new()
					h_base.size = Vector3(0.175, 0.036, 0.175)
					_add_mesh_part(house_node, h_base, Vector3(0.0, 0.018, 0.0), base_mat)

					var h_body: BoxMesh = BoxMesh.new()
					h_body.size = Vector3(0.16, 0.21, 0.16)
					_add_mesh_part(house_node, h_body, Vector3(0.0, 0.135, 0.0), house_mat)

					var h_door: BoxMesh = BoxMesh.new()
					h_door.size = Vector3(0.048, 0.09, 0.168) if is_horiz_stripe else Vector3(0.168, 0.09, 0.048)
					_add_mesh_part(house_node, h_door, Vector3(0.0, 0.08, 0.0), door_mat)

					var h_win: BoxMesh = BoxMesh.new()
					h_win.size = Vector3(0.168, 0.046, 0.075) if is_horiz_stripe else Vector3(0.075, 0.046, 0.168)
					_add_mesh_part(house_node, h_win, Vector3(0.0, 0.165, 0.0), window_mat)

					var h_roof: PrismMesh = PrismMesh.new()
					h_roof.size = Vector3(0.20, 0.135, 0.20)
					_add_mesh_part(house_node, h_roof, Vector3(0.0, 0.305, 0.0), roof_mat)

					var h_chimney: BoxMesh = BoxMesh.new()
					h_chimney.size = Vector3(0.036, 0.085, 0.036)
					_add_mesh_part(house_node, h_chimney, Vector3(0.055, 0.34, 0.03), base_mat)

				overlay.add_child(house_node)
				if should_pop and h == level - 1:
					_animate_building_pop(house_node, final_pos, false)
	if any_changed:
		_refresh_tile_value_labels()

func _animate_building_pop(node: Node3D, final_pos: Vector3, is_hotel: bool = false) -> void:
	node.scale = Vector3(0.10, 0.10, 0.10)
	node.position = final_pos + Vector3(0.0, 0.36 if is_hotel else 0.28, 0.0)
	var tw: Tween = create_tween()
	_register_tween(tw)
	tw.set_parallel(true)
	tw.tween_property(node, "position", final_pos, 0.34 if is_hotel else 0.28).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "scale", Vector3.ONE, 0.32 if is_hotel else 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Pequeno anel dourado de assentamento no piso da construção
	var parent_node: Node = node.get_parent()
	if parent_node is Node3D:
		var ring_inst: MeshInstance3D = MeshInstance3D.new()
		var ring_m: TorusMesh = TorusMesh.new()
		ring_m.inner_radius = 0.14 if is_hotel else 0.08
		ring_m.outer_radius = 0.20 if is_hotel else 0.12
		ring_inst.mesh = ring_m
		ring_inst.position = final_pos + Vector3(0.0, 0.015, 0.0)
		ring_inst.scale = Vector3(0.45, 0.25, 0.45)
		var r_mat: StandardMaterial3D = StandardMaterial3D.new()
		r_mat.albedo_color = Color("#FFD166") if is_hotel else Color("#A8FF78")
		r_mat.albedo_color.a = 0.85
		r_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		r_mat.emission_enabled = true
		r_mat.emission = r_mat.albedo_color
		r_mat.emission_energy_multiplier = 1.0
		r_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring_inst.material_override = r_mat
		(parent_node as Node3D).add_child(ring_inst)

		var r_tw: Tween = create_tween()
		_register_tween(r_tw)
		r_tw.set_parallel(true)
		r_tw.tween_property(ring_inst, "scale", Vector3(1.65, 0.25, 1.65), 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		r_tw.tween_property(r_mat, "albedo_color:a", 0.0, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		r_tw.chain().tween_callback(func() -> void:
			if is_instance_valid(ring_inst):
				ring_inst.queue_free()
		)

func play_tile_pulse(tile_idx: int, pulse_color: Color, floating_text: String = "") -> void:
	if _fx_root == null or not is_inside_tree():
		return
	if tile_idx < 0 or tile_idx >= _tile_bounds_xz.size():
		return

	var rect_xz: Rect2 = _tile_bounds_xz[tile_idx]
	var center: Vector3 = _tile_centers_3d[tile_idx]
	var pw: float = maxf(0.4, rect_xz.size.x - TILE_GAP + 0.04)
	var pd: float = maxf(0.4, rect_xz.size.y - TILE_GAP + 0.04)

	var pulse_mesh: MeshInstance3D = MeshInstance3D.new()
	var quad: PlaneMesh = PlaneMesh.new()
	quad.size = Vector2(pw, pd)
	pulse_mesh.mesh = quad
	pulse_mesh.position = Vector3(center.x, TILE_TOP_Y + 0.032, center.z)
	var p_mat: StandardMaterial3D = StandardMaterial3D.new()
	p_mat.albedo_color = Color(pulse_color.r, pulse_color.g, pulse_color.b, 0.58)
	p_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	p_mat.emission_enabled = true
	p_mat.emission = pulse_color
	p_mat.emission_energy_multiplier = 1.15
	p_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pulse_mesh.material_override = p_mat
	_fx_root.add_child(pulse_mesh)

	var tw: Tween = create_tween()
	_register_tween(tw)
	tw.set_parallel(true)
	tw.tween_property(pulse_mesh, "scale", Vector3(1.12, 1.0, 1.12), 0.58).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(p_mat, "albedo_color:a", 0.0, 0.58).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(pulse_mesh):
			pulse_mesh.queue_free()
	)

	if floating_text != "":
		var pop_lbl: Label3D = Label3D.new()
		pop_lbl.text = floating_text
		if _bold_font != null:
			pop_lbl.font = _bold_font
		pop_lbl.font_size = 42
		pop_lbl.pixel_size = 0.0082
		pop_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		pop_lbl.no_depth_test = true
		pop_lbl.modulate = Color(pulse_color.lightened(0.32).r, pulse_color.lightened(0.32).g, pulse_color.lightened(0.32).b, 1.0)
		pop_lbl.outline_modulate = Color(0.03, 0.05, 0.04, 1.0)
		pop_lbl.outline_size = 10
		pop_lbl.position = Vector3(center.x, TILE_TOP_Y + 0.82, center.z)
		pop_lbl.scale = Vector3(0.45, 0.45, 0.45)
		_fx_root.add_child(pop_lbl)

		var l_tw: Tween = create_tween()
		_register_tween(l_tw)
		l_tw.set_parallel(true)
		l_tw.tween_property(pop_lbl, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		l_tw.tween_property(pop_lbl, "position:y", TILE_TOP_Y + 1.85, 0.96).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		l_tw.tween_property(pop_lbl, "modulate:a", 0.0, 0.36).set_delay(0.60)
		l_tw.tween_property(pop_lbl, "outline_modulate:a", 0.0, 0.36).set_delay(0.60)
		l_tw.chain().tween_callback(func() -> void:
			if is_instance_valid(pop_lbl):
				pop_lbl.queue_free()
		)

func _create_ping_ring(inner_r: float, outer_r: float, ring_color: Color, y_offset: float) -> MeshInstance3D:
	var ring_inst: MeshInstance3D = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = inner_r
	torus.outer_radius = outer_r
	ring_inst.mesh = torus
	ring_inst.position = Vector3(0.0, y_offset, 0.0)
	ring_inst.scale = Vector3(1.0, 0.25, 1.0)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(ring_color.r, ring_color.g, ring_color.b, 1.0)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(ring_color.r, ring_color.g, ring_color.b, 1.0)
	mat.emission_energy_multiplier = 1.15
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_inst.material_override = mat
	return ring_inst

func spawn_tactical_ping(tile_idx: int, ping_type: String, player_color: Color, duration_sec: float = 4.0) -> void:
	if _fx_root == null or not is_inside_tree():
		return
	if tile_idx < 0 or tile_idx >= _tile_centers_3d.size() or tile_idx >= _tile_bounds_xz.size():
		return

	var center: Vector3 = _tile_centers_3d[tile_idx]
	var rect_xz: Rect2 = _tile_bounds_xz[tile_idx]

	var ping_root: Node3D = Node3D.new()
	ping_root.name = "TacticalPingFX_%d" % tile_idx
	ping_root.add_to_group("tactical_ping_fx")
	ping_root.position = Vector3(center.x, TILE_TOP_Y + 0.045, center.z)
	_fx_root.add_child(ping_root)

	var label_text: String = "◎ ALVO"
	var accent_color: Color = Color("#D4A017")
	match ping_type.strip_edges().to_lower():
		"block":
			label_text = "⛔ BLOQUEAR"
			accent_color = Color("#D6453A")
		"buy":
			label_text = "★ COMPRAR"
			accent_color = Color("#E9C46A")
		"save":
			label_text = "◆ ECONOMIZAR"
			accent_color = Color("#52B788")
		"focus":
			label_text = "◎ FOCO"
			accent_color = Color("#F5CA5C")
		_:
			label_text = "◎ ALVO"
			accent_color = Color("#D4A017")

	var outer_radius: float = minf(rect_xz.size.x, rect_xz.size.y) * 0.42
	var inner_radius: float = outer_radius * 0.72
	var wave_color: Color = player_color.lerp(accent_color, 0.5)

	var ring_inst: MeshInstance3D = _create_ping_ring(inner_radius, outer_radius, player_color, 0.0)
	var ring_mat: StandardMaterial3D = ring_inst.material_override as StandardMaterial3D
	ping_root.add_child(ring_inst)

	var wave_inst: MeshInstance3D = _create_ping_ring(outer_radius * 0.88, outer_radius * 1.08, wave_color, 0.004)
	var wave_mat: StandardMaterial3D = wave_inst.material_override as StandardMaterial3D
	ping_root.add_child(wave_inst)

	var lbl: Label3D = Label3D.new()
	lbl.text = label_text
	if _bold_font != null:
		lbl.font = _bold_font
	lbl.font_size = 40
	lbl.pixel_size = 0.0085
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.outline_size = 10
	lbl.outline_modulate = Color(0.03, 0.05, 0.04, 1.0)
	lbl.modulate = Color(accent_color.r, accent_color.g, accent_color.b, 1.0)
	lbl.position = Vector3(0.0, 0.80, 0.0)
	ping_root.add_child(lbl)

	var safe_dur: float = maxf(0.2, duration_sec)
	var fade_dur: float = minf(0.8, safe_dur * 0.35)
	var fade_delay: float = maxf(0.0, safe_dur - fade_dur)

	var tw: Tween = create_tween()
	_register_tween(tw)
	tw.set_parallel(true)

	ping_root.scale = Vector3(0.65, 0.65, 0.65)
	tw.tween_property(ping_root, "scale", Vector3.ONE, minf(0.24, safe_dur * 0.25)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var base_lbl_y: float = 0.80
	var pulse_cycles: float = maxf(1.0, roundf(safe_dur))
	tw.tween_method(func(progress: float) -> void:
		var phase: float = progress * TAU * pulse_cycles
		var wave_factor: float = 0.5 - 0.5 * cos(phase)
		if is_instance_valid(wave_inst):
			var wave_xz: float = lerpf(1.0, 1.38, wave_factor)
			wave_inst.scale = Vector3(wave_xz, 0.25, wave_xz)
		if is_instance_valid(ring_inst):
			var ring_xz: float = lerpf(0.96, 1.05, 0.5 + 0.5 * sin(phase))
			ring_inst.scale = Vector3(ring_xz, 0.25, ring_xz)
		if is_instance_valid(lbl):
			lbl.position.y = base_lbl_y + 0.14 * (0.5 - 0.5 * cos(phase * 0.5))
	, 0.0, 1.0, safe_dur)

	tw.tween_property(ring_mat, "albedo_color:a", 0.0, fade_dur).set_delay(fade_delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(wave_mat, "albedo_color:a", 0.0, fade_dur).set_delay(fade_delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(lbl, "modulate:a", 0.0, fade_dur).set_delay(fade_delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(lbl, "outline_modulate:a", 0.0, fade_dur).set_delay(fade_delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(ping_root):
			ping_root.queue_free()
	)

# --- Peões 3D: Medalhões / Totens Temáticos Gaúchos Ilustrados ---

func _normalize_pawn_art_id(pawn_id: String) -> String:
	var key: String = pawn_id.strip_edges().to_upper()
	match key:
		"CUIA", "CHIMARRAO":
			return "cuia"
		"QUERO_QUERO":
			return "quero_quero"
		"ESPETO", "CHURRASCO":
			return "espeto"
		"CAVALO":
			return "cavalo"
		"CHAPEU":
			return "chapeu"
		"FACAO":
			return "facao"
		_:
			return "cuia"

func _try_load_pawn_art(pawn_id: String) -> Texture2D:
	var canonical: String = _normalize_pawn_art_id(pawn_id)
	var extensions: Array[String] = ["png", "webp", "svg"]
	for ext: String in extensions:
		var path: String = "res://assets/pawns/%s.%s" % [canonical, ext]
		if ResourceLoader.exists(path):
			var loaded: Resource = ResourceLoader.load(path)
			if loaded is Texture2D:
				return loaded as Texture2D
		var abs_path: String = ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_path):
			var img: Image = Image.load_from_file(abs_path)
			if img != null and not img.is_empty():
				return ImageTexture.create_from_image(img)
	return null

func setup_tokens(players: Array[Dictionary]) -> void:
	_kill_token_pose_tweens()
	_kill_camera_tweens()
	_last_building_levels.clear()
	if _halo_tween != null and _halo_tween.is_valid():
		_halo_tween.kill()
	_halo_tween = null
	if _dice_roll_tween != null and _dice_roll_tween.is_valid():
		_dice_roll_tween.kill()
	_dice_roll_tween = null
	for child: Node in _tokens_root.get_children():
		child.queue_free()
	_token_nodes.clear()
	_token_sculpts.clear()
	_token_medallions.clear()
	_token_stems.clear()
	_token_halos.clear()
	_token_jail_rings.clear()
	_jailed_player_ids.clear()
	_player_colors.clear()
	_player_teams.clear()
	_active_player_id = -1
	_total_players_count = players.size()

	for i: int in range(players.size()):
		var player: Dictionary = players[i]
		var pid: int = int(player.get("id", i))
		var t_id: int = int(player.get("team_id", -1))
		var t_name: String = str(player.get("team_name", ""))
		var t_hex: String = str(player.get("team_color_hex", ""))
		_player_teams[pid] = {
			"team_id": t_id,
			"team_name": t_name,
			"team_color_hex": t_hex
		}
		var custom_hex: String = str(player.get("color_hex", ""))
		if t_id >= 0 and t_hex != "":
			custom_hex = t_hex
		var token_color: Color = Color(custom_hex) if custom_hex != "" else TOKEN_COLORS[i % TOKEN_COLORS.size()]
		_player_colors[pid] = token_color

		var pawn_id: String = str(player.get("pawn_id", "cuia"))
		var pawn_code: String = str(player.get("pawn_code", "P%d" % (i + 1)))
		var pawn_node: Node3D = _build_gaucho_pawn_3d(pid, pawn_id, pawn_code, token_color, t_id >= 0)
		_tokens_root.add_child(pawn_node)
		_token_nodes[pid] = pawn_node

	_sync_token_medallions_to_camera(_is_2d_view, false)
	update_token_positions(players)

func set_active_player(player_id: int) -> void:
	_active_player_id = player_id
	if _halo_tween != null and _halo_tween.is_valid():
		_halo_tween.kill()
	_halo_tween = null
	if _dice_roll_tween != null and _dice_roll_tween.is_valid():
		_dice_roll_tween.kill()
	_dice_roll_tween = null

	for pid: int in _token_halos.keys():
		var halo: MeshInstance3D = _token_halos[pid]
		if halo == null or not is_instance_valid(halo):
			continue
		var token_node: Node3D = _token_nodes.get(pid, null)
		var show_halo: bool = (pid == player_id) and (token_node != null and token_node.visible)
		halo.visible = show_halo
		halo.scale = Vector3(1.0, 0.25, 1.0)
		if show_halo and is_inside_tree():
			_halo_tween = create_tween()
			_halo_tween.set_loops()
			_halo_tween.set_trans(Tween.TRANS_SINE)
			_halo_tween.set_ease(Tween.EASE_IN_OUT)
			_halo_tween.tween_property(halo, "scale", Vector3(1.12, 0.25, 1.12), 0.78)
			_halo_tween.tween_property(halo, "scale", Vector3(0.96, 0.25, 0.96), 0.78)

func _add_mesh_part(
	parent: Node3D,
	mesh: Mesh,
	pos: Vector3,
	mat: Material,
	rot_deg: Vector3 = Vector3.ZERO,
	scl: Vector3 = Vector3.ONE
) -> MeshInstance3D:
	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.mesh = mesh
	inst.position = pos
	inst.rotation_degrees = rot_deg
	inst.scale = scl
	inst.material_override = mat
	parent.add_child(inst)
	return inst

func _build_gaucho_pawn_3d(player_id: int, pawn_id: String, pawn_code: String, player_color: Color, is_team_member: bool = false) -> Node3D:
	var root: Node3D = Node3D.new()
	var vivid_col: Color = _boost_vivid_color(player_color)
	var player_mat: StandardMaterial3D = _make_vivid_material(vivid_col, 0.22, 0.16, 0.20)
	var player_rim_mat: StandardMaterial3D = _make_vivid_material(vivid_col.lightened(0.24), 0.18, 0.22, 0.22)
	var obsidian_mat: StandardMaterial3D = _make_vivid_material(Color("#121916"), 0.36, 0.22, 0.02)
	var gold_mat: StandardMaterial3D = _make_vivid_material(Color("#FFD166"), 0.22, 0.72, 0.14)

	# 1. Base pesada elegante com borda escura contrastante e corpo na cor saturada do jogador
	var halo_torus: TorusMesh = TorusMesh.new()
	halo_torus.inner_radius = 0.305
	halo_torus.outer_radius = 0.375
	halo_torus.rings = 36
	halo_torus.ring_segments = 12
	var halo_col: Color = Color("#FFE28A").lerp(vivid_col, 0.28)
	var halo_mat: StandardMaterial3D = StandardMaterial3D.new()
	halo_mat.albedo_color = Color(halo_col.r, halo_col.g, halo_col.b, 0.90)
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.roughness = 0.22
	halo_mat.metallic = 0.10
	halo_mat.emission_enabled = true
	halo_mat.emission = halo_col
	halo_mat.emission_energy_multiplier = 0.95
	var halo_inst: MeshInstance3D = _add_mesh_part(root, halo_torus, Vector3(0.0, 0.016, 0.0), halo_mat, Vector3.ZERO, Vector3(1.0, 0.25, 1.0))
	halo_inst.visible = false
	_token_halos[player_id] = halo_inst

	# Anel âmbar-alaranjado sutil sob a base quando o jogador está preso no Xadrez
	var jail_torus: TorusMesh = TorusMesh.new()
	jail_torus.inner_radius = 0.265
	jail_torus.outer_radius = 0.340
	jail_torus.rings = 32
	jail_torus.ring_segments = 10
	var jail_ring_mat: StandardMaterial3D = StandardMaterial3D.new()
	jail_ring_mat.albedo_color = Color(1.0, 0.56, 0.14, 0.88)
	jail_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	jail_ring_mat.roughness = 0.22
	jail_ring_mat.emission_enabled = true
	jail_ring_mat.emission = Color("#FF8C1A")
	jail_ring_mat.emission_energy_multiplier = 1.10
	var jail_ring_inst: MeshInstance3D = _add_mesh_part(root, jail_torus, Vector3(0.0, 0.022, 0.0), jail_ring_mat, Vector3.ZERO, Vector3(1.0, 0.30, 1.0))
	jail_ring_inst.visible = false
	_token_jail_rings[player_id] = jail_ring_inst

	var base_shadow: CylinderMesh = CylinderMesh.new()
	base_shadow.top_radius = 0.255
	base_shadow.bottom_radius = 0.275
	base_shadow.height = 0.042
	base_shadow.radial_segments = 32
	_add_mesh_part(root, base_shadow, Vector3(0.0, 0.021, 0.0), obsidian_mat)

	var base_disc: CylinderMesh = CylinderMesh.new()
	base_disc.top_radius = 0.232
	base_disc.bottom_radius = 0.245
	base_disc.height = 0.048
	base_disc.radial_segments = 32
	_add_mesh_part(root, base_disc, Vector3(0.0, 0.058, 0.0), player_mat)

	if is_team_member:
		var team_collar: TorusMesh = TorusMesh.new()
		team_collar.inner_radius = 0.244
		team_collar.outer_radius = 0.280
		team_collar.rings = 32
		team_collar.ring_segments = 10
		_add_mesh_part(root, team_collar, Vector3(0.0, 0.048, 0.0), gold_mat, Vector3.ZERO, Vector3(1.0, 0.48, 1.0))

	# Haste dourada discreta que sustenta o medalhão na vista 3D isométrica (retrai automaticamente no 2D)
	var stem_cyl: CylinderMesh = CylinderMesh.new()
	stem_cyl.top_radius = 0.055
	stem_cyl.bottom_radius = 0.088
	stem_cyl.height = 0.18
	stem_cyl.radial_segments = 20
	var stem_inst: MeshInstance3D = _add_mesh_part(root, stem_cyl, Vector3(0.0, 0.155, 0.0), gold_mat)
	_token_stems[player_id] = stem_inst

	# Escultura 3D tematica do peao (Blender GLB) com tinting na cor do jogador
	var pawn_glb_path: String = "res://assets/models/pawn_%s.glb" % pawn_id
	var sculpt_glb: Node3D = _instantiate_glb_model(pawn_glb_path)
	if sculpt_glb != null:
		sculpt_glb.name = "SculptPawn"
		sculpt_glb.position = Vector3(0.0, 0.082, 0.0)
		sculpt_glb.rotation_degrees = Vector3(0.0, -56.0, 0.0)
		sculpt_glb.scale = Vector3(1.12, 1.12, 1.12)
		_tint_glb_material(sculpt_glb, "PlayerPrimary", player_mat)
		root.add_child(sculpt_glb)
		_token_sculpts[player_id] = sculpt_glb

	# 2. Medalhão / Totem circular 3D com a cor do jogador, aro contrastante e ilustração 256x256 nítida
	var medallion: Node3D = Node3D.new()
	medallion.name = "Medallion"
	root.add_child(medallion)
	_token_medallions[player_id] = medallion

	var coin_body: CylinderMesh = CylinderMesh.new()
	coin_body.top_radius = 0.335
	coin_body.bottom_radius = 0.335
	coin_body.height = 0.072
	coin_body.radial_segments = 36
	_add_mesh_part(medallion, coin_body, Vector3.ZERO, player_mat)

	var outer_bevel: TorusMesh = TorusMesh.new()
	outer_bevel.inner_radius = 0.312
	outer_bevel.outer_radius = 0.360
	outer_bevel.rings = 36
	outer_bevel.ring_segments = 14
	_add_mesh_part(medallion, outer_bevel, Vector3(0.0, 0.014, 0.0), player_rim_mat, Vector3.ZERO, Vector3(1.0, 0.72, 1.0))

	var dark_edge: TorusMesh = TorusMesh.new()
	dark_edge.inner_radius = 0.345
	dark_edge.outer_radius = 0.370
	dark_edge.rings = 36
	dark_edge.ring_segments = 12
	_add_mesh_part(medallion, dark_edge, Vector3(0.0, -0.012, 0.0), obsidian_mat, Vector3.ZERO, Vector3(1.0, 0.78, 1.0))

	var pawn_tex: Texture2D = _try_load_pawn_art(pawn_id)
	if pawn_tex != null:
		var emblem_quad: PlaneMesh = PlaneMesh.new()
		emblem_quad.size = Vector2(0.58, 0.58)
		var emblem_mat: StandardMaterial3D = StandardMaterial3D.new()
		emblem_mat.albedo_texture = pawn_tex
		emblem_mat.albedo_color = Color.WHITE
		emblem_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		emblem_mat.roughness = 0.32
		emblem_mat.metallic = 0.06
		emblem_mat.emission_enabled = true
		emblem_mat.emission_texture = pawn_tex
		emblem_mat.emission_energy_multiplier = 0.22
		emblem_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_add_mesh_part(medallion, emblem_quad, Vector3(0.0, 0.041, 0.0), emblem_mat)
	else:
		var fallback_lbl: Label3D = Label3D.new()
		fallback_lbl.text = pawn_code
		if _bold_font != null:
			fallback_lbl.font = _bold_font
		fallback_lbl.font_size = 44
		fallback_lbl.pixel_size = 0.0055
		fallback_lbl.modulate = Color("#FFFDF8")
		fallback_lbl.outline_modulate = Color("#0D1511")
		fallback_lbl.outline_size = 8
		fallback_lbl.position = Vector3(0.0, 0.044, 0.0)
		fallback_lbl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		medallion.add_child(fallback_lbl)

	# Verso acabado do medalhão com anel dourado
	var back_ring: TorusMesh = TorusMesh.new()
	back_ring.inner_radius = 0.22
	back_ring.outer_radius = 0.26
	back_ring.rings = 28
	back_ring.ring_segments = 10
	_add_mesh_part(medallion, back_ring, Vector3(0.0, -0.036, 0.0), gold_mat, Vector3.ZERO, Vector3(1.0, 0.45, 1.0))

	return root

func _get_jail_cell_slot_world_pos(slot_idx: int, occupants_count: int) -> Vector3:
	if _tile_centers_3d.size() <= JAIL_TILE_INDEX:
		return Vector3(0.0, TILE_TOP_Y + 0.038, 0.0)
	var center: Vector3 = _tile_centers_3d[JAIL_TILE_INDEX] + JAIL_CELL_LOCAL_OFFSET
	var total: int = maxi(1, occupants_count)
	var clamped: int = clampi(slot_idx, 0, total - 1)
	var cols: int = mini(3, total) if total <= 3 else (2 if total <= 4 else 3)
	var row: int = floori(float(clamped) / float(cols))
	var col: int = clamped % cols
	var rows_total: int = ceili(float(total) / float(cols))
	var cols_in_row: int = mini(cols, total - row * cols)
	var ox: float = (float(col) - float(cols_in_row - 1) * 0.5) * 0.38
	var oz: float = (float(row) - float(rows_total - 1) * 0.5) * 0.42
	return Vector3(center.x + ox, TILE_TOP_Y + 0.038, center.z + oz)

func _get_jail_visit_slot_world_pos(slot_idx: int, occupants_count: int) -> Vector3:
	if _tile_centers_3d.size() <= JAIL_TILE_INDEX:
		return Vector3(0.0, TILE_TOP_Y, 0.0)
	var center: Vector3 = _tile_centers_3d[JAIL_TILE_INDEX]
	# Corredor externo de "Só de Visita" fora das grades (esquerda e frente da cela)
	var visit_slots: Array[Vector2] = [
		Vector2(-0.84, 0.44),
		Vector2(-0.84, -0.16),
		Vector2(-0.22, 0.54),
		Vector2(0.42, 0.54),
		Vector2(-0.84, -0.74),
		Vector2(0.92, 0.54)
	]
	var safe_idx: int = clampi(slot_idx, 0, visit_slots.size() - 1)
	if occupants_count == 1:
		safe_idx = 0
	var off: Vector2 = visit_slots[safe_idx]
	return Vector3(center.x + off.x, TILE_TOP_Y, center.z + off.y)

func _get_token_slot_world_pos(slot_idx: int, tile_idx: int, occupants_count: int = -1) -> Vector3:
	if _tile_centers_3d.is_empty():
		return Vector3(0.0, TILE_TOP_Y, 0.0)
	var safe_tile: int = posmod(tile_idx, _tile_centers_3d.size())
	if safe_tile == JAIL_TILE_INDEX:
		return _get_jail_visit_slot_world_pos(slot_idx, maxi(1, occupants_count))
	var center: Vector3 = _tile_centers_3d[safe_tile]
	var total: int = maxi(1, occupants_count if occupants_count > 0 else _total_players_count)
	var clamped_slot: int = clampi(slot_idx, 0, total - 1)

	# Cantos 0, 20 e 30 (2.64 x 2.64): zona frontal limpa abaixo dos marcos 3D e acima da faixa de título
	if safe_tile == 0 or safe_tile == 20 or safe_tile == 30:
		var c_col: int = clamped_slot % 3
		var c_row: int = floori(float(clamped_slot) / 3.0)
		var c_cols_in_row: int = mini(3, total - c_row * 3)
		var c_rows: int = 2 if total > 3 else 1
		var c_ox: float = (float(c_col) - float(c_cols_in_row - 1) * 0.5) * 0.72
		var c_oz: float = (float(c_row) - float(c_rows - 1) * 0.5) * 0.50 + 0.24
		return Vector3(center.x + c_ox, TILE_TOP_Y, center.z + c_oz)

	# Casas superior/inferior (0.89 largura x 2.64 profundidade): grade 2x3 ao longo da profundidade radial
	if safe_tile < 10 or (safe_tile > 20 and safe_tile < 30):
		var col: int = clamped_slot % 2
		var row: int = floori(float(clamped_slot) / 2.0)
		var cols_in_row: int = mini(2, total - row * 2)
		var rows_total: int = ceili(float(total) / 2.0)
		var ox: float = (float(col) - float(cols_in_row - 1) * 0.5) * 0.42
		var radial_bias: float = 0.34 if safe_tile < 10 else -0.22
		var oz: float = radial_bias + (float(row) - float(rows_total - 1) * 0.5) * 0.56
		return Vector3(center.x + ox, TILE_TOP_Y, center.z + oz)

	# Casas esquerda/direita (2.64 largura x 0.89 profundidade): grade 3x2 ao longo da largura radial
	var s_col: int = clamped_slot % 3
	var s_row: int = floori(float(clamped_slot) / 3.0)
	var s_cols_in_row: int = mini(3, total - s_row * 3)
	var s_rows_total: int = 2 if total > 3 else 1
	var side_bias: float = -0.26 if safe_tile < 20 else 0.26
	var s_ox: float = side_bias + (float(s_col) - float(s_cols_in_row - 1) * 0.5) * 0.56
	var s_oz: float = (float(s_row) - float(s_rows_total - 1) * 0.5) * 0.42
	return Vector3(center.x + s_ox, TILE_TOP_Y, center.z + s_oz)

func update_token_positions(players: Array[Dictionary]) -> void:
	if _tile_centers_3d.is_empty():
		return
	_latest_players_snapshot = players.duplicate(true)
	_total_players_count = players.size()
	_jailed_player_ids.clear()
	var tile_groups: Dictionary[int, Array] = {}
	var jail_inmates: Array[int] = []
	var jail_visitors: Array[int] = []

	for i: int in range(players.size()):
		var player: Dictionary = players[i]
		var pid: int = int(player.get("id", i))
		if not _token_nodes.has(pid):
			continue
		var token: Node3D = _token_nodes[pid]
		var j_ring: MeshInstance3D = _token_jail_rings.get(pid, null)
		if bool(player.get("bankrupt", false)):
			token.visible = false
			if j_ring != null and is_instance_valid(j_ring):
				j_ring.visible = false
			continue
		token.visible = true
		var pos_idx: int = posmod(int(player.get("position", 0)), _tile_centers_3d.size())
		var is_jailed: bool = (pos_idx == JAIL_TILE_INDEX) and bool(player.get("in_jail", false))
		if j_ring != null and is_instance_valid(j_ring):
			j_ring.visible = is_jailed
			j_ring.scale = Vector3(1.0, 0.30, 1.0)
		if pos_idx == JAIL_TILE_INDEX:
			if is_jailed:
				jail_inmates.append(pid)
				_jailed_player_ids.append(pid)
			else:
				jail_visitors.append(pid)
		else:
			if not tile_groups.has(pos_idx):
				tile_groups[pos_idx] = []
			tile_groups[pos_idx].append(pid)

	for tile_idx: int in tile_groups.keys():
		var occupants: Array = tile_groups[tile_idx]
		var occ_count: int = occupants.size()
		for occ_i: int in range(occ_count):
			var pid: int = int(occupants[occ_i])
			if pid == _moving_player_id:
				continue
			var token: Node3D = _token_nodes[pid]
			token.position = _get_token_slot_world_pos(occ_i, tile_idx, occ_count)

	var inmate_count: int = jail_inmates.size()
	for in_i: int in range(inmate_count):
		var in_pid: int = jail_inmates[in_i]
		if in_pid == _moving_player_id:
			continue
		var in_token: Node3D = _token_nodes[in_pid]
		in_token.position = _get_jail_cell_slot_world_pos(in_i, inmate_count)

	var visit_count: int = jail_visitors.size()
	for v_i: int in range(visit_count):
		var v_pid: int = jail_visitors[v_i]
		if v_pid == _moving_player_id:
			continue
		var v_token: Node3D = _token_nodes[v_pid]
		v_token.position = _get_jail_visit_slot_world_pos(v_i, visit_count)

func animate_token_move(player_id: int, from_pos: int, steps: int, players: Array[Dictionary]) -> bool:
	if not _token_nodes.has(player_id) or _tile_centers_3d.is_empty():
		update_token_positions(players)
		return true

	var expected_token: int = _anim_token
	_moving_player_id = player_id
	_user_overrode_move_camera = false
	_latest_players_snapshot = players.duplicate(true)
	var token: Node3D = _token_nodes[player_id]
	var board_len: int = _tile_centers_3d.size()
	var step_dir: int = 1 if steps >= 0 else -1
	var total_hops: int = absi(steps)

	var current_tile: int = from_pos
	for hop_idx: int in range(total_hops):
		if expected_token != _anim_token or not is_inside_tree():
			if _moving_player_id == player_id:
				_moving_player_id = -1
			return false
		current_tile = posmod(current_tile + step_dir, board_len)
		var target_pos: Vector3 = _get_token_slot_world_pos(0, current_tile, 1)
		var start_pos: Vector3 = token.position
		var mid_pos: Vector3 = start_pos.lerp(target_pos, 0.5)
		mid_pos.y = TILE_TOP_Y + 0.72

		# Câmera dinâmica acompanha bem de perto o peão na Vista Isométrica (nunca interfere na Conferência 2D ou controle manual)
		if not _is_2d_view and _camera_follow_enabled and not _user_overrode_move_camera:
			var is_last_hop: bool = (hop_idx == total_hops - 1)
			_focus_camera_on_world_pos(target_pos, 0.48 if is_last_hop else 0.54, 0.22 if is_last_hop else 0.18)

		var tw: Tween = create_tween()
		_register_tween(tw)
		tw.set_parallel(true)
		tw.tween_property(token, "position:x", target_pos.x, 0.19).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(token, "position:z", target_pos.z, 0.19).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(token, "position:y", mid_pos.y, 0.095).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(token, "scale", Vector3(0.94, 1.12, 0.94), 0.095).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.chain().tween_property(token, "position:y", target_pos.y, 0.095).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(token, "scale", Vector3(1.06, 0.93, 1.06), 0.075).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.chain().tween_property(token, "scale", Vector3.ONE, 0.045).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		hop_step_played.emit()
		await tw.finished
		if expected_token != _anim_token or not is_inside_tree():
			if _moving_player_id == player_id:
				_moving_player_id = -1
			return false
		if hop_idx < total_hops - 1:
			await get_tree().create_timer(0.025).timeout

	if _moving_player_id == player_id:
		_moving_player_id = -1
	update_token_positions(_latest_players_snapshot if not _latest_players_snapshot.is_empty() else players)
	if not _is_2d_view and _camera_follow_enabled and not _user_overrode_move_camera:
		_schedule_camera_overview_return(0.55)
	return true

func get_player_token_screen_position(player_id: int) -> Vector2:
	if not is_inside_tree() or not _token_nodes.has(player_id):
		return Vector2(-1.0, -1.0)
	if _camera == null or _sub_viewport == null or _viewport_container == null:
		return Vector2(-1.0, -1.0)
	var token: Node3D = _token_nodes[player_id]
	if token == null or not is_instance_valid(token) or not token.visible:
		return Vector2(-1.0, -1.0)
	var world_pos: Vector3 = token.global_position + Vector3(0.0, 0.90, 0.0)
	if _camera.is_position_behind(world_pos):
		return Vector2(-1.0, -1.0)
	var sv_size: Vector2 = Vector2(_sub_viewport.size)
	var c_rect: Rect2 = _viewport_container.get_global_rect()
	if sv_size.x <= 0.0 or sv_size.y <= 0.0 or c_rect.size.x <= 0.0 or c_rect.size.y <= 0.0:
		return Vector2(-1.0, -1.0)
	var sub_pos: Vector2 = _camera.unproject_position(world_pos)
	return Vector2(
		c_rect.position.x + (sub_pos.x * c_rect.size.x / sv_size.x),
		c_rect.position.y + (sub_pos.y * c_rect.size.y / sv_size.y)
	)

# --- Dados 3D no Centro do Tabuleiro ---

func _build_center_dice() -> void:
	_dice_nodes.clear()
	var rest_positions: Array[Vector3] = [
		Vector3(-2.45, DICE_REST_Y, 0.78),
		Vector3(-1.25, DICE_REST_Y, 1.48)
	]
	for i: int in range(2):
		var die: Node3D = _create_single_die_3d()
		die.position = rest_positions[i]
		die.quaternion = _get_die_face_quaternion(i + 1, float(i) * 0.35 - 0.15)
		_center_root.add_child(die)
		_dice_nodes.append(die)

func _create_single_die_3d() -> Node3D:
	var die_glb: Node3D = _instantiate_glb_model("res://assets/models/dado_pampa.glb")
	if die_glb != null:
		return die_glb
	var root: Node3D = Node3D.new()
	var die_size: float = 0.66
	var half: float = die_size * 0.5

	var cube: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(die_size, die_size, die_size)
	cube.mesh = box
	cube.material_override = _make_material(Color("#FAF6EE"), 0.30, 0.05)
	root.add_child(cube)

	var dark_pip: StandardMaterial3D = _make_material(Color("#1A201C"), 0.4, 0.05)
	var red_pip: StandardMaterial3D = _make_material(Color("#C1121F"), 0.35, 0.05)
	var off: float = 0.17

	# Face 1 (+Y)
	_add_pip(root, Vector3(0.0, half + 0.008, 0.0), Vector3.ZERO, red_pip)
	# Face 6 (-Y)
	for sx: float in [-off, off]:
		for sz: float in [-off, 0.0, off]:
			_add_pip(root, Vector3(sx, -half - 0.008, sz), Vector3(PI, 0.0, 0.0), dark_pip)
	# Face 2 (+Z)
	_add_pip(root, Vector3(-off, off, half + 0.008), Vector3(PI * 0.5, 0.0, 0.0), dark_pip)
	_add_pip(root, Vector3(off, -off, half + 0.008), Vector3(PI * 0.5, 0.0, 0.0), dark_pip)
	# Face 5 (-Z)
	_add_pip(root, Vector3(0.0, 0.0, -half - 0.008), Vector3(-PI * 0.5, 0.0, 0.0), dark_pip)
	for sx: float in [-off, off]:
		for sy: float in [-off, off]:
			_add_pip(root, Vector3(sx, sy, -half - 0.008), Vector3(-PI * 0.5, 0.0, 0.0), dark_pip)
	# Face 3 (+X)
	_add_pip(root, Vector3(half + 0.008, 0.0, 0.0), Vector3(0.0, 0.0, -PI * 0.5), dark_pip)
	_add_pip(root, Vector3(half + 0.008, off, -off), Vector3(0.0, 0.0, -PI * 0.5), dark_pip)
	_add_pip(root, Vector3(half + 0.008, -off, off), Vector3(0.0, 0.0, -PI * 0.5), dark_pip)
	# Face 4 (-X)
	for sy: float in [-off, off]:
		for sz: float in [-off, off]:
			_add_pip(root, Vector3(-half - 0.008, sy, sz), Vector3(0.0, 0.0, PI * 0.5), dark_pip)

	return root

func _add_pip(parent: Node3D, pos: Vector3, rot_rad: Vector3, mat: StandardMaterial3D) -> void:
	var pip: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.056
	cyl.bottom_radius = 0.056
	cyl.height = 0.018
	pip.mesh = cyl
	pip.position = pos
	pip.rotation = rot_rad
	pip.material_override = mat
	parent.add_child(pip)

func get_die_local_face_normal(face_value: int) -> Vector3:
	match clampi(face_value, 1, 6):
		1:
			return Vector3.UP
		2:
			return Vector3.BACK # +Z
		3:
			return Vector3.RIGHT # +X
		4:
			return Vector3.LEFT # -X
		5:
			return Vector3.FORWARD # -Z
		_:
			return Vector3.DOWN # -Y

func _get_die_face_quaternion(face_value: int, yaw_rad: float) -> Quaternion:
	var face_euler: Vector3 = Vector3.ZERO
	match clampi(face_value, 1, 6):
		1:
			face_euler = Vector3(0.0, 0.0, 0.0)
		2:
			face_euler = Vector3(-PI * 0.5, 0.0, 0.0)
		3:
			face_euler = Vector3(0.0, 0.0, PI * 0.5)
		4:
			face_euler = Vector3(0.0, 0.0, -PI * 0.5)
		5:
			face_euler = Vector3(PI * 0.5, 0.0, 0.0)
		_:
			face_euler = Vector3(PI, 0.0, 0.0)
	var face_basis: Basis = Basis.from_euler(face_euler)
	var yaw_basis: Basis = Basis(Vector3.UP, yaw_rad)
	return (yaw_basis * face_basis).get_rotation_quaternion().normalized()

func pick_dice_rest_positions() -> Array[Vector3]:
	var arena_min: Vector2 = Vector2(-2.95, 0.30)
	var arena_max: Vector2 = Vector2(-0.65, 2.05)
	for _attempt: int in range(32):
		var p1_xz: Vector2 = Vector2(randf_range(arena_min.x, -1.65), randf_range(arena_min.y, arena_max.y))
		var p2_xz: Vector2 = Vector2(randf_range(-1.75, arena_max.x), randf_range(arena_min.y, arena_max.y))
		if p1_xz.distance_to(p2_xz) < DICE_MIN_SEPARATION_XZ:
			continue
		if p1_xz.distance_to(DICE_DECK_CENTER_XZ) < DICE_DECK_CLEARANCE_XZ:
			continue
		if p2_xz.distance_to(DICE_DECK_CENTER_XZ) < DICE_DECK_CLEARANCE_XZ:
			continue
		return [
			Vector3(p1_xz.x, DICE_REST_Y, p1_xz.y),
			Vector3(p2_xz.x, DICE_REST_Y, p2_xz.y)
		]
	return [
		Vector3(-2.45, DICE_REST_Y, 0.78),
		Vector3(-1.25, DICE_REST_Y, 1.48)
	]

func play_dice_roll(d1: int, d2: int) -> bool:
	if _dice_nodes.size() < 2 or not is_inside_tree():
		return true

	if _dice_roll_tween != null and _dice_roll_tween.is_valid():
		_dice_roll_tween.kill()
		_dice_roll_tween = null

	var expected_token: int = _anim_token
	var values: Array[int] = [clampi(d1, 1, 6), clampi(d2, 1, 6)]
	var targets: Array[Vector3] = pick_dice_rest_positions()
	var start_positions: Array[Vector3] = []
	var start_quats: Array[Quaternion] = []
	var final_quats: Array[Quaternion] = []
	var spin_axes: Array[Vector3] = []
	var spin_angles: Array[float] = []

	for i: int in range(2):
		var die: Node3D = _dice_nodes[i]
		var t_pos: Vector3 = targets[i]
		var s_pos: Vector3 = Vector3(
			clampf(t_pos.x + randf_range(-0.75, 0.75), -3.20, -0.45),
			DICE_REST_Y + 2.15,
			clampf(t_pos.z + randf_range(-0.65, 0.65), 0.15, 2.25)
		)
		var s_quat: Quaternion = Quaternion.from_euler(Vector3(
			randf_range(0.0, TAU),
			randf_range(0.0, TAU),
			randf_range(0.0, TAU)
		)).normalized()
		var f_quat: Quaternion = _get_die_face_quaternion(values[i], randf_range(-0.45, 0.45))
		var axis: Vector3 = Vector3(randf_range(-1.0, 1.0), randf_range(0.35, 1.0), randf_range(-1.0, 1.0))
		if axis.length_squared() < 0.001:
			axis = Vector3(0.577, 0.577, 0.577)
		axis = axis.normalized()
		var angle_rad: float = randf_range(TAU * 2.4, TAU * 3.4)

		start_positions.append(s_pos)
		start_quats.append(s_quat)
		final_quats.append(f_quat)
		spin_axes.append(axis)
		spin_angles.append(angle_rad)

		die.position = s_pos
		die.quaternion = s_quat

	var step_fn: Callable = func(t: float) -> void:
		if not is_inside_tree() or _dice_nodes.size() < 2:
			return
		var move_w: float = clampf(t / 0.92, 0.0, 1.0)
		var horiz_t: float = 1.0 - pow(1.0 - move_w, 2.2)
		var y_off: float = 0.0
		if t < 0.44:
			var u1: float = t / 0.44
			y_off = (1.0 - u1 * u1) * 2.15
		elif t < 0.74:
			var u2: float = (t - 0.44) / 0.30
			y_off = 4.0 * u2 * (1.0 - u2) * 0.68
		elif t < 0.92:
			var u3: float = (t - 0.74) / 0.18
			y_off = 4.0 * u3 * (1.0 - u3) * 0.20

		var rot_t: float = 1.0 - pow(1.0 - clampf(t, 0.0, 1.0), 1.8)
		var settle_w: float = smoothstep(0.52, 0.95, t)
		for idx: int in range(2):
			var d_node: Node3D = _dice_nodes[idx]
			if d_node == null or not is_instance_valid(d_node):
				continue
			if t >= 0.999:
				d_node.position = targets[idx]
				d_node.quaternion = final_quats[idx]
			else:
				var p_xz: Vector3 = start_positions[idx].lerp(targets[idx], horiz_t)
				d_node.position = Vector3(p_xz.x, DICE_REST_Y + y_off, p_xz.z)
				var tumble_q: Quaternion = (Quaternion(spin_axes[idx], spin_angles[idx] * rot_t) * start_quats[idx]).normalized()
				d_node.quaternion = tumble_q.slerp(final_quats[idx], settle_w).normalized()

	var roll_tw: Tween = create_tween()
	_dice_roll_tween = roll_tw
	_register_tween(roll_tw)
	roll_tw.tween_method(step_fn, 0.0, 1.0, 0.84)
	await roll_tw.finished
	if _dice_roll_tween == roll_tw:
		_dice_roll_tween = null

	if expected_token == _anim_token and is_inside_tree() and _dice_nodes.size() >= 2:
		for idx: int in range(2):
			if _dice_nodes[idx] != null and is_instance_valid(_dice_nodes[idx]):
				_dice_nodes[idx].position = targets[idx]
				_dice_nodes[idx].quaternion = final_quats[idx]

	return expected_token == _anim_token and is_inside_tree()

# --- Pilha Animada de Cartas 'Sorte ou Azar, Tchê!' ---

func _build_center_chance_deck() -> void:
	_deck_root = Node3D.new()
	_deck_root.position = Vector3(1.52, 0.08, 0.90)
	_deck_root.rotation_degrees = Vector3(0.0, -9.0, 0.0)
	_center_root.add_child(_deck_root)

	var gold_mat: StandardMaterial3D = _make_material(Color("#D4AF37"), 0.34, 0.48)
	var pad: MeshInstance3D = MeshInstance3D.new()
	var pad_box: BoxMesh = BoxMesh.new()
	pad_box.size = Vector3(3.16, 0.024, 2.08)
	pad.mesh = pad_box
	pad.material_override = gold_mat
	_deck_root.add_child(pad)

	var card_back_mat: StandardMaterial3D = _make_material(Color("#1A4737"), 0.44, 0.14)
	if ResourceLoader.exists("res://assets/brand/chance_card_bg.jpg"):
		var bg_tex: Texture2D = load("res://assets/brand/chance_card_bg.jpg") as Texture2D
		if bg_tex != null:
			card_back_mat.albedo_texture = bg_tex
			card_back_mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	var card_edge_mat: StandardMaterial3D = _make_material(Color("#F4EFE4"), 0.65, 0.0)
	var stack_layers: int = 7
	for layer_i: int in range(stack_layers):
		var c: MeshInstance3D = MeshInstance3D.new()
		var c_box: BoxMesh = BoxMesh.new()
		c_box.size = Vector3(2.94, 0.038, 1.88)
		c.mesh = c_box
		c.position = Vector3(0.0, 0.032 + float(layer_i) * 0.042, 0.0)
		c.material_override = card_back_mat if layer_i == stack_layers - 1 else card_edge_mat
		_deck_root.add_child(c)

	# Moldura dourada fina gravada no topo do baralho
	var top_y: float = 0.032 + float(stack_layers - 1) * 0.042 + 0.022
	var trim_w: float = 2.66
	var trim_d: float = 1.60
	var trim_bars: Array[Dictionary] = [
		{ "pos": Vector3(0.0, top_y, -trim_d * 0.5), "size": Vector3(trim_w, 0.012, 0.045) },
		{ "pos": Vector3(0.0, top_y, trim_d * 0.5), "size": Vector3(trim_w, 0.012, 0.045) },
		{ "pos": Vector3(-trim_w * 0.5, top_y, 0.0), "size": Vector3(0.045, 0.012, trim_d) },
		{ "pos": Vector3(trim_w * 0.5, top_y, 0.0), "size": Vector3(0.045, 0.012, trim_d) }
	]
	for tb: Dictionary in trim_bars:
		var t_mesh: MeshInstance3D = MeshInstance3D.new()
		var t_box: BoxMesh = BoxMesh.new()
		t_box.size = tb["size"]
		t_mesh.mesh = t_box
		t_mesh.position = tb["pos"]
		t_mesh.material_override = gold_mat
		_deck_root.add_child(t_mesh)

	var deck_lbl: Label3D = Label3D.new()
	deck_lbl.text = "SORTE OU AZAR\nTCHÊ!"
	if _bold_font != null:
		deck_lbl.font = _bold_font
	_configure_crisp_label3d(deck_lbl, 38, 0.0074, 6)
	deck_lbl.modulate = Color("#F8D568")
	deck_lbl.outline_modulate = Color("#08120D")
	deck_lbl.position = Vector3(0.0, top_y + 0.014, 0.0)
	deck_lbl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_deck_root.add_child(deck_lbl)

	# Carta animada elegante que descola do topo da pilha sem sobrepor o título central
	_anim_card_node = Node3D.new()
	_anim_card_node.visible = false
	_center_root.add_child(_anim_card_node)

	var anim_mesh: MeshInstance3D = MeshInstance3D.new()
	var anim_box: BoxMesh = BoxMesh.new()
	anim_box.size = Vector3(2.94, 0.042, 1.88)
	anim_mesh.mesh = anim_box
	anim_mesh.material_override = _make_material(Color("#FAF6EE"), 0.36, 0.06)
	_anim_card_node.add_child(anim_mesh)

	var trim_mesh: MeshInstance3D = MeshInstance3D.new()
	var trim_box: BoxMesh = BoxMesh.new()
	trim_box.size = Vector3(3.06, 0.028, 2.00)
	trim_mesh.mesh = trim_box
	trim_mesh.position = Vector3(0.0, -0.008, 0.0)
	trim_mesh.material_override = gold_mat
	_anim_card_node.add_child(trim_mesh)

	var header_strip: MeshInstance3D = MeshInstance3D.new()
	var header_box: BoxMesh = BoxMesh.new()
	header_box.size = Vector3(2.94, 0.012, 0.42)
	header_strip.mesh = header_box
	header_strip.position = Vector3(0.0, 0.024, -0.73)
	header_strip.material_override = _make_material(Color("#1A4737"), 0.44, 0.08)
	_anim_card_node.add_child(header_strip)

	var header_lbl: Label3D = Label3D.new()
	header_lbl.text = "SORTE OU AZAR, TCHÊ!"
	if _bold_font != null:
		header_lbl.font = _bold_font
	_configure_crisp_label3d(header_lbl, 24, 0.0052, 5)
	header_lbl.modulate = Color("#F8D568")
	header_lbl.outline_modulate = Color("#08120D")
	header_lbl.position = Vector3(0.0, 0.035, -0.73)
	header_lbl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_anim_card_node.add_child(header_lbl)

	_anim_card_label = Label3D.new()
	_anim_card_label.text = ""
	if _bold_font != null:
		_anim_card_label.font = _bold_font
	_configure_crisp_label3d(_anim_card_label, 24, 0.0052, 0)
	_anim_card_label.width = 480.0 / 0.5
	_anim_card_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_anim_card_label.modulate = Color("#16211B")
	_anim_card_label.position = Vector3(0.0, 0.035, 0.14)
	_anim_card_label.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_anim_card_node.add_child(_anim_card_label)

func play_chance_card_animation(card_text: String, hold_sec: float = 0.22) -> bool:
	if _anim_card_node == null or _deck_root == null or not is_inside_tree():
		return true

	var expected_token: int = _anim_token
	var trimmed_text: String = card_text if card_text.length() <= 72 else (card_text.substr(0, 69) + "...")
	_anim_card_label.text = trimmed_text

	# Saque limpo no próprio quadrante da pilha (sem invadir o título central nem textos flutuantes)
	var deck_top_pos: Vector3 = _deck_root.position + Vector3(0.0, 0.34, 0.0)
	var deck_rot: Vector3 = _deck_root.rotation_degrees
	var lift_pos: Vector3 = _deck_root.position + Vector3(0.28, 1.05, 0.32)
	var lift_rot: Vector3 = Vector3(0.0, deck_rot.y, 0.0) if _is_2d_view else Vector3(12.0, deck_rot.y + 8.0, -4.0)

	_anim_card_node.position = deck_top_pos
	_anim_card_node.rotation_degrees = deck_rot
	_anim_card_node.scale = Vector3(0.96, 0.96, 0.96)
	_anim_card_node.visible = true

	var lift_tw: Tween = create_tween()
	_register_tween(lift_tw)
	lift_tw.set_parallel(true)
	lift_tw.set_trans(Tween.TRANS_CUBIC)
	lift_tw.set_ease(Tween.EASE_OUT)
	lift_tw.tween_property(_anim_card_node, "position", lift_pos, 0.28)
	lift_tw.tween_property(_anim_card_node, "rotation_degrees", lift_rot, 0.28)
	lift_tw.tween_property(_anim_card_node, "scale", Vector3(1.08, 1.08, 1.08), 0.28)
	await lift_tw.finished
	if expected_token != _anim_token or not is_inside_tree():
		return false

	var safe_hold: float = clampf(hold_sec, 0.08, 0.40)
	await get_tree().create_timer(safe_hold).timeout
	if expected_token != _anim_token or not is_inside_tree():
		return false

	var return_tw: Tween = create_tween()
	_register_tween(return_tw)
	return_tw.set_parallel(true)
	return_tw.set_trans(Tween.TRANS_CUBIC)
	return_tw.set_ease(Tween.EASE_IN_OUT)
	return_tw.tween_property(_anim_card_node, "position", deck_top_pos, 0.22)
	return_tw.tween_property(_anim_card_node, "rotation_degrees", deck_rot, 0.22)
	return_tw.tween_property(_anim_card_node, "scale", Vector3(0.94, 0.94, 0.94), 0.22)
	await return_tw.finished
	if expected_token != _anim_token or not is_inside_tree():
		return false

	_anim_card_node.visible = false
	return true
