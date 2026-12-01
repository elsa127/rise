
extends Control


# ==========================================
# SCENE PATH
# ==========================================

const LEVEL_SELECT_PATH = "res://scene/level_select.tscn"
const SKIN_SELECTOR_PATH = "res://scene/skin_selector.tscn"


# ==========================================
# AUDIO MENU
# ==========================================

@onready var menu_music: AudioStreamPlayer = get_node_or_null("MenuMusic")


# ==========================================
# BUTTON
# ==========================================

@onready var play_button: TextureButton = $PlayButton
@onready var skin_button: TextureButton = $SkinButton
@onready var exit_button: TextureButton = $ExitButton


# ==========================================
# READY
# ==========================================

func _ready() -> void:

	get_tree().paused = false

	if menu_music != null and not menu_music.playing:
		menu_music.volume_db = -8.0
		menu_music.play()

	if not play_button.pressed.is_connected(_on_play_pressed):
		play_button.pressed.connect(_on_play_pressed)

	if not skin_button.pressed.is_connected(_on_skin_pressed):
		skin_button.pressed.connect(_on_skin_pressed)

	if not exit_button.pressed.is_connected(_on_exit_pressed):
		exit_button.pressed.connect(_on_exit_pressed)


# ==========================================
# PLAY
# ==========================================

func _on_play_pressed() -> void:

	print("PLAY DIPENCET → LEVEL SELECT")

	change_scene(LEVEL_SELECT_PATH)


# ==========================================
# SKIN STORE
# ==========================================

func _on_skin_pressed() -> void:

	print("SKIN DIPENCET → SKIN SELECTOR")

	change_scene(SKIN_SELECTOR_PATH)


# ==========================================
# EXIT
# ==========================================

func _on_exit_pressed() -> void:

	print("EXIT DIPENCET")

	get_tree().quit()


# ==========================================
# CHANGE SCENE
# ==========================================

func change_scene(path: String) -> void:

	if not ResourceLoader.exists(path):
		push_error("SCENE TIDAK DITEMUKAN: " + path)
		return

	get_tree().paused = false

	if menu_music != null:
		menu_music.stop()

	var error = get_tree().change_scene_to_file(path)

	if error != OK:
		push_error("GAGAL MEMBUKA SCENE: " + path)

		if menu_music != null:
			menu_music.play()
