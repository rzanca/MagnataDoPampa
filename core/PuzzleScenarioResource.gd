class_name PuzzleScenarioResource
extends Resource

const PUZZLE_PROGRESS_PATH: String = "user://puzzle_progress.cfg"

@export var scenario_id: String = ""
@export var title: String = ""
@export var description: String = ""
@export var max_turns: int = 3
@export var initial_cash: Dictionary[int, int] = {}
@export var initial_ownership: Dictionary[int, int] = {}
@export var initial_buildings: Dictionary[int, int] = {}
@export var initial_mortgages: Dictionary[int, bool] = {}
@export var deterministic_dice_queue: Array[Vector2i] = []
@export var target_objectives: Array[Dictionary] = []
@export var initial_positions: Dictionary[int, int] = {}
@export var player_configs: Array[Dictionary] = []


static func load_progress(path: String = PUZZLE_PROGRESS_PATH) -> Dictionary:
	var out: Dictionary = {}
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(path) != OK:
		return out
	for section: String in cfg.get_sections():
		var completed: bool = bool(cfg.get_value(section, "completed", false))
		var stars: int = clampi(int(cfg.get_value(section, "stars", 0)), 0, 3)
		out[section] = {
			"completed": completed,
			"stars": stars
		}
	return out


static func save_scenario_progress(scenario_id: String, stars: int, path: String = PUZZLE_PROGRESS_PATH) -> void:
	var clean_id: String = scenario_id.strip_edges()
	if clean_id == "":
		return
	var abs_dir: String = ProjectSettings.globalize_path(path).get_base_dir()
	if abs_dir != "" and not DirAccess.dir_exists_absolute(abs_dir):
		var _mk_err: int = DirAccess.make_dir_recursive_absolute(abs_dir)
	var cfg: ConfigFile = ConfigFile.new()
	var _load_err: int = cfg.load(path)
	var prev_stars: int = clampi(int(cfg.get_value(clean_id, "stars", 0)), 0, 3)
	var clean_stars: int = clampi(stars, 1, 3)
	var best_stars: int = maxi(prev_stars, clean_stars)
	cfg.set_value(clean_id, "completed", true)
	cfg.set_value(clean_id, "stars", best_stars)
	var _save_err: int = cfg.save(path)


static func _make_default_player_configs() -> Array[Dictionary]:
	return [
		{
			"name": "Estanceiro",
			"is_bot": false,
			"peer_id": 1,
			"pawn_id": "cuia",
			"pawn_name": "Cuia de Chimarrão",
			"pawn_code": "CU",
			"color_hex": "#E11D48",
			"team_id": -1,
			"team_name": "",
			"team_color_hex": ""
		},
		{
			"name": "Capataz",
			"is_bot": true,
			"peer_id": 0,
			"pawn_id": "chapeu",
			"pawn_name": "Chapéu Gaúcho",
			"pawn_code": "CH",
			"color_hex": "#10B981",
			"team_id": -1,
			"team_name": "",
			"team_color_hex": ""
		}
	]


