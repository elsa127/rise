extends Node2D


# =====================================================
# SCENE PATH
# =====================================================

const MAIN_MENU_PATH: String = "res://scene/MainMenu.tscn"
const LEVEL_SELECT_PATH: String = "res://scene/level_select.tscn"
@export_file("*.tscn") var intro_scene_path: String = "res://scene/story_telling.tscn"
@export_file("*.tscn") var tutorial_scene_path: String = "res://scene/tutorial.tscn"
const INTRO_SAVE_PATH: String = "user://rise_story.cfg"
var intro_active: bool = false


# =====================================================
# HUD
# =====================================================

@onready var diamond_label: Label = $HUD/DiamondLabel

@onready var heart1: CanvasItem = $HUD/Heart1
@onready var heart2: CanvasItem = $HUD/Heart2
@onready var heart3: CanvasItem = $HUD/Heart3

@onready var timer_label: Label = $HUD/TimerLabel
@onready var height_label: Label = $HUD/HeightLabel


# =====================================================
# PLAYER
# =====================================================

@onready var player: CharacterBody2D = $PlayerNara


# =====================================================
# RESULT UI
# =====================================================

@onready var level_complete_ui = $HUD/LevelCompleteUI
@onready var game_over_ui = $HUD/GameOverUI



# =====================================================
# AUDIO LEVEL
# =====================================================

@onready var bg_music = _find_audio_player("BGMusic")
@onready var win_sfx = _find_audio_player("WinSFX")
@onready var game_over_sfx = _find_audio_player("GameOverSFX")


# =====================================================
# DIAMOND
# =====================================================

var diamonds_collected: int = 0
var total_diamonds: int = 0


# =====================================================
# HEALTH
# =====================================================

var lives: int = 3

var can_take_damage: bool = true

const DAMAGE_COOLDOWN: float = 1.0


# =====================================================
# TIMER LEVEL 1
# =====================================================

# Durasi awal level; dapat diubah dari Inspector.
const LEVEL_TIME: float = 60.0
@export var level_duration: float = LEVEL_TIME

var time_left: float = LEVEL_TIME
var timer_finished: bool = false


# =====================================================
# HEIGHT
# =====================================================

var start_player_y: float = 0.0


# =====================================================
# STATUS LEVEL
# =====================================================

var level_finished: bool = false


# =====================================================
# READY
# =====================================================

func _ready():

	# Pastikan level tidak masih pause
	get_tree().paused = false
	_setup_level_audio()
	level_complete_ui.process_mode = Node.PROCESS_MODE_ALWAYS
	game_over_ui.process_mode = Node.PROCESS_MODE_ALWAYS


	# -------------------------------------------------
	# DIAMOND
	# -------------------------------------------------

	var diamonds = get_tree().get_nodes_in_group(
		"diamond"
	)

	total_diamonds = diamonds.size()


	for diamond in diamonds:

		if diamond.has_signal("collected"):

			if not diamond.collected.is_connected(_on_diamond_collected):
				diamond.collected.connect(_on_diamond_collected)


	update_diamond_ui()


	print(
		"TOTAL DIAMOND LEVEL 1: ",
		total_diamonds
	)


	# -------------------------------------------------
	# HEALTH
	# -------------------------------------------------

	lives = 3

	can_take_damage = true

	update_health_ui()


	# -------------------------------------------------
	# TIMER
	# -------------------------------------------------

	time_left = maxf(level_duration, 1.0)

	timer_finished = false

	update_timer_ui()


	# -------------------------------------------------
	# HEIGHT
	# -------------------------------------------------

	start_player_y = player.global_position.y

	update_height_ui()


	# -------------------------------------------------
	# LEVEL COMPLETE SIGNAL
	# -------------------------------------------------

	if not level_complete_ui.next_level_requested.is_connected(_on_next_level_requested):
		level_complete_ui.next_level_requested.connect(_on_next_level_requested)

	if not level_complete_ui.main_menu_requested.is_connected(_on_level_complete_main_menu_requested):
		level_complete_ui.main_menu_requested.connect(_on_level_complete_main_menu_requested)


	# -------------------------------------------------
	# GAME OVER SIGNAL
	# -------------------------------------------------

	if not game_over_ui.retry_requested.is_connected(_on_retry_requested):
		game_over_ui.retry_requested.connect(_on_retry_requested)

	if not game_over_ui.main_menu_requested.is_connected(_on_game_over_main_menu_requested):
		game_over_ui.main_menu_requested.connect(_on_game_over_main_menu_requested)


	print("============================")
	print("LEVEL 1 DIMULAI")
	print("============================")

	_show_intro_if_needed()


