
extends Control

@onready var close_button: BaseButton = find_child("CloseButton", true, false) as BaseButton

func _ready() -> void:
	show()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	print("Diamond Store berhasil dimuat")

	if close_button:
		close_button.disabled = false
		close_button.mouse_filter = Control.MOUSE_FILTER_STOP

		if not close_button.pressed.is_connected(_on_close_button_pressed):
			close_button.pressed.connect(_on_close_button_pressed)

		print("CloseButton ditemukan")
	else:
		push_error("CloseButton tidak ditemukan!")

func _on_close_button_pressed() -> void:
	print("Diamond Store ditutup")
	queue_free()
