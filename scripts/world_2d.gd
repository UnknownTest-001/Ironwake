extends Node2D

const ATLAS_PATH := "res://assets/2d/sprites/coastal_atlas.png"
const BENCH_POS := Vector2(760, 520)
const CRATE_POS := Vector2(650, 575)

var player_position := Vector2(500, 520)
var enemy_position := Vector2(900, 500)
var ship_position := Vector2(1240, 615)
var aboard_ship := false
var enemy_health := 100
var enemy_alive := true
var crate_available := true
var machine_built := false
var attack_timer := 0.0
var enemy_attack_timer := 0.0
var interact_timer := 0.0
var player_sprite: Sprite2D

func _ready() -> void:
	var spawn: Dictionary = GameState.active_character.get("spawn", {})
	var index := int(spawn.get("site_index", 0))
	player_position = Vector2(470 + (index % 3) * 28, 500 + int(index / 3) * 26)
	enemy_position = Vector2(900 - (index % 2) * 35, 475)
	ship_position = Vector2(1120, 610)
	player_sprite = Sprite2D.new()
	player_sprite.texture = load(ATLAS_PATH)
	player_sprite.region_enabled = true
	player_sprite.region_rect = Rect2(0, 0, 24, 24)
	player_sprite.scale = Vector2(2.0, 2.0)
	player_sprite.position = player_position
	player_sprite.z_index = 20
	add_child(player_sprite)
	queue_redraw()

func _process(delta: float) -> void:
	if not GameState.has_live_character():
		return
	attack_timer = maxf(0.0, attack_timer - delta)
	enemy_attack_timer = maxf(0.0, enemy_attack_timer - delta)
	interact_timer = maxf(0.0, interact_timer - delta)

	var direction := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): direction.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): direction.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): direction.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): direction.x += 1.0
	if direction.length() > 1.0:
		direction = direction.normalized()

	var speed := 220.0 if aboard_ship else 155.0
	if aboard_ship:
		ship_position += direction * speed * delta
		ship_position.x = clampf(ship_position.x, 930.0, 1510.0)
		ship_position.y = clampf(ship_position.y, 300.0, 820.0)
		player_position = ship_position
	else:
		player_position += direction * speed * delta
		player_position.x = clampf(player_position.x, 34.0, 960.0)
		player_position.y = clampf(player_position.y, 115.0, 860.0)
	player_sprite.position = player_position

	if enemy_alive:
		var to_player := player_position - enemy_position
		if to_player.length() < 430.0 and to_player.length() > 48.0:
			enemy_position += to_player.normalized() * 48.0 * delta
		if to_player.length() < 48.0 and enemy_attack_timer <= 0.0:
			enemy_attack_timer = 1.4
			GameState.apply_damage(7, "a dockside scavenger")

	if Input.is_key_pressed(KEY_SPACE) and attack_timer <= 0.0:
		attack_timer = 0.42
		if enemy_alive and player_position.distance_to(enemy_position) < 100.0:
			enemy_health -= 34
			if enemy_health <= 0:
				enemy_alive = false
				GameState.record_kill()
				GameState.collect_item("scrap", 1)

	if Input.is_key_pressed(KEY_E) and interact_timer <= 0.0:
		interact_timer = 0.45
		_interact()

	if Input.is_key_pressed(KEY_ESCAPE):
		get_tree().paused = false
		get_parent().call_deferred("_show_menu")

	queue_redraw()

func _interact() -> void:
	if not GameState.has_live_character():
		return
	if aboard_ship:
		if ship_position.distance_to(Vector2(1100, 580)) < 160.0:
			aboard_ship = false
			player_position = Vector2(950, 580)
		return
	if player_position.distance_to(ship_position) < 190.0:
		aboard_ship = true
		return
	if crate_available and player_position.distance_to(CRATE_POS) < 92.0:
		crate_available = false
		GameState.collect_item("timber", 2)
		GameState.collect_item("scrap", 1)
		return
	if player_position.distance_to(BENCH_POS) < 105.0:
		machine_built = GameState.craft_hand_winch() or machine_built