# =====================================================
# PROCESS
# =====================================================

func _process(delta: float):

	if level_finished or intro_active:
		return


	update_timer(delta)

	update_height_ui()


# =====================================================
# DIAMOND
# =====================================================

func _on_diamond_collected():

	if level_finished or intro_active:
		return


	diamonds_collected += 1


	update_diamond_ui()


	print(
		"Diamond Level 1: ",
		diamonds_collected,
		"/",
		total_diamonds
	)


	if diamonds_collected >= total_diamonds:

		print(
			"SEMUA DIAMOND LEVEL 1 TERKUMPUL!"
		)


# =====================================================
# UPDATE DIAMOND UI
# =====================================================

func update_diamond_ui():

	diamond_label.text = (
		str(diamonds_collected)
		+ "/"
		+ str(total_diamonds)
	)


# =====================================================
# HEALTH
# =====================================================

func take_damage(amount: int = 1):

	if level_finished or intro_active:
		return


	if not can_take_damage:
		return


	can_take_damage = false


	lives -= amount


	if lives < 0:

		lives = 0


	update_health_ui()


	print(
		"Nyawa sekarang: ",
		lives
	)


	# -------------------------------------------------
	# NYAWA HABIS
	# -------------------------------------------------

	if lives <= 0:

		print(
			"NYAWA HABIS!"
		)

		show_game_over(
			"HEALTH"
		)

		return


	# -------------------------------------------------
	# DAMAGE COOLDOWN
	# -------------------------------------------------

	await get_tree().create_timer(
		DAMAGE_COOLDOWN
	).timeout


	if level_finished:
		return


	can_take_damage = true


# =====================================================
# UPDATE HEALTH UI
# =====================================================

func update_health_ui():

	heart1.visible = lives >= 1

	heart2.visible = lives >= 2

	heart3.visible = lives >= 3


# =====================================================
# TIMER
# =====================================================

func update_timer(delta: float):

	if time_left <= 0:
		return


	time_left -= delta


	if time_left <= 0:

		time_left = 0


		if not timer_finished:

			timer_finished = true


			print(
				"WAKTU LEVEL 1 HABIS!"
			)


			show_game_over(
				"TIME"
			)


	update_timer_ui()


# =====================================================
# TIMER UI
# =====================================================

func update_timer_ui():

	var total_seconds: int = int(
		ceil(time_left)
	)


	var minutes: int = int(
		total_seconds / 60.0
	)


	var seconds: int = (
		total_seconds % 60
	)


	timer_label.text = "%02d:%02d" % [
		minutes,
		seconds
	]


# =====================================================
# HEIGHT
# =====================================================

func update_height_ui():

	var distance_up: float = (
		start_player_y
		- player.global_position.y
	)


	if distance_up < 0:

		distance_up = 0


	var height: int = int(
		distance_up / 10.0
	)


	height_label.text = str(
		height
	)


# =====================================================
# GET CURRENT HEIGHT
# =====================================================

func get_current_height() -> int:

	var distance_up: float = (
		start_player_y
		- player.global_position.y
	)


	if distance_up < 0:

		distance_up = 0


	return int(
		distance_up / 10.0
	)


# =====================================================
# WAKTU HASIL
# =====================================================

func get_elapsed_time_text() -> String:

	var elapsed_time: float = (
		maxf(level_duration, 1.0)
		- time_left
	)


	var total_seconds: int = int(
		elapsed_time
	)


	var minutes: int = int(
		total_seconds / 60.0
	)


	var seconds: int = (
		total_seconds % 60
	)


	return "%02d:%02d" % [
		minutes,
		seconds
	]


# =====================================================
# SCORE
# =====================================================

func calculate_score() -> int:

	# 1 diamond = 1000 score
	var diamond_score: int = (
		diamonds_collected * 1000
	)


	# Sisa waktu memberi bonus score
	var time_score: int = int(
		time_left * 50
	)


	return (
		diamond_score
		+ time_score
	)


# =====================================================
# LEVEL COMPLETE
# =====================================================

func level_complete():

	if level_finished or intro_active:
		return


	level_finished = true
	_save_level_progress()
	_play_result_audio(win_sfx)


	print(
		"LEVEL 1 COMPLETE!"
	)


	# -------------------------------------------------
	# STOP PLAYER
	# -------------------------------------------------

	player.velocity = Vector2.ZERO

	player.set_physics_process(
		false
	)


	# -------------------------------------------------
	# HASIL
	# -------------------------------------------------

	var time_text: String = (
		get_elapsed_time_text()
	)


	var final_height: int = (
		get_current_height()
	)


	var score: int = (
		calculate_score()
	)


	# -------------------------------------------------
	# LEVEL COMPLETE UI
	# -------------------------------------------------

	level_complete_ui.show_result(
		time_text,
		diamonds_collected,
		total_diamonds,
		score,
		final_height
	)


	# Pause gameplay
	get_tree().paused = true