static func build_builtin_scenarios() -> Array[PuzzleScenarioResource]:
	var scenarios: Array[PuzzleScenarioResource] = []

	# 1. Desafio #01: Primeiro Monopólio (Grupo MARROM: 1 Beco do Chimarrão, 3 Vila da Bombacha)
	var p1: PuzzleScenarioResource = PuzzleScenarioResource.new()
	p1.scenario_id = "puz_01_primeiro_monopolio"
	p1.title = "Desafio #01: Primeiro Monopólio"
	p1.description = "Você já possui o Beco do Chimarrão (casa 1) e P$ 500. Role os dados (1+2), avance até a Vila da Bombacha (casa 3) e compre-a para fechar o monopólio MARROM."
	p1.max_turns = 2
	p1.initial_cash = {0: 500, 1: 1200}
	p1.initial_ownership = {1: 0}
	p1.initial_buildings = {}
	p1.initial_mortgages = {}
	p1.initial_positions = {0: 0, 1: 10}
	p1.deterministic_dice_queue = [Vector2i(1, 2), Vector2i(2, 3)]
	p1.target_objectives = [
		{"type": "own_color_group", "group": "MARROM", "label": "Dominar o monopólio MARROM"},
		{"type": "survive_without_bankruptcy", "label": "Manter-se solvente sem falir"}
	]
	p1.player_configs = _make_default_player_configs()
	scenarios.append(p1)

	# 2. Desafio #02: Obra no Galpão (Grupo AZUL_CLARO: 6, 8, 9; pos 36 + (1+3) -> 0 Galpão Central +P$ 200)
	var p2: PuzzleScenarioResource = PuzzleScenarioResource.new()
	p2.scenario_id = "puz_02_obra_equilibrada"
	p2.title = "Desafio #02: Obra no Galpão"
	p2.description = "Você controla todo o grupo AZUL CLARO (6, 8 e 9) com P$ 350. Passe pelo Galpão Central para reforçar o caixa e erga 3 casas equilibradas mantendo patrimônio acima de P$ 600."
	p2.max_turns = 2
	p2.initial_cash = {0: 350, 1: 1000}
	p2.initial_ownership = {6: 0, 8: 0, 9: 0}
	p2.initial_buildings = {}
	p2.initial_mortgages = {}
	p2.initial_positions = {0: 36, 1: 10}
	p2.deterministic_dice_queue = [Vector2i(1, 3), Vector2i(2, 2)]
	p2.target_objectives = [
		{"type": "min_buildings", "count": 3, "label": "Construir ao menos 3 casas no grupo"},
		{"type": "net_worth_above", "amount": 600, "label": "Alcançar patrimônio de P$ 600 ou mais"}
	]
	p2.player_configs = _make_default_player_configs()
	scenarios.append(p2)

	# 3. Desafio #03: O Cerco de Bagé (Grupo AMARELO: 26, 27; rival 1 dono de 24; pos 19 + (3+4) -> 26)
	var p3: PuzzleScenarioResource = PuzzleScenarioResource.new()
	p3.scenario_id = "puz_03_cerco_de_bage"
	p3.title = "Desafio #03: O Cerco de Bagé"
	p3.description = "Com P$ 420 e dois lotes do grupo AMARELO (26 e 27), evite a cobrança rival em 24 e use a gestão de hipoteca para encerrar com pelo menos P$ 500 em caixa."
	p3.max_turns = 2
	p3.initial_cash = {0: 420, 1: 1000}
	p3.initial_ownership = {26: 0, 27: 0, 24: 1}
	p3.initial_buildings = {}
	p3.initial_mortgages = {}
	p3.initial_positions = {0: 19, 1: 10}
	p3.deterministic_dice_queue = [Vector2i(3, 4), Vector2i(5, 5)]
	p3.target_objectives = [
		{"type": "cash_above", "amount": 500, "label": "Atingir P$ 500 ou mais em caixa"},
		{"type": "own_any_in_group", "group": "AMARELO", "label": "Manter escritura no grupo AMARELO"},
		{"type": "survive_without_bankruptcy", "label": "Sobreviver sem decretar falência"}
	]
	p3.player_configs = _make_default_player_configs()
	scenarios.append(p3)

	# 4. Desafio #04: A Estância Real (Grupo AZUL_ESCURO: 37 e 39 com 3 casas cada)
	var p4: PuzzleScenarioResource = PuzzleScenarioResource.new()
	p4.scenario_id = "puz_04_estancia_real"
	p4.title = "Desafio #04: A Estância Real"
	p4.description = "Você domina o grupo AZUL ESCURO (37 e 39) já com 3 casas em cada terreno e P$ 600. Expanda para 8 níveis de construção mantendo patrimônio mínimo de P$ 1.500."
	p4.max_turns = 3
	p4.initial_cash = {0: 600, 1: 1200}
	p4.initial_ownership = {37: 0, 39: 0}
	p4.initial_buildings = {37: 3, 39: 3}
	p4.initial_mortgages = {}
	p4.initial_positions = {0: 37, 1: 10}
	p4.deterministic_dice_queue = [Vector2i(1, 2), Vector2i(2, 3), Vector2i(1, 1)]
	p4.target_objectives = [
		{"type": "min_buildings", "count": 8, "label": "Alcançar 8 ou mais níveis de construção"},
		{"type": "net_worth_above", "amount": 1500, "label": "Manter patrimônio de P$ 1.500 ou mais"}
	]
	p4.player_configs = _make_default_player_configs()
	scenarios.append(p4)

	return scenarios
