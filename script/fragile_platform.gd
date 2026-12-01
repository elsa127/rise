
extends StaticBody2D

@export var disappear_delay: float = 0.5
@export var respawn_delay: float = 3.0

@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var detection_area: Area2D = $DetectionArea

var is_disappearing: bool = false


func _ready() -> void:

	add_to_group("fragile_platform")

	if not detection_area.body_entered.is_connected(_on_body_entered):
		detection_area.body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:

	if is_disappearing:
		return

	if body.name != "PlayerNara" and not body.is_in_group("player"):
		return

	is_disappearing = true

	# Tunggu sebelum platform hilang
	await get_tree().create_timer(
		disappear_delay, false
	).timeout

	# Platform menghilang
	hide()

	collision.set_deferred("disabled", true)

	# Tunggu sebelum muncul kembali
	await get_tree().create_timer(
		respawn_delay, false
	).timeout

	# Tunggu jika player masih berada di area platform
	while detection_area.has_overlapping_bodies():
		await get_tree().create_timer(0.1, false).timeout

	# Platform muncul kembali
	show()

	collision.set_deferred("disabled", false)

	is_disappearing = false
