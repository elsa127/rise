# SkinCardUI
# Individual skin card component for the skin selector grid
# Displays thumbnail, lock icon, equipped badge, and name
extends PanelContainer

# Signal emitted when this card is clicked
signal skin_selected(skin_id: String)

# UI element references
@onready var thumbnail: TextureRect = %Thumbnail
@onready var lock_icon: TextureRect = %LockIcon
@onready var equipped_badge: TextureRect = %EquippedBadge
@onready var skin_name_label: Label = %SkinName
@onready var cost_label: Label = %CostLabel

# Card state
var skin_id: String = ""
var is_unlocked: bool = false
var is_equipped: bool = false
var is_selected: bool = false
var skin_cost: int = 0

# Visual feedback style
var normal_style: StyleBoxFlat
var hover_style: StyleBoxFlat
var selected_style: StyleBoxFlat

# Animation state
var hover_tween: Tween = null
var selection_tween: Tween = null

func _ready() -> void:
	# Setup visual styles for different states
	_setup_styles()
	
	# Connect mouse events for interaction
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	gui_input.connect(_on_gui_input)
	
	# Set initial scale and modulation
	scale = Vector2.ONE
	modulate = Color.WHITE

func _setup_styles() -> void:
	"""Initialize the visual styles for different card states"""
	# Normal state - light beige with subtle border
	normal_style = StyleBoxFlat.new()
	normal_style.bg_color = Color(0.98, 0.94, 0.85, 1.0)
	normal_style.border_width_left = 3
	normal_style.border_width_top = 3
	normal_style.border_width_right = 3
	normal_style.border_width_bottom = 3
	normal_style.border_color = Color(0.97, 0.88, 0.68, 1.0)
	normal_style.corner_radius_top_left = 10
	normal_style.corner_radius_top_right = 10
	normal_style.corner_radius_bottom_right = 10
	normal_style.corner_radius_bottom_left = 10
	
	# Hover state - slightly brighter with golden border
	hover_style = StyleBoxFlat.new()
	hover_style.bg_color = Color(1.0, 0.96, 0.88, 1.0)
	hover_style.border_width_left = 4
	hover_style.border_width_top = 4
	hover_style.border_width_right = 4
	hover_style.border_width_bottom = 4
	hover_style.border_color = Color(1.0, 0.85, 0.4, 1.0)
	hover_style.corner_radius_top_left = 10
	hover_style.corner_radius_top_right = 10
	hover_style.corner_radius_bottom_right = 10
	hover_style.corner_radius_bottom_left = 10
	
	# Selected state - bright highlight with thick golden border
	selected_style = StyleBoxFlat.new()
	selected_style.bg_color = Color(1.0, 0.98, 0.92, 1.0)
	selected_style.border_width_left = 5
	selected_style.border_width_top = 5
	selected_style.border_width_right = 5
	selected_style.border_width_bottom = 5
	selected_style.border_color = Color(1.0, 0.75, 0.2, 1.0)
	selected_style.corner_radius_top_left = 10
	selected_style.corner_radius_top_right = 10
	selected_style.corner_radius_bottom_right = 10
	selected_style.corner_radius_bottom_left = 10
	
	# Apply normal style initially
	add_theme_stylebox_override("panel", normal_style)

func setup(skin_data: Dictionary, unlocked: bool, equipped: bool) -> void:
	"""
	Initialize the card with skin data and state
	
	Args:
		skin_data: Dictionary containing id, name, cost, thumbnail_path
		unlocked: Whether this skin is unlocked
		equipped: Whether this skin is currently equipped
	"""
	# Validate input data
	if skin_data.is_empty():
		push_error("SkinCardUI: setup called with empty skin_data")
		return
	
	skin_id = skin_data.get("id", "")
	if skin_id.is_empty():
		push_error("SkinCardUI: skin_data missing 'id' field")
		return
	
	is_unlocked = unlocked
	is_equipped = equipped
	skin_cost = skin_data.get("cost", 0)
	
	# Set skin name with validation
	if skin_name_label:
		var skin_name = skin_data.get("name", "")
		if skin_name.is_empty():
			push_warning("SkinCardUI: Skin '%s' has no name, using ID" % skin_id)
			skin_name = skin_id.capitalize()
		skin_name_label.text = skin_name
	
	# Load and set thumbnail with placeholder fallback
	if thumbnail:
		var thumbnail_path = skin_data.get("thumbnail_path", "")
		
		if thumbnail_path.is_empty():
			push_warning("SkinCardUI: Skin '%s' has no thumbnail_path" % skin_id)
			_set_placeholder_thumbnail()
		elif not ResourceLoader.exists(thumbnail_path):
			push_warning("SkinCardUI: Thumbnail not found at path: %s for skin '%s'" % [thumbnail_path, skin_id])
			_set_placeholder_thumbnail()
		else:
			# Attempt to load the texture
			var texture = load(thumbnail_path) as Texture2D
			if texture:
				thumbnail.texture = texture
			else:
				push_error("SkinCardUI: Failed to load thumbnail texture from: %s" % thumbnail_path)
				_set_placeholder_thumbnail()
	else:
		push_error("SkinCardUI: Thumbnail TextureRect not found in scene tree")
	
	# Update visual state
	update_visual_state()
	
	# Start equipped badge pulse if this skin is equipped
	if is_equipped and equipped_badge:
		_start_equipped_badge_pulse()


