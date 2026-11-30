extends Control

# Path Level 1 dan Main Menu mengikuti script asli.
# Level 2/3 bisa diganti langsung melalui Inspector jika berbeda.
const MAIN_MENU_PATH: String = "res://scene/MainMenu.tscn"
const LEVEL_1_PATH: String = "res://scene/level_1.tscn"
@export_file("*.tscn") var level_2_path: String = "res://scene/level_2.tscn"
@export_file("*.tscn") var level_3_path: String = "res://scene/level_3.tscn"

# Pertahankan nama export agar texture dari scene lama tetap terbaca.
@export var active_progress_texture: Texture2D
@export var inactive_progress_texture: Texture2D
@export var active_star_texture: Texture2D
@export var inactive_star_texture: Texture2D

const NORMAL_SCALE := Vector2(1.0, 1.0)
const NORMAL_COLOR := Color(1.0, 1.0, 1.0, 1.0)
const LOCKED_COLOR := Color(0.45, 0.45, 0.45, 1.0)
const SHINE_COLOR := Color(1.15, 1.15, 1.15, 1.0)
const ACTIVE_LINE_COLOR := Color(1.0, 0.78, 0.18, 1.0)
const INACTIVE_LINE_COLOR := Color(0.55, 0.55, 0.55, 1.0)

@onready var menu_music := _find(self, "MenuMusic") as AudioStreamPlayer
@onready var card1 := _find(self, "Card1") as Control
@onready var card2 := _find(self, "Card2") as Control
@onready var card3 := _find(self, "Card3") as Control
@onready var back_button := _find(self, "BackButton") as BaseButton
@onready var level1_button := _find(card1, "PlayButton") as BaseButton
@onready var level2_button := _find(card2, "PlayButton") as BaseButton
@onready var level3_button := _find(card3, "PlayButton") as BaseButton
@onready var level1_diamond := _find(card1, "DiamondLabel") as Label
@onready var level2_diamond := _find(card2, "DiamondLabel") as Label
@onready var level3_diamond := _find(card3, "DiamondLabel") as Label
@onready var level2_lock := _find(card2, "LockIcon") as CanvasItem
@onready var level3_lock := _find(card3, "LockIcon") as CanvasItem
@onready var level1_star1 := _find(card1, "Star1") as TextureRect
@onready var level1_star2 := _find(card1, "Star2") as TextureRect
@onready var level1_star3 := _find(card1, "Star3") as TextureRect
@onready var level2_star1 := _find(card2, "Star1") as TextureRect
@onready var level2_star2 := _find(card2, "Star2") as TextureRect
@onready var level2_star3 := _find(card2, "Star3") as TextureRect
@onready var level3_star1 := _find(card3, "Star1") as TextureRect
@onready var level3_star2 := _find(card3, "Star2") as TextureRect
@onready var level3_star3 := _find(card3, "Star3") as TextureRect
@onready var tower_icon1 := _find(self, "TowerIcon1") as TextureRect
@onready var tower_icon2 := _find(self, "TowerIcon2") as TextureRect
@onready var progress_line1 := _find(self, "ProgressLine") as CanvasItem
@onready var progress_line2 := _find(self, "ProgressLine2") as CanvasItem
@onready var lock_progress := _find(self, "LockProgress") as CanvasItem
@onready var game_progress: Node = get_node_or_null("/root/GameProgress")

var level1_unlocked: bool = true
var level2_unlocked: bool = false
var level3_unlocked: bool = false
var changing_scene: bool = false
var card_tweens: Dictionary = {}