func _draw() -> void:
	var view := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, view), Color("#284b55"))
	for i in range(22):
		var y := 135.0 + float(i) * 34.0
		draw_line(Vector2(0, y), Vector2(view.x, y + sin(float(i)) * 9.0), Color(0.48, 0.66, 0.67, 0.15), 2.0)
	var land := PackedVector2Array([
		Vector2(0, 0), Vector2(1040, 0), Vector2(1010, 225), Vector2(920, 290),
		Vector2(1000, 380), Vector2(915, 470), Vector2(950, 590), Vector2(835, 700),
		Vector2(860, 900), Vector2(0, 900)
	])
	draw_colored_polygon(land, Color("#73765c"))
	draw_polyline(PackedVector2Array([Vector2(0, 0), Vector2(1040, 0), Vector2(1010, 225), Vector2(920, 290), Vector2(1000, 380), Vector2(915, 470), Vector2(950, 590), Vector2(835, 700), Vector2(860, 900)]), Color("#c7b58b"), 12.0, true)

	# Shore buildings, yard clutter and a small mechanical work area.
	draw_rect(Rect2(160, 245, 170, 116), Color("#514c41"))
	draw_rect(Rect2(174, 261, 142, 100), Color("#887b62"))
	draw_rect(Rect2(196, 295, 28, 42), Color("#282c2b"))
	draw_rect(Rect2(245, 295, 28, 42), Color("#282c2b"))
	draw_rect(Rect2(430, 300, 155, 105), Color("#5a4e3d"))
	draw_rect(Rect2(444, 312, 128, 93), Color("#a18d69"))
	draw_rect(Rect2(490, 348, 34, 57), Color("#303633"))
	for tree_pos in [Vector2(90, 460), Vector2(300, 620), Vector2(490, 690), Vector2(820, 250), Vector2(860, 760)]:
		draw_colored_polygon(PackedVector2Array([tree_pos + Vector2(0, -34), tree_pos + Vector2(-22, 17), tree_pos + Vector2(23, 17)]), Color("#3c5142"))
		draw_rect(Rect2(tree_pos.x - 4, tree_pos.y + 9, 8, 18), Color("#594937"))

	# Pier and skiff.
	draw_rect(Rect2(965, 560, 215, 34), Color("#554b3e"))
	for i in range(10):
		draw_line(Vector2(974 + i * 21, 561), Vector2(974 + i * 21, 593), Color("#9a805d"), 2.0)
	draw_line(Vector2(970, 552), Vector2(1178, 552), Color("#b59a70"), 6.0)
	_draw_ship()
	_draw_workbench()
	_draw_crate()
	if enemy_alive:
		draw_circle(enemy_position + Vector2(0, 8), 19, Color(0.10, 0.13, 0.14, 0.35))
		draw_rect(Rect2(enemy_position + Vector2(-10, -21), Vector2(20, 29)), Color("#7b5146"))
		draw_circle(enemy_position + Vector2(0, -29), 10, Color("#b58e73"))
		draw_line(enemy_position + Vector2(-10, -6), enemy_position + Vector2(12, -4), Color("#d2c5ad"), 3.0)
		draw_string(ThemeDB.fallback_font, enemy_position + Vector2(-42, -48), "SCAVENGER", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#d8c7b3"))
	else:
		draw_string(ThemeDB.fallback_font, Vector2(800, 470), "CLEARED", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#b7c2ae"))

	draw_string(ThemeDB.fallback_font, Vector2(710, 495), "WORKBENCH", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#eee0c6"))
	draw_string(ThemeDB.fallback_font, Vector2(600, 620), "SUPPLY CRATE", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#eee0c6"))
	draw_string(ThemeDB.fallback_font, Vector2(1080, 630), "DOCKED SKIFF", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#eee0c6"))
	draw_string(ThemeDB.fallback_font, Vector2(46, 858), "COASTAL OUTPOST  /  WIND FROM THE WEST", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#e8ddc8"))

func _draw_ship() -> void:
	var hull := PackedVector2Array([
		ship_position + Vector2(-58, -6), ship_position + Vector2(48, -6),
		ship_position + Vector2(34, 24), ship_position + Vector2(-38, 24)
	])
	draw_colored_polygon(hull, Color("#493c32"))
	draw_line(ship_position + Vector2(-38, 23), ship_position + Vector2(34, 23), Color("#b38e65"), 3.0)
	draw_line(ship_position + Vector2(0, -8), ship_position + Vector2(0, -92), Color("#473b31"), 5.0)
	draw_colored_polygon(PackedVector2Array([
		ship_position + Vector2(4, -82), ship_position + Vector2(56, -16), ship_position + Vector2(4, -16)
	]), Color("#d4c8ad"))
	draw_line(ship_position + Vector2(-8, -14), ship_position + Vector2(-8, 18), Color("#8b7255"), 4.0)

func _draw_workbench() -> void:
	draw_rect(Rect2(BENCH_POS + Vector2(-36, -7), Vector2(72, 22)), Color("#584638"))
	draw_rect(Rect2(BENCH_POS + Vector2(-31, -17), Vector2(62, 12)), Color("#b08b61"))
	for x in [-25, 25]:
		draw_rect(Rect2(BENCH_POS + Vector2(x - 4, 10), Vector2(8, 26)), Color("#514337"))
	draw_circle(BENCH_POS + Vector2(0, -25), 12, Color("#69716d"))
	if machine_built:
		draw_circle(BENCH_POS + Vector2(0, -25), 18, Color("#a87d4e"), false, 4.0)
		draw_line(BENCH_POS + Vector2(0, -25), BENCH_POS + Vector2(19, -42), Color("#c7b28e"), 4.0)

func _draw_crate() -> void:
	if not crate_available:
		return
	draw_rect(Rect2(CRATE_POS + Vector2(-22, -20), Vector2(44, 40)), Color("#856744"))
	draw_line(CRATE_POS + Vector2(-18, -14), CRATE_POS + Vector2(18, 14), Color("#c29d6a"), 3.0)
	draw_line(CRATE_POS + Vector2(18, -14), CRATE_POS + Vector2(-18, 14), Color("#c29d6a"), 3.0)
