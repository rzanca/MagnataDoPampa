extends SceneTree

const Board3DScript = preload("res://entities/Board3D.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	_test_dado_glb_asset()
	await _test_100_simulated_dice_rolls()

	if _failures.is_empty():
		print("DICE FACES TESTS PASSED")
		quit(0)
	else:
		for f: String in _failures:
			print("DICE FACES FAIL: " + f)
		quit(1)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)


func _test_dado_glb_asset() -> void:
	var packed: PackedScene = (
		ResourceLoader.load("res://assets/models/dado_pampa.glb") as PackedScene
	)
	_check(packed != null, "(glb) dado_pampa.glb carregou com sucesso")
	if packed == null:
		return
	var inst: Node3D = packed.instantiate() as Node3D
	_check(inst != null, "(glb) dado_pampa instanciado como Node3D")
	if inst == null:
		return
	_check(inst.scale.is_equal_approx(Vector3.ONE), "(glb) escala raiz == Vector3.ONE")
	_check(inst.get_child_count() == 1, "(glb) exatamente 1 MeshInstance3D filho")
	if inst.get_child_count() >= 1 and inst.get_child(0) is MeshInstance3D:
		var mi: MeshInstance3D = inst.get_child(0) as MeshInstance3D
		var aabb: AABB = mi.get_aabb()
		var center: Vector3 = aabb.get_center()
		_check(
			center.length() < 0.02, "(glb) pivô centralizado na origem (centro=%s)" % str(center)
		)
		_check(
			absf(aabb.size.x - 0.66) < 0.03 and absf(aabb.size.z - 0.66) < 0.03,
			"(glb) aresta ~0.66 (size=%s)" % str(aabb.size)
		)
		_check(
			mi.mesh != null and mi.mesh.get_surface_count() == 4,
			"(glb) 4 superfícies de material presentes"
		)
	inst.free()


func _test_100_simulated_dice_rolls() -> void:
	var board: Board3DScript = Board3DScript.new()
	root.add_child(board)
	await process_frame

	seed(20260920)
	var min_sep_seen: float = 999.0
	var min_deck_dist_seen: float = 999.0

	for r: int in range(100):
		var d1: int = (r % 6) + 1
		var d2: int = ((r * 5 + 3) % 6) + 1
		var yaw1: float = float(r) * 0.37 - 1.5
		var yaw2: float = float(r) * -0.43 + 0.8

		var q1: Quaternion = board._get_die_face_quaternion(d1, yaw1)
		var q2: Quaternion = board._get_die_face_quaternion(d2, yaw2)
		var n1_world: Vector3 = (q1 * board.get_die_local_face_normal(d1)).normalized()
		var n2_world: Vector3 = (q2 * board.get_die_local_face_normal(d2)).normalized()

		_check(
			n1_world.dot(Vector3.UP) > 0.999,
			"(roll %d) dado 1 face=%d aponta para +Y (dot=%.5f)" % [r, d1, n1_world.dot(Vector3.UP)]
		)
		_check(
			n2_world.dot(Vector3.UP) > 0.999,
			"(roll %d) dado 2 face=%d aponta para +Y (dot=%.5f)" % [r, d2, n2_world.dot(Vector3.UP)]
		)

		var rest: Array[Vector3] = board.pick_dice_rest_positions()
		_check(rest.size() == 2, "(roll %d) retorna exatamente 2 posições de repouso" % r)
		if rest.size() == 2:
			var p1_xz: Vector2 = Vector2(rest[0].x, rest[0].z)
			var p2_xz: Vector2 = Vector2(rest[1].x, rest[1].z)
			var sep: float = p1_xz.distance_to(p2_xz)
			min_sep_seen = minf(min_sep_seen, sep)
			_check(sep >= 0.85, "(roll %d) separação entre dados >= 0.85 (sep=%.3f)" % [r, sep])
			_check(
				absf(rest[0].y - 0.41) < 0.01 and absf(rest[1].y - 0.41) < 0.01,
				"(roll %d) repouso nivelado no tablado y=0.41" % r
			)
			var deck_dist: float = minf(
				p1_xz.distance_to(Vector2(1.52, 0.90)), p2_xz.distance_to(Vector2(1.52, 0.90))
			)
			min_deck_dist_seen = minf(min_deck_dist_seen, deck_dist)
			_check(
				deck_dist >= 1.40,
				"(roll %d) dados distantes do baralho central (dist=%.3f)" % [r, deck_dist]
			)

	print(
		(
			"DICE QA STATS: 100 rolls checked | min_sep=%.3f | min_deck_dist=%.3f"
			% [min_sep_seen, min_deck_dist_seen]
		)
	)
	board.queue_free()