func _find(parent: Node, node_name: String) -> Node:
	if not is_instance_valid(parent):
		return null
	var direct: Node = parent.get_node_or_null(NodePath(node_name))
	if direct != null:
		return direct
	return parent.find_child(node_name, true, false)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	if menu_music != null and not menu_music.playing:
		menu_music.volume_db = -8.0
		menu_music.play()

	# Node dekorasi tidak boleh menutupi area klik tombol.
	_setup_mouse_filters(self)
	_connect_button(back_button, _on_back_pressed, "BackButton")
	_connect_button(level1_button, _on_level1_pressed, "Card1/PlayButton")
	_connect_button(level2_button, _on_level2_pressed, "Card2/PlayButton")
	_connect_button(level3_button, _on_level3_pressed, "Card3/PlayButton")
	if back_button != null:
		back_button.disabled = false

	_read_progress()
	setup_card(card1)
	setup_card(card2)
	setup_card(card3)
	_connect_hover(card1, _on_card1_mouse_entered, _on_card1_mouse_exited)
	_connect_hover(card2, _on_card2_mouse_entered, _on_card2_mouse_exited)
	_connect_hover(card3, _on_card3_mouse_entered, _on_card3_mouse_exited)
	update_level_cards()
	update_all_stars()
	update_progress_bar()
	print("LEVEL SELECT READY: ", level1_unlocked, " / ", level2_unlocked, " / ", level3_unlocked)


func _setup_mouse_filters(node: Node) -> void:
	if node is BaseButton:
		var button := node as BaseButton
		button.mouse_filter = Control.MOUSE_FILTER_STOP
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	elif node is Control:
		var control := node as Control
		if control == card1 or control == card2 or control == card3:
			control.mouse_filter = Control.MOUSE_FILTER_PASS
		else:
			control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_setup_mouse_filters(child)


func _connect_button(button: BaseButton, callback: Callable, label: String) -> void:
	if button == null:
		push_error("Level Select: tombol tidak ditemukan: " + label)
		return
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	if not button.pressed.is_connected(callback):
		button.pressed.connect(callback)
	print("BUTTON CONNECTED: ", button.get_path())


func _read_progress() -> void:
	if game_progress == null or not game_progress.has_method("is_level_unlocked"):
		push_warning("Level Select: GameProgress tidak ditemukan atau API berbeda; hanya Level 1 dibuka sementara.")
		return
	level1_unlocked = bool(game_progress.call("is_level_unlocked", 1))
	level2_unlocked = bool(game_progress.call("is_level_unlocked", 2))
	level3_unlocked = bool(game_progress.call("is_level_unlocked", 3))


func _progress_value(method: String, level: int) -> int:
	if game_progress == null or not game_progress.has_method(method):
		return 0
	return int(game_progress.call(method, level))


func setup_card(card: Control) -> void:
	if card == null:
		return
	card.pivot_offset = card.size / 2.0
	card.scale = NORMAL_SCALE


func _connect_hover(card: Control, enter_callback: Callable, exit_callback: Callable) -> void:
	if card == null:
		return
	if not card.mouse_entered.is_connected(enter_callback):
		card.mouse_entered.connect(enter_callback)
	if not card.mouse_exited.is_connected(exit_callback):
		card.mouse_exited.connect(exit_callback)


func update_level_cards() -> void:
	update_level1_card()
	update_level2_card()
	update_level3_card()


func update_level1_card() -> void:
	_update_card(card1, level1_button, level1_diamond, null, level1_unlocked, 1, 5)


func update_level2_card() -> void:
	_update_card(card2, level2_button, level2_diamond, level2_lock, level2_unlocked, 2, 10)


func update_level3_card() -> void:
	_update_card(card3, level3_button, level3_diamond, level3_lock, level3_unlocked, 3, 15)


func _update_card(card: Control, button: BaseButton, diamonds: Label, lock_icon: CanvasItem, unlocked: bool, level: int, total: int) -> void:
	if button != null:
		button.disabled = not unlocked
	if lock_icon != null:
		lock_icon.visible = not unlocked
	if card != null:
		card.modulate = NORMAL_COLOR if unlocked else LOCKED_COLOR
	if diamonds != null:
		if unlocked:
			diamonds.text = "%d/%d" % [_progress_value("get_level_diamonds", level), total]
		else:
			diamonds.text = "????"


