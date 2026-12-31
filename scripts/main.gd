extends Node

const World2DScript = preload("res://scripts/world_2d.gd")
const World3DScript = preload("res://scripts/world_3d.gd")

var world: Node
var ui_layer: CanvasLayer
var status_label: Label
var mode_label: Label

func _ready() -> void:
	GameState.character_died.connect(_on_character_died)
	_show_menu()

func _process(_delta: float) -> void:
	if is_instance_valid(status_label) and GameState.has_live_character():
		_update_hud()

func _show_menu(death_note: String = "") -> void:
	if is_instance_valid(world):
		world.queue_free()
		world = null
	if is_instance_valid(ui_layer):
		ui_layer.queue_free()
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)

	var background := ColorRect.new()
	background.color = Color("#111b20")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_layer.add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(640, 580)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#1b292e")
	panel_style.border_color = Color("#66716c")
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(8)
	panel_style.content_margin_left = 34
	panel_style.content_margin_right = 34
	panel_style.content_margin_top = 30
	panel_style.content_margin_bottom = 30
	card.add_theme_stylebox_override("panel", panel_style)
	center.add_child(card)

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 14)
	card.add_child(stack)

	var title := Label.new()
	title.text = "IRONWAKE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 54)
	title.add_theme_color_override("font_color", Color("#e8e1d2"))
	stack.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "COASTAL SURVIVAL  /  SAILING  /  MECHANICAL EXPLORATION"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", Color("#a8b3ad"))
	stack.add_child(subtitle)

	var rule := HSeparator.new()
	stack.add_child(rule)

	var pitch := Label.new()
	pitch.text = "A working coast at the edge of a changing industrial age.\nThe weather is real. Supplies are finite. Every life is a single attempt."
	pitch.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pitch.add_theme_font_size_override("font_size", 17)
	pitch.add_theme_color_override("font_color", Color("#d5d5c9"))
	pitch.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(pitch)

	if not death_note.is_empty():
		var note := Label.new()
		note.text = death_note
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.add_theme_color_override("font_color", Color("#d58b77"))
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stack.add_child(note)
	elif not GameState.last_death.is_empty():
		var archive_note := Label.new()
		archive_note.text = "LAST LIFE ARCHIVED  ·  %s  ·  %s" % [
			str(GameState.last_death.get("spawn", {}).get("name", "Unknown coast")),
			str(GameState.last_death.get("cause_of_death", "Lost at sea"))
		]
		archive_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		archive_note.add_theme_color_override("font_color", Color("#c58d78"))
		archive_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stack.add_child(archive_note)

	if not GameState.death_archive.is_empty():
		var archive_title := Label.new()
		archive_title.text = "VOYAGE ARCHIVE  ·  %d ENDED LIVES" % GameState.death_archive.size()
		archive_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		archive_title.add_theme_font_size_override("font_size", 12)
		archive_title.add_theme_color_override("font_color", Color("#c5a18d"))
		stack.add_child(archive_title)
		var first_record := maxi(0, GameState.death_archive.size() - 3)
		for index in range(first_record, GameState.death_archive.size()):
			var record: Dictionary = GameState.death_archive[index]
			var origin: Dictionary = record.get("spawn", {})
			var archive_line := Label.new()
			archive_line.text = "%02d  %s  —  %s" % [index + 1, str(origin.get("name", "Unknown coast")), str(record.get("cause_of_death", "Lost"))]
			archive_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			archive_line.add_theme_font_size_override("font_size", 12)
			archive_line.add_theme_color_override("font_color", Color("#a9b4a9"))
			stack.add_child(archive_line)

	var permadeath := Label.new()
	permadeath.text = "PERMADEATH: when health reaches zero, that character is sealed in the voyage archive. No resurrection."
	permadeath.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	permadeath.add_theme_font_size_override("font_size", 12)
	permadeath.add_theme_color_override("font_color", Color("#d3a38f"))
	permadeath.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(permadeath)

	if GameState.has_live_character():
		_add_menu_button(stack, "CONTINUE VOYAGE  ·  2D", func(): _open_game("2D"))
		_add_menu_button(stack, "CONTINUE VOYAGE  ·  3D", func(): _open_game("3D"))
	else:
		_add_menu_button(stack, "BEGIN A NEW LIFE  ·  2D", func(): _open_game("2D"))
		_add_menu_button(stack, "BEGIN A NEW LIFE  ·  3D", func(): _open_game("3D"))

	var footer := Label.new()
	footer.text = "WASD / ARROWS move   ·   SPACE attack   ·   E interact   ·   ESC title"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 12)
	footer.add_theme_color_override("font_color", Color("#87958f"))
	stack.add_child(footer)