# =====================================================
# LAVA / API LEVEL 1
# =====================================================

func instant_game_over():

	if level_finished or intro_active:
		return


	print(
		"GAME OVER - NARA TERKENA HAZARD LEVEL 1!"
	)


	show_game_over(
		"LAVA"
	)


# =====================================================
# GAME OVER
# =====================================================

func show_game_over(reason: String):

	if level_finished or intro_active:
		return


	level_finished = true
	_play_result_audio(game_over_sfx)


	print(
		"GAME OVER LEVEL 1! Penyebab: ",
		reason
	)


	# -------------------------------------------------
	# STOP PLAYER
	# -------------------------------------------------

	player.velocity = Vector2.ZERO

	player.set_physics_process(
		false
	)


	# -------------------------------------------------
	# HASIL
	# -------------------------------------------------

	var time_text: String = (
		get_elapsed_time_text()
	)


	var final_height: int = (
		get_current_height()
	)


	var score: int = (
		calculate_score()
	)


	# -------------------------------------------------
	# TAMPILKAN GAME OVER
	# -------------------------------------------------

	game_over_ui.show_game_over(
		time_text,
		diamonds_collected,
		total_diamonds,
		score,
		final_height
	)


	get_tree().paused = true


# =====================================================
# GANTI SCENE AMAN
# =====================================================

func change_scene_safely(path: String):

	get_tree().paused = false


	if not ResourceLoader.exists(
		path
	):

		print(
			"ERROR: SCENE TIDAK DITEMUKAN: ",
			path
		)

		return


	var error = (
		get_tree().change_scene_to_file(
			path
		)
	)


	print(
		"HASIL PINDAH SCENE: ",
		error
	)


# =====================================================
# GAME OVER → RETRY
# =====================================================

func _on_retry_requested():

	print(
		"RETRY LEVEL 1 DIPENCET"
	)


	get_tree().paused = false


	get_tree().reload_current_scene()


# =====================================================
# LEVEL COMPLETE → NEXT
# =====================================================

func _on_next_level_requested():

	print(
		"LEVEL 1 SELESAI → LEVEL SELECT"
	)


	get_tree().paused = false


	change_scene_safely(
		LEVEL_SELECT_PATH
	)


# =====================================================
# LEVEL COMPLETE → MAIN MENU
# =====================================================

func _on_level_complete_main_menu_requested():

	print(
		"LEVEL 1 WIN → MAIN MENU"
	)


	change_scene_safely(
		MAIN_MENU_PATH
	)


# =====================================================
# GAME OVER → MAIN MENU
# =====================================================

func _on_game_over_main_menu_requested():

	print(
		"LEVEL 1 GAME OVER → MAIN MENU"
	)


	change_scene_safely(
		MAIN_MENU_PATH
	)


# =====================================================
# AUDIO HELPERS
# =====================================================

func _find_audio_player(node_name: String):
	var audio = find_child(node_name, true, false)
	if audio is AudioStreamPlayer or audio is AudioStreamPlayer2D:
		return audio

	push_warning("Audio node tidak ditemukan / tipe tidak sesuai: " + node_name)
	return null


func _setup_level_audio() -> void:
	for audio in [win_sfx, game_over_sfx]:
		if is_instance_valid(audio):
			audio.process_mode = Node.PROCESS_MODE_ALWAYS
			audio.stop()
			audio.stream_paused = false

	if is_instance_valid(bg_music):
		bg_music.process_mode = Node.PROCESS_MODE_PAUSABLE
		if bg_music.stream != null:
			bg_music.stream_paused = false
			if not bg_music.playing:
				bg_music.play()
		else:
			push_warning("BGMusic: Stream masih kosong.")


func _play_result_audio(result_audio) -> void:
	if is_instance_valid(bg_music):
		bg_music.stop()

	for audio in [win_sfx, game_over_sfx]:
		if is_instance_valid(audio):
			audio.stop()

	# Hentikan suara langkah saat hasil level muncul.
	var footsteps = player.find_child("WalkSFX", true, false)
	if footsteps is AudioStreamPlayer or footsteps is AudioStreamPlayer2D:
		footsteps.stop()

	if is_instance_valid(result_audio):
		if result_audio.stream != null:
			result_audio.stream_paused = false
			result_audio.play()
		else:
			push_warning(str(result_audio.name) + ": Stream masih kosong.")


