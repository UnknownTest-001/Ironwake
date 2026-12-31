extends Node3D

var player: CharacterBody3D
var camera: Camera3D
var ship: Node3D
var raider: Node3D
var bench_position := Vector3(2.5, 0.0, -3.0)
var crate_position := Vector3(-1.5, 0.0, 3.0)
var aboard_ship := false
var crate_available := true
var enemy_health := 100
var enemy_alive := true
var machine_built := false
var attack_timer := 0.0
var enemy_attack_timer := 0.0
var interact_timer := 0.0

func _ready() -> void:
	_build_environment()
	_build_island()
	_build_structures()
	_build_ship()
	_build_player()
	_build_raider()

func _physics_process(delta: float) -> void:
	if not GameState.has_live_character():
		return
	attack_timer = maxf(0.0, attack_timer - delta)
	enemy_attack_timer = maxf(0.0, enemy_attack_timer - delta)
	interact_timer = maxf(0.0, interact_timer - delta)
	var direction := Vector3.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): direction.z -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): direction.z += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): direction.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): direction.x += 1.0
	if direction.length() > 1.0:
		direction = direction.normalized()

	var speed := 8.0 if aboard_ship else 5.4
	if aboard_ship:
		player.velocity = direction * speed
		player.velocity.y = 0.0
	else:
		player.velocity.x = direction.x * speed
		player.velocity.z = direction.z * speed
		if player.is_on_floor():
			player.velocity.y = 0.0
		else:
			player.velocity.y -= 18.0 * delta
	player.move_and_slide()
	var movement_limit := 100.0 if aboard_ship else 17.0
	player.position.x = clampf(player.position.x, -movement_limit, movement_limit)
	player.position.z = clampf(player.position.z, -movement_limit, movement_limit)
	if aboard_ship:
		player.position.y = -0.05
		ship.position.x = player.position.x + 1.4
		ship.position.z = player.position.z + 1.0
	camera.position = player.position + Vector3(0.0, 7.5, 11.0)
	camera.look_at(player.position + Vector3(0.0, 1.0, 0.0), Vector3.UP)

	if enemy_alive and not aboard_ship:
		var delta_to_player := player.position - raider.position
		if delta_to_player.length() < 15.0 and delta_to_player.length() > 1.4:
			raider.position += delta_to_player.normalized() * 2.1 * delta
		if delta_to_player.length() < 1.6 and enemy_attack_timer <= 0.0:
			enemy_attack_timer = 1.5
			GameState.apply_damage(7, "a dockside scavenger")

	if Input.is_key_pressed(KEY_SPACE) and attack_timer <= 0.0:
		attack_timer = 0.45
		if enemy_alive and player.position.distance_to(raider.position) < 2.6:
			enemy_health -= 34
			if enemy_health <= 0:
				enemy_alive = false
				raider.visible = false
				GameState.record_kill()
				GameState.collect_item("scrap", 1)

	if Input.is_key_pressed(KEY_E) and interact_timer <= 0.0:
		interact_timer = 0.45
		_interact()

	if Input.is_key_pressed(KEY_ESCAPE):
		get_parent().call_deferred("_show_menu")

func _interact() -> void:
	if aboard_ship:
		if ship.position.distance_to(Vector3(14.0, -0.95, 7.0)) < 8.0:
			aboard_ship = false
			player.collision_layer = 1
			player.collision_mask = 1
			player.velocity = Vector3.ZERO
			player.position = Vector3(16.0, 0.95, 7.0)
		return
	if player.position.distance_to(ship.position) < 4.0:
		aboard_ship = true
		player.collision_layer = 0
		player.collision_mask = 0
		player.velocity = Vector3.ZERO
		player.position.y = -0.05
		return
	if crate_available and player.position.distance_to(crate_position) < 2.5:
		crate_available = false
		GameState.collect_item("timber", 2)
		GameState.collect_item("scrap", 1)
		return
	if player.position.distance_to(bench_position) < 2.8:
		if GameState.craft_hand_winch():
			machine_built = true
			_add_machine()

