class_name PuzzleScenarioResource
extends Resource

const PUZZLE_PROGRESS_PATH: String = "user://puzzle_progress.cfg"
const BUILTIN_SCENARIO_PATHS: Array[String] = [
	"res://data/puzzles/puz_01_primeiro_monopolio.tres",
	"res://data/puzzles/puz_02_obra_equilibrada.tres",
	"res://data/puzzles/puz_03_cerco_de_bage.tres",
	"res://data/puzzles/puz_04_estancia_real.tres",
]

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
@export var rules_mode: String = "classic"
@export var seasons_enabled: bool = false
@export var starting_round: int = 1
@export var fim_de_safra_enabled: bool = false
@export var auction_on_decline: bool = false
@export var initial_passes: Dictionary[int, int] = {}
@export var initial_mortgage_rounds: Dictionary[int, int] = {}


static func load_progress(path: String = PUZZLE_PROGRESS_PATH) -> Dictionary:
	var out: Dictionary = {}
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(path) != OK:
		return out
	for section: String in cfg.get_sections():
		var completed: bool = bool(cfg.get_value(section, "completed", false))
		var stars: int = clampi(int(cfg.get_value(section, "stars", 0)), 0, 3)
		out[section] = {"completed": completed, "stars": stars}
	return out


static func save_scenario_progress(
	scenario_id: String, stars: int, path: String = PUZZLE_PROGRESS_PATH
) -> void:
	var clean_id: String = scenario_id.strip_edges()
	if clean_id == "":
		return
	var abs_dir: String = ProjectSettings.globalize_path(path).get_base_dir()
	if abs_dir != "" and not DirAccess.dir_exists_absolute(abs_dir):
		var mk_err: int = DirAccess.make_dir_recursive_absolute(abs_dir)
		if mk_err != OK:
			push_warning("PuzzleScenarioResource: falha ao criar diretorio: %s" % str(mk_err))
	var cfg: ConfigFile = ConfigFile.new()
	var load_err: int = cfg.load(path)
	if load_err != OK and load_err != ERR_FILE_NOT_FOUND:
		push_warning("PuzzleScenarioResource: falha ao ler progresso: %s" % str(load_err))
	var prev_stars: int = clampi(int(cfg.get_value(clean_id, "stars", 0)), 0, 3)
	var clean_stars: int = clampi(stars, 1, 3)
	var best_stars: int = maxi(prev_stars, clean_stars)
	cfg.set_value(clean_id, "completed", true)
	cfg.set_value(clean_id, "stars", best_stars)
	var save_err: int = cfg.save(path)
	if save_err != OK:
		push_warning("PuzzleScenarioResource: falha ao salvar progresso: %s" % str(save_err))


static func load_scenario_from_path(path: String) -> PuzzleScenarioResource:
	var loaded: Resource = ResourceLoader.load(path)
	if loaded == null or not (loaded is PuzzleScenarioResource):
		return null
	return loaded.duplicate(true) as PuzzleScenarioResource


static func build_builtin_scenarios() -> Array[PuzzleScenarioResource]:
	var scenarios: Array[PuzzleScenarioResource] = []
	for path: String in BUILTIN_SCENARIO_PATHS:
		var scenario: PuzzleScenarioResource = load_scenario_from_path(path)
		if scenario != null:
			scenarios.append(scenario)
	return scenarios