func update_all_stars() -> void:
	update_star_set(level1_star1, level1_star2, level1_star3, _progress_value("get_level_stars", 1))
	update_star_set(level2_star1, level2_star2, level2_star3, _progress_value("get_level_stars", 2))
	update_star_set(level3_star1, level3_star2, level3_star3, _progress_value("get_level_stars", 3))


func update_star_set(star1: TextureRect, star2: TextureRect, star3: TextureRect, earned_stars: int) -> void:
	if active_star_texture == null or inactive_star_texture == null:
		return
	var stars: Array[TextureRect] = [star1, star2, star3]
	for i in range(stars.size()):
		if stars[i] != null:
			stars[i].texture = active_star_texture if earned_stars >= i + 1 else inactive_star_texture


func update_progress_bar() -> void:
	if tower_icon1 != null and active_progress_texture != null:
		tower_icon1.texture = active_progress_texture
	if tower_icon2 != null:
		var texture: Texture2D = active_progress_texture if level2_unlocked else inactive_progress_texture
		if texture != null:
			tower_icon2.texture = texture
	if progress_line1 != null:
		progress_line1.modulate = ACTIVE_LINE_COLOR if level2_unlocked else INACTIVE_LINE_COLOR
	if progress_line2 != null:
		progress_line2.modulate = ACTIVE_LINE_COLOR if level3_unlocked else INACTIVE_LINE_COLOR
	if lock_progress != null:
		lock_progress.visible = not level3_unlocked


func _on_card1_mouse_entered() -> void:
	card_hover(card1, level1_unlocked)


func _on_card1_mouse_exited() -> void:
	card_unhover(card1, level1_unlocked)


func _on_card2_mouse_entered() -> void:
	card_hover(card2, level2_unlocked)


func _on_card2_mouse_exited() -> void:
	card_unhover(card2, level2_unlocked)


func _on_card3_mouse_entered() -> void:
	card_hover(card3, level3_unlocked)


func _on_card3_mouse_exited() -> void:
	card_unhover(card3, level3_unlocked)


func card_hover(card: Control, unlocked: bool) -> void:
	if unlocked:
		_animate_card(card, SHINE_COLOR)


func card_unhover(card: Control, unlocked: bool) -> void:
	if unlocked:
		_animate_card(card, NORMAL_COLOR)


func _animate_card(card: Control, target_color: Color) -> void:
	if card == null:
		return
	var previous: Tween = card_tweens.get(card) as Tween
	if previous != null and previous.is_valid():
		previous.kill()
	var tween: Tween = create_tween().set_parallel(true)
	card_tweens[card] = tween
	# Hindari area klik yang terus bergerak ketika kursor di tepi kartu.
	# Efek hover tetap ada melalui perubahan warna, bukan perubahan ukuran.
	card.scale = NORMAL_SCALE
	tween.tween_property(card, "modulate", target_color, 0.12)


func _on_back_pressed() -> void:
	print("BACK BUTTON PRESSED")
	_open_scene(MAIN_MENU_PATH)


func _on_level1_pressed() -> void:
	print("PLAY LEVEL 1 PRESSED")
	if level1_unlocked:
		_open_scene(LEVEL_1_PATH)


func _on_level2_pressed() -> void:
	print("PLAY LEVEL 2 PRESSED")
	if level2_unlocked:
		_open_scene(level_2_path)


func _on_level3_pressed() -> void:
	print("PLAY LEVEL 3 PRESSED")
	if level3_unlocked:
		_open_scene(level_3_path)


func _open_scene(path: String) -> void:
	if changing_scene:
		return
	if path.is_empty() or not ResourceLoader.exists(path, "PackedScene"):
		push_error("Level Select: scene tidak ditemukan: " + path)
		return
	changing_scene = true
	get_tree().paused = false
	var music_was_playing: bool = menu_music != null and menu_music.playing
	if music_was_playing:
		menu_music.stop()
	var result: Error = get_tree().change_scene_to_file(path)
	if result != OK:
		changing_scene = false
		if music_was_playing:
			menu_music.play()
		push_error("Level Select: gagal membuka %s (error %s)" % [path, str(result)])
		return
	print("SCENE DIBUKA: ", path)