func _build_environment() -> void:
	var world_env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#526d79")
	sky_material.sky_horizon_color = Color("#b7b3a2")
	sky_material.ground_bottom_color = Color("#4b504b")
	sky_material.ground_horizon_color = Color("#8c8b7d")
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#b3b4a8")
	environment.ambient_light_energy = 0.7
	world_env.environment = environment
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)

	var ocean := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(300.0, 300.0)
	ocean.mesh = plane
	ocean.position.y = -1.15
	ocean.material_override = _material(Color("#31535d"), 0.28)
	add_child(ocean)

func _build_island() -> void:
	var island := MeshInstance3D.new()
	var island_mesh := CylinderMesh.new()
	island_mesh.top_radius = 20.0
	island_mesh.bottom_radius = 23.0
	island_mesh.height = 1.7
	island.mesh = island_mesh
	island.position.y = -0.85
	island.material_override = _material(Color("#77765f"), 0.94)
	add_child(island)

	var ground_body := StaticBody3D.new()
	ground_body.position.y = -0.55
	var ground_shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(34.0, 1.1, 34.0)
	ground_shape.shape = box_shape
	ground_body.add_child(ground_shape)
	add_child(ground_body)

	_add_box(self, Vector3(-10.0, 0.2, -8.0), Vector3(8.0, 0.4, 7.0), Color("#887c61"))
	_add_box(self, Vector3(10.0, 0.25, 9.0), Vector3(7.0, 0.5, 5.0), Color("#887c61"))
	for i in range(9):
		var x := -18.0 + float((i * 7) % 35)
		var z := -17.0 + float((i * 11) % 34)
		_add_tree(Vector3(x, 0.0, z))

func _build_structures() -> void:
	_add_box(self, Vector3(-8.0, 1.5, -8.0), Vector3(6.0, 3.0, 4.5), Color("#71634f"))
	_add_box(self, Vector3(-8.0, 3.4, -8.0), Vector3(6.6, 0.8, 5.1), Color("#4b4840"))
	_add_box(self, Vector3(-8.0, 1.0, -5.7), Vector3(1.2, 2.0, 0.15), Color("#3c3d39"))
	# Pier.
	for i in range(9):
		_add_box(self, Vector3(5.0 + i * 1.05, 0.12, 5.8), Vector3(1.0, 0.22, 3.2), Color("#80664b"))
	for x in [5.0, 8.0, 11.0, 14.0]:
		_add_box(self, Vector3(x, -0.2, 4.5), Vector3(0.35, 1.0, 0.35), Color("#4f4437"))
	# Workbench and salvage crate.
	_add_box(self, bench_position + Vector3(0.0, 0.8, 0.0), Vector3(2.2, 0.18, 1.0), Color("#9a805d"))
	for x in [-0.85, 0.85]:
		_add_box(self, bench_position + Vector3(x, 0.35, 0.0), Vector3(0.16, 0.8, 0.85), Color("#584737"))
	_add_box(self, crate_position + Vector3(0.0, 0.55, 0.0), Vector3(1.1, 1.1, 1.1), Color("#8a6b45"))
	_add_box(self, Vector3(-13.0, 1.0, 3.5), Vector3(2.2, 2.0, 2.2), Color("#725b43"))
	_add_box(self, Vector3(-13.0, 2.1, 3.5), Vector3(2.6, 0.35, 2.6), Color("#4e4941"))