func _add_menu_button(parent: VBoxContainer, text_value: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(0, 52)
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", Color("#ece8db"))
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#34494b")
	style.border_color = Color("#809088")
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	button.add_theme_stylebox_override("normal", style)
	var hover := style.duplicate()
	hover.bg_color = Color("#47615e")
	button.add_theme_stylebox_override("hover", hover)
	button.pressed.connect(action)
	parent.add_child(button)

func _open_game(mode: String) -> void:
	if GameState.has_live_character():
		GameState.set_mode(mode)
	else:
		GameState.start_new_voyage(mode)
	if is_instance_valid(ui_layer):
		ui_layer.queue_free()
	world = World2DScript.new() if mode == "2D" else World3DScript.new()
	add_child(world)
	_build_hud(mode)

func _build_hud(mode: String) -> void:
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)
	var top := PanelContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 78
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.10, 0.12, 0.94)
	style.border_color = Color("#71817b")
	style.border_width_bottom = 1
	style.content_margin_left = 20
	style.content_margin_right = 18
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	top.add_theme_stylebox_override("panel", style)
	ui_layer.add_child(top)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	top.add_child(row)

	mode_label = Label.new()
	mode_label.custom_minimum_size = Vector2(300, 0)
	mode_label.add_theme_font_size_override("font_size", 17)
	mode_label.add_theme_color_override("font_color", Color("#e5e1d4"))
	row.add_child(mode_label)

	status_label = Label.new()
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.add_theme_font_size_override("font_size", 15)
	status_label.add_theme_color_override("font_color", Color("#c9d0c8"))
	row.add_child(status_label)

	var menu_button := Button.new()
	menu_button.text = "TITLE"
	menu_button.custom_minimum_size = Vector2(110, 42)
	menu_button.pressed.connect(_show_menu)
	row.add_child(menu_button)
	_update_hud()
	var help_label := Label.new()
	help_label.text = "WASD MOVE   ·   SPACE ATTACK   ·   E SALVAGE / BUILD / BOARD   ·   ESC TITLE"
	help_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	help_label.offset_top = -40
	help_label.offset_bottom = -8
	help_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help_label.add_theme_font_size_override("font_size", 12)
	help_label.add_theme_color_override("font_color", Color("#d4d0c3"))
	help_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(help_label)

func _update_hud() -> void:
	if not GameState.has_live_character():
		return
	var character: Dictionary = GameState.active_character
	var spawn: Dictionary = character.get("spawn", {})
	mode_label.text = "IRONWAKE  /  %s  /  %s" % [str(character.get("mode", "2D")), str(spawn.get("name", "Unknown coast"))]
	status_label.text = "HEALTH %d/%d     TIMBER %d     SCRAP %d     WINCH %d" % [
		int(character.get("health", 100)),
		int(character.get("max_health", 100)),
		GameState.item_count("timber"),
		GameState.item_count("scrap"),
		int(character.get("machines", {}).get("hand_cranked_winch", 0))
	]

func _on_character_died(record: Dictionary) -> void:
	call_deferred("_show_menu", "LIFE ENDED — %s. This character has been permanently archived." % str(record.get("cause_of_death", "Lost on the coast")))