## Set a placeholder thumbnail when the actual thumbnail is missing
func _set_placeholder_thumbnail() -> void:
	"""
	Display a placeholder image when the actual thumbnail is missing or corrupted
	Creates a simple colored placeholder to maintain UI consistency
	"""
	if not thumbnail:
		return
	
	# Try to use a default placeholder image if available
	const PLACEHOLDER_PATH = "res://asset/asset_nara_act/ch_stand.png"
	
	if ResourceLoader.exists(PLACEHOLDER_PATH):
		var placeholder_texture = load(PLACEHOLDER_PATH) as Texture2D
		if placeholder_texture:
			thumbnail.texture = placeholder_texture
			# Tint it slightly to indicate it's a placeholder
			thumbnail.modulate = Color(0.7, 0.7, 0.7, 1.0)
			print("SkinCardUI: Using placeholder thumbnail for skin '%s'" % skin_id)
			return
	
	# If no placeholder image available, create a simple colored rect
	# Clear the texture and use modulation to show a gray box
	thumbnail.texture = null
	thumbnail.modulate = Color(0.5, 0.5, 0.5, 1.0)
	print("SkinCardUI: Using colored placeholder for skin '%s'" % skin_id)

func update_visual_state() -> void:
	"""Update the card's visual elements based on current state with error handling"""
	# Validate UI elements exist before updating them
	if not is_instance_valid(lock_icon):
		push_error("SkinCardUI: lock_icon not found for skin '%s'" % skin_id)
	else:
		_animate_icon_visibility(lock_icon, not is_unlocked)
	
	if not is_instance_valid(equipped_badge):
		push_error("SkinCardUI: equipped_badge not found for skin '%s'" % skin_id)
	else:
		_animate_icon_visibility(equipped_badge, is_equipped)
	
	# Show/hide cost label with validation
	if not is_instance_valid(cost_label):
		push_warning("SkinCardUI: cost_label not found for skin '%s'" % skin_id)
	else:
		if is_unlocked:
			_animate_icon_visibility(cost_label, false)
		else:
			cost_label.visible = true
			cost_label.text = str(skin_cost) + " Diamonds"
	
	# Apply selection style if selected
	if is_selected:
		add_theme_stylebox_override("panel", selected_style)
	else:
		add_theme_stylebox_override("panel", normal_style)


func _animate_icon_visibility(icon: Control, should_show: bool) -> void:
	"""
	Smoothly animate the visibility of an icon
	
	Args:
		icon: The control to animate
		should_show: Whether the icon should be visible
	"""
	if not icon or not is_instance_valid(icon):
		return
	
	# If already in the desired state, skip animation
	if icon.visible == should_show and icon.modulate.a == (1.0 if should_show else 0.0):
		return
	
	# Create visibility animation
	var vis_tween = create_tween()
	vis_tween.set_ease(Tween.EASE_IN_OUT)
	vis_tween.set_trans(Tween.TRANS_CUBIC)
	
	if should_show:
		icon.visible = true
		icon.modulate.a = 0.0
		icon.scale = Vector2(0.8, 0.8)
		vis_tween.set_parallel(true)
		vis_tween.tween_property(icon, "modulate:a", 1.0, 0.25)
		vis_tween.tween_property(icon, "scale", Vector2.ONE, 0.25)
	else:
		vis_tween.set_parallel(true)
		vis_tween.tween_property(icon, "modulate:a", 0.0, 0.2)
		vis_tween.tween_property(icon, "scale", Vector2(0.8, 0.8), 0.2)
		vis_tween.tween_callback(func(): icon.visible = false)