func _build_ship() -> void:
	ship = Node3D.new()
	ship.position = Vector3(19.0, -0.95, 8.0)
	add_child(ship)
	_add_box(ship, Vector3(0.0, 0.15, 0.0), Vector3(4.5, 0.7, 1.7), Color("#554437"))
	_add_box(ship, Vector3(0.0, 0.75, 0.0), Vector3(2.6, 0.16, 1.2), Color("#927a59"))
	var mast := MeshInstance3D.new()
	var mast_mesh := CylinderMesh.new()
	mast_mesh.top_radius = 0.08
	mast_mesh.bottom_radius = 0.12
	mast_mesh.height = 5.5
	mast.mesh = mast_mesh
	mast.position = Vector3(0.0, 3.4, 0.0)
	mast.material_override = _material(Color("#5f4d39"))
	ship.add_child(mast)
	_add_box(ship, Vector3(0.9, 3.1, 0.0), Vector3(1.7, 2.8, 0.12), Color("#d5cbb4"))

func _build_player() -> void:
	player = CharacterBody3D.new()
	var site_index := int(GameState.active_character.get("spawn", {}).get("site_index", 0))
	player.position = Vector3(-5.0 + float(site_index % 3) * 3.0, 0.95, -4.0 + float(site_index / 3) * 5.0)
	var body_collision := CollisionShape3D.new()
	var capsule_collision := CapsuleShape3D.new()
	capsule_collision.radius = 0.42
	capsule_collision.height = 1.8
	body_collision.shape = capsule_collision
	player.add_child(body_collision)
	add_child(player)

	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.42
	capsule.height = 1.8
	body.mesh = capsule
	body.material_override = _material(Color("#6a5144"))
	player.add_child(body)

	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.25
	head.mesh = sphere
	head.position = Vector3(0.0, 1.05, 0.0)
	head.material_override = _material(Color("#b68e70"))
	player.add_child(head)

	camera = Camera3D.new()
	camera.current = true
	add_child(camera)
	camera.position = player.position + Vector3(0.0, 7.5, 11.0)
	camera.look_at(player.position + Vector3(0.0, 1.0, 0.0), Vector3.UP)

func _build_raider() -> void:
	raider = Node3D.new()
	raider.position = Vector3(4.0, 0.2, 3.0)
	add_child(raider)
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.43
	capsule.height = 1.8
	body.mesh = capsule
	body.position.y = 0.9
	body.material_override = _material(Color("#80544a"))
	raider.add_child(body)
	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.25
	head.mesh = sphere
	head.position.y = 1.95
	head.material_override = _material(Color("#b28b71"))
	raider.add_child(head)

func _add_machine() -> void:
	var wheel := MeshInstance3D.new()
	var wheel_mesh := TorusMesh.new()
	wheel_mesh.inner_radius = 0.5
	wheel_mesh.outer_radius = 0.68
	wheel.mesh = wheel_mesh
	wheel.position = bench_position + Vector3(0.0, 1.55, 0.0)
	wheel.rotation.x = PI / 2.0
	wheel.material_override = _material(Color("#8b8b83"), 0.6)
	add_child(wheel)
	_add_box(self, bench_position + Vector3(0.0, 1.05, 0.0), Vector3(0.18, 0.7, 0.18), Color("#605344"))

func _add_tree(position_value: Vector3) -> void:
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.16
	trunk_mesh.bottom_radius = 0.24
	trunk_mesh.height = 2.2
	trunk.mesh = trunk_mesh
	trunk.position = position_value + Vector3(0.0, 1.1, 0.0)
	trunk.material_override = _material(Color("#5f4d3d"))
	add_child(trunk)
	var crown := MeshInstance3D.new()
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 1.15
	crown.mesh = crown_mesh
	crown.position = position_value + Vector3(0.0, 2.5, 0.0)
	crown.material_override = _material(Color("#435b49"))
	add_child(crown)

func _add_box(parent: Node3D, position_value: Vector3, size_value: Vector3, color_value: Color) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size_value
	mesh_instance.mesh = box
	mesh_instance.position = position_value
	mesh_instance.material_override = _material(color_value)
	parent.add_child(mesh_instance)
	return mesh_instance

func _material(color_value: Color, roughness_value: float = 0.88) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color_value
	material.roughness = roughness_value
	return material
