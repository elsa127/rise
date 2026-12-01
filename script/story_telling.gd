extends Control

signal story_completed
signal story_failed

@export var text_speed: float = 0.035

@onready var title_label: Label = find_child("TitleLabel", true, false) as Label
@onready var story_label: Label = find_child("StoryLabel", true, false) as Label
@onready var page_label: Label = find_child("PageLabel", true, false) as Label
@onready var next_button: BaseButton = find_child("NextButton", true, false) as BaseButton
@onready var skip_button: BaseButton = find_child("SkipButton", true, false) as BaseButton

var current_page: int = 0
var is_typing: bool = false
var story_finished: bool = false
var text_tween: Tween

var stories: Array[String] = [
	"In a forgotten kingdom, a young adventurer named Nara sets out to conquer three mysterious towers.",
	"With her signature red scarf and a courageous heart, she must overcome dangerous traps, collect magical diamonds, and reach the highest peak.",
	"Every fall is a lesson. Every jump is a new hope.\n\nFall. Learn. Rise again!"
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if story_label == null or next_button == null:
		push_error("StoryTelling: node StoryLabel (Label) dan NextButton (Button/TextureButton) wajib ada.")
		call_deferred("_abort_story")
		return

	if title_label != null:
		title_label.text = "The Story of Nara"
	story_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	next_button.disabled = false
	next_button.mouse_filter = Control.MOUSE_FILTER_STOP
	if not next_button.pressed.is_connected(_on_next_pressed):
		next_button.pressed.connect(_on_next_pressed)
	if skip_button != null:
		skip_button.disabled = false
		skip_button.mouse_filter = Control.MOUSE_FILTER_STOP
		if not skip_button.pressed.is_connected(_on_skip_pressed):
			skip_button.pressed.connect(_on_skip_pressed)
	start_story()


func start_story() -> void:
	get_tree().paused = true
	current_page = 0
	show()
	show_story()


func show_story() -> void:
	if text_tween and text_tween.is_valid():
		text_tween.kill()
	story_label.text = stories[current_page]
	story_label.visible_characters = 0
	if page_label != null:
		page_label.text = "%d / %d" % [current_page + 1, stories.size()]
	is_typing = true
	var character_count: int = story_label.get_total_character_count()
	text_tween = create_tween()
	text_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	text_tween.tween_property(story_label, "visible_characters", character_count, character_count * maxf(text_speed, 0.001))
	text_tween.finished.connect(_on_typing_finished)


func _on_typing_finished() -> void:
	is_typing = false
	story_label.visible_characters = -1


func _on_next_pressed() -> void:
	if story_finished:
		return
	if is_typing:
		if text_tween and text_tween.is_valid():
			text_tween.kill()
		_on_typing_finished()
		return
	current_page += 1
	if current_page >= stories.size():
		finish_story()
		return
	show_story()


func _on_skip_pressed() -> void:
	finish_story()


func finish_story() -> void:
	if story_finished:
		return
	story_finished = true
	if text_tween and text_tween.is_valid():
		text_tween.kill()
	hide()
	if get_tree().current_scene == self:
		get_tree().paused = false
	story_completed.emit()
	queue_free()


func _abort_story() -> void:
	# Jangan simpan status cerita jika UI gagal dimuat.
	hide()
	if get_tree().current_scene == self:
		get_tree().paused = false
	story_failed.emit()
	queue_free()