func set_selected(selected: bool) -> void:
	"""
	Set the selection state of this card
	
	Args:
		selected: Whether this card should appear selected
	"""
	is_selected = selected
	
	# Animate the selection change
	if selection_tween:
		selection_tween.kill()
	
	selection_tween = create_tween()
	selection_tween.set_parallel(true)
	selection_tween.set_ease(Tween.EASE_OUT)
	selection_tween.set_trans(Tween.TRANS_BACK)
	
	if is_selected:
		add_theme_stylebox_override("panel", selected_style)
		# Scale up slightly when selected
		selection_tween.tween_property(self, "scale", Vector2(1.05, 1.05), 0.3)
		# Slight brightness increase
		selection_tween.tween_property(self, "modulate", Color(1.1, 1.1, 1.1, 1.0), 0.3)
	else:
		add_theme_stylebox_override("panel", normal_style)
		# Return to normal scale
		selection_tween.tween_property(self, "scale", Vector2.ONE, 0.3)
		# Return to normal brightness
		selection_tween.tween_property(self, "modulate", Color.WHITE, 0.3)
	
	# Start or stop equipped badge pulse animation
	if is_equipped and equipped_badge:
		_start_equipped_badge_pulse()
	elif equipped_badge:
		_stop_equipped_badge_pulse()


func _start_equipped_badge_pulse() -> void:
	"""
	Start a subtle pulsing animation on the equipped badge
	Makes it more noticeable and dynamic
	"""
	if not equipped_badge or not is_instance_valid(equipped_badge):
		return
	
	# Create infinite pulse loop
	var pulse_tween = create_tween()
	pulse_tween.set_loops()
	pulse_tween.set_ease(Tween.EASE_IN_OUT)
	pulse_tween.set_trans(Tween.TRANS_SINE)
	
	# Gentle scale pulsing
	pulse_tween.tween_property(equipped_badge, "scale", Vector2(1.1, 1.1), 0.8)
	pulse_tween.tween_property(equipped_badge, "scale", Vector2.ONE, 0.8)
	
	# Store reference to stop it later if needed
	equipped_badge.set_meta("pulse_tween", pulse_tween)


func _stop_equipped_badge_pulse() -> void:
	"""
	Stop the pulsing animation on the equipped badge
	"""
	if not equipped_badge or not is_instance_valid(equipped_badge):
		return
	
	# Kill the pulse tween if it exists
	if equipped_badge.has_meta("pulse_tween"):
		var pulse_tween = equipped_badge.get_meta("pulse_tween")
		if pulse_tween and is_instance_valid(pulse_tween):
			pulse_tween.kill()
		equipped_badge.remove_meta("pulse_tween")
	
	# Reset to normal scale
	var reset_tween = create_tween()
	reset_tween.tween_property(equipped_badge, "scale", Vector2.ONE, 0.3)

func _on_mouse_entered() -> void:
	"""Handle mouse hover - show highlight if not selected"""
	if not is_selected:
		add_theme_stylebox_override("panel", hover_style)
		
		# Animate hover effect
		if hover_tween:
			hover_tween.kill()
		
		hover_tween = create_tween()
		hover_tween.set_parallel(true)
		hover_tween.set_ease(Tween.EASE_OUT)
		hover_tween.set_trans(Tween.TRANS_CUBIC)
		
		# Slight scale increase on hover
		hover_tween.tween_property(self, "scale", Vector2(1.03, 1.03), 0.2)
		# Slight brightness increase on hover
		hover_tween.tween_property(self, "modulate", Color(1.05, 1.05, 1.05, 1.0), 0.2)

func _on_mouse_exited() -> void:
	"""Handle mouse exit - return to normal or selected style"""
	# Animate exit effect
	if hover_tween:
		hover_tween.kill()
	
	hover_tween = create_tween()
	hover_tween.set_parallel(true)
	hover_tween.set_ease(Tween.EASE_OUT)
	hover_tween.set_trans(Tween.TRANS_CUBIC)
	
	if is_selected:
		add_theme_stylebox_override("panel", selected_style)
		# Return to selected scale
		hover_tween.tween_property(self, "scale", Vector2(1.05, 1.05), 0.2)
		# Return to selected brightness
		hover_tween.tween_property(self, "modulate", Color(1.1, 1.1, 1.1, 1.0), 0.2)
	else:
		add_theme_stylebox_override("panel", normal_style)
		# Return to normal scale
		hover_tween.tween_property(self, "scale", Vector2.ONE, 0.2)
		# Return to normal brightness
		hover_tween.tween_property(self, "modulate", Color.WHITE, 0.2)

func _on_gui_input(event: InputEvent) -> void:
	"""Handle mouse clicks on the card"""
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			# Add a press animation for tactile feedback
			_animate_card_press()
			# Emit signal to notify parent that this skin was selected
			skin_selected.emit(skin_id)


func _animate_card_press() -> void:
	"""
	Create a quick press animation when the card is clicked
	Provides tactile visual feedback
	"""
	var press_tween = create_tween()
	press_tween.set_ease(Tween.EASE_OUT)
	press_tween.set_trans(Tween.TRANS_CUBIC)
	press_tween.set_parallel(true)
	
	# Quick shrink and expand
	var current_scale = scale
	press_tween.tween_property(self, "scale", current_scale * 0.97, 0.08)
	press_tween.chain().tween_property(self, "scale", current_scale, 0.12)