# =====================================================
# SIMPAN PROGRESS LEVEL 1
# =====================================================

func _save_level_progress() -> void:
	var stars: int = 1
	if total_diamonds > 0:
		if diamonds_collected >= total_diamonds:
			stars = 3
		elif diamonds_collected * 2 >= total_diamonds:
			stars = 2

	var progress: Node = get_node_or_null("/root/GameProgress")
	if progress == null or not progress.has_method("complete_level"):
		push_error("GameProgress belum terpasang sebagai Autoload.")
		return
	progress.call("complete_level", 1, diamonds_collected, stars)


# =====================================================
# STORYTELLING DAN TUTORIAL - HANYA SEKALI
# =====================================================

func _has_completed_level_one() -> bool:
	var progress: Node = get_node_or_null("/root/GameProgress")
	if progress != null:
		if progress.has_method("get_level_stars"):
			if int(progress.call("get_level_stars", 1)) > 0:
				return true
		if progress.has_method("is_level_unlocked"):
			if bool(progress.call("is_level_unlocked", 2)):
				return true
	return false


func _intro_seen(section: String) -> bool:
	var config := ConfigFile.new()
	if config.load(INTRO_SAVE_PATH) == OK:
		return bool(config.get_value(section, "level_1_seen", false))
	return false


func _save_intro_seen(section: String) -> void:
	var config := ConfigFile.new()
	config.load(INTRO_SAVE_PATH)
	config.set_value(section, "level_1_seen", true)
	var error := config.save(INTRO_SAVE_PATH)
	if error != OK:
		push_warning("Gagal menyimpan status " + section + ": " + str(error))


func _show_intro_if_needed() -> void:
	if intro_active:
		return
	if _has_completed_level_one():
		return

	intro_active = true
	get_tree().paused = true
	if not _intro_seen("story"):
		if _open_intro_scene(intro_scene_path, "StoryLayer", "story_completed", "story_failed", _on_story_completed, _on_story_failed):
			return
	_show_tutorial_if_needed()


func _show_tutorial_if_needed() -> void:
	if not is_inside_tree() or level_finished:
		return
	if _intro_seen("tutorial"):
		_finish_intro_sequence()
		return

	get_tree().paused = true
	if not _open_intro_scene(tutorial_scene_path, "TutorialLayer", "tutorial_finished", "tutorial_failed", _on_tutorial_completed, _on_tutorial_failed):
		_finish_intro_sequence()


func _open_intro_scene(path: String, layer_name: String, completed_signal: String, failed_signal: String, completed_callback: Callable, failed_callback: Callable) -> bool:
	if not ResourceLoader.exists(path, "PackedScene"):
		push_warning("Scene intro tidak ditemukan: " + path)
		return false
	var packed := load(path) as PackedScene
	if packed == null:
		push_warning("Gagal memuat scene: " + path)
		return false
	var ui := packed.instantiate()
	if not ui is Control or not ui.has_signal(completed_signal):
		push_warning("Root Control atau signal " + completed_signal + " tidak ditemukan: " + path)
		ui.free()
		return false

	var layer := CanvasLayer.new()
	layer.name = layer_name
	layer.layer = 20
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	ui.process_mode = Node.PROCESS_MODE_ALWAYS
	ui.connect(completed_signal, completed_callback.bind(layer), CONNECT_ONE_SHOT)
	if ui.has_signal(failed_signal):
		ui.connect(failed_signal, failed_callback.bind(layer), CONNECT_ONE_SHOT)
	layer.add_child(ui)
	return true


func _on_story_completed(layer: CanvasLayer) -> void:
	_save_intro_seen("story")
	layer.queue_free()
	call_deferred("_show_tutorial_if_needed")


func _on_story_failed(layer: CanvasLayer) -> void:
	layer.queue_free()
	push_warning("Storytelling gagal dimuat; status cerita tidak disimpan.")
	call_deferred("_show_tutorial_if_needed")


func _on_tutorial_completed(layer: CanvasLayer) -> void:
	_save_intro_seen("tutorial")
	layer.queue_free()
	_finish_intro_sequence()


func _on_tutorial_failed(layer: CanvasLayer) -> void:
	layer.queue_free()
	push_warning("Tutorial gagal dimuat; status tutorial tidak disimpan.")
	_finish_intro_sequence()


func _finish_intro_sequence() -> void:
	intro_active = false
	get_tree().paused = false
	print("INTRO SELESAI - LEVEL 1 DIMULAI")
