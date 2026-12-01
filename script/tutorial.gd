extends Control

signal tutorial_finished
signal tutorial_failed

const LEVEL_1_PATH: String = "res://scene/level_1.tscn"

@onready var play_button: BaseButton = find_child("PlayButton", true, false) as BaseButton

var tutorial_done: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := find_child("BG", true, false) as Control
	if bg != null:
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if play_button == null:
		push_error("Tutorial: PlayButton (Button/TextureButton) tidak ditemukan.")
		call_deferred("_abort_tutorial")
		return
	play_button.disabled = false
	play_button.mouse_filter = Control.MOUSE_FILTER_STOP
	if not play_button.pressed.is_connected(_on_play_pressed):
		play_button.pressed.connect(_on_play_pressed)
	show()


func _on_play_pressed() -> void:
	if tutorial_done:
		return
	tutorial_done = true
	if get_tree().current_scene == self:
		# Tes F6: pindah ke Level 1 tanpa menyimpan status tutorial.
		get_tree().paused = false
		var result := get_tree().change_scene_to_file(LEVEL_1_PATH)
		if result != OK:
			tutorial_done = false
			push_error("Level 1 gagal dibuka: " + str(result))
		return

	# Saat dipanggil Level 1, level yang menyimpan status dan membuka pause.
	hide()
	tutorial_finished.emit()
	queue_free()


func _abort_tutorial() -> void:
	if get_tree().current_scene == self:
		get_tree().paused = false
		return
	hide()
	tutorial_failed.emit()
	queue_free()
