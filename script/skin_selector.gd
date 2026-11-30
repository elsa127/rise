# SkinSelector
# UI controller for the skin selector scene
# Handles skin browsing, previewing, purchasing, and equipping
extends Control

# UI element references
@onready var skin_grid: GridContainer = %SkinsGridContainer
@onready var preview_sprite: TextureRect = %PreviewSprite
@onready var skin_name_label: Label = %SkinNameLabel
@onready var skin_status_label: Label = %SkinStatusLabel
@onready var action_button: Button = %ActionButton
@onready var diamond_count_label: Label = %DiamondCountLabel
@onready var diamond_store_button: BaseButton = get_node_or_null("%DiamondStoreButton") as BaseButton
@onready var back_button: TextureButton = %BackButton
@onready var confirmation_dialog: ConfirmationDialog = %PurchaseConfirmationDialog
@onready var message_dialog: AcceptDialog = %MessageDialog

# Preload SkinCardUI scene
const SkinCardUI = preload("res://scene/ui/skin_card_ui.tscn")
const DIAMOND_STORE_PATH = "res://scene/DiamondStore.tscn"
@export var diamond_store_scene: PackedScene

# Reference to SkinManager autoload
var skin_manager: Node = null

# Currently selected skin ID
var selected_skin_id: String = ""

# Track created skin cards for updating their state
var skin_cards: Array[Node] = []

# Audio player for UI sounds
var ui_sound_player: AudioStreamPlayer = null

# Animation tweens for smooth transitions
var preview_tween: Tween = null

# Button debouncing to prevent rapid clicking/double purchases
var is_processing_action: bool = false
const ACTION_COOLDOWN_MS: int = 500  # 500ms cooldown between actions


func _ready() -> void:
	# Get reference to SkinManager autoload
	if has_node("/root/SkinManager"):
		skin_manager = get_node("/root/SkinManager")
		print("SkinSelector: Successfully connected to SkinManager")
	else:
		push_error("SkinSelector: SkinManager autoload not found!")
		_show_message("Error", "Failed to initialize skin system. Please restart the game.")
		return
	
	# Validate required UI elements
	if not _validate_ui_elements():
		push_error("SkinSelector: Critical UI elements missing")
		_show_message("Error", "UI initialization failed. Please restart the game.")
		return
	
	# Setup audio player for UI sounds
	_setup_audio_player()
	
	# Connect button signals with error handling
	if action_button:
		action_button.pressed.connect(_on_action_button_pressed)
		action_button.mouse_entered.connect(_on_button_hover)
		print("SkinSelector: Action button signals connected")
	else:
		push_error("SkinSelector: action_button not found")
	
	if back_button:
		back_button.pressed.connect(_on_back_pressed)
		back_button.mouse_entered.connect(_on_button_hover)
		print("SkinSelector: Back button signals connected")
	else:
		push_error("SkinSelector: back_button not found")
	
	if confirmation_dialog:
		confirmation_dialog.confirmed.connect(_on_purchase_confirmed)
		print("SkinSelector: Confirmation dialog signals connected")
	else:
		push_error("SkinSelector: confirmation_dialog not found")
	
	# Connect the Diamond Store button
	if diamond_store_button == null:
		diamond_store_button = find_child("DiamondStoreButton", true, false) as BaseButton
	if is_instance_valid(diamond_store_button):
		diamond_store_button.disabled = false
		diamond_store_button.mouse_filter = Control.MOUSE_FILTER_STOP
		print("DiamondStoreButton connected: ", diamond_store_button.get_path())
		if not diamond_store_button.pressed.is_connected(_on_diamond_store_pressed):
			diamond_store_button.pressed.connect(_on_diamond_store_pressed)
		if not diamond_store_button.mouse_entered.is_connected(_on_button_hover):
			diamond_store_button.mouse_entered.connect(_on_button_hover)
	else:
		push_warning("SkinSelector: DiamondStoreButton not found")

	# Populate the skin grid with cards
	populate_skin_grid()
	
	# Update diamond display
	update_diamond_display()
	
	# Select the currently equipped skin by default
	var current_skin = skin_manager.get_current_skin_id()
	_on_skin_selected(current_skin)
	
	print("SkinSelector: Initialization complete")


## Validate that all required UI elements are present
func _validate_ui_elements() -> bool:
	"""Check that all critical UI elements are present in the scene tree"""
	var all_valid = true
	
	if not is_instance_valid(skin_grid):
		push_error("SkinSelector: skin_grid not found")
		all_valid = false
	
	if not is_instance_valid(preview_sprite):
		push_error("SkinSelector: preview_sprite not found")
		all_valid = false
	
	if not is_instance_valid(skin_name_label):
		push_error("SkinSelector: skin_name_label not found")
		all_valid = false
	
	if not is_instance_valid(diamond_count_label):
		push_error("SkinSelector: diamond_count_label not found")
		all_valid = false
	
	# These are warnings, not critical errors
	if not is_instance_valid(skin_status_label):
		push_warning("SkinSelector: skin_status_label not found")
	
	if not is_instance_valid(action_button):
		push_warning("SkinSelector: action_button not found")
	
	if not is_instance_valid(back_button):
		push_warning("SkinSelector: back_button not found")
	
	if not is_instance_valid(confirmation_dialog):
		push_warning("SkinSelector: confirmation_dialog not found")
	
	if not is_instance_valid(message_dialog):
		push_warning("SkinSelector: message_dialog not found")
	
	return all_valid


func populate_skin_grid() -> void:
	"""
	Create SkinCardUI instances dynamically for all available skins
	and add them to the grid container with error handling
	"""
	if not skin_manager:
		push_error("SkinSelector: Cannot populate grid - SkinManager not available")
		_show_message("Error", "Failed to load skin data. Please restart the game.")
		return
	
	if not is_instance_valid(skin_grid):
		push_error("SkinSelector: skin_grid container not found in scene tree")
		return
	
	# Clear any existing cards
	for child in skin_grid.get_children():
		child.queue_free()
	skin_cards.clear()
	
	# Get all skins from SkinManager
	var all_skins = skin_manager.get_all_skins()
	
	if all_skins.is_empty():
		push_error("SkinSelector: No skins available from SkinManager")
		_show_message("Error", "No skins available. Please check game installation.")
		return
	
	var current_skin_id = skin_manager.get_current_skin_id()
	
	# Create a card for each skin
	var card_count = 0
	for skin_data in all_skins:
		# Validate skin data
		if skin_data.is_empty():
			push_warning("SkinSelector: Skipping empty skin data entry")
			continue
		
		var skin_id = skin_data.get("id", "")
		if skin_id.is_empty():
			push_warning("SkinSelector: Skipping skin with no ID")
			continue
		
		# Instantiate card with error handling
		var card = SkinCardUI.instantiate()
		if not is_instance_valid(card):
			push_error("SkinSelector: Failed to instantiate SkinCardUI for skin '%s'" % skin_id)
			continue
		
		# Get skin state
		var is_unlocked = skin_manager.is_skin_unlocked(skin_id)
		var is_equipped = (skin_id == current_skin_id)
		
		# Add to grid before setup so @onready references are initialized
		skin_grid.add_child(card)
		card.setup(skin_data, is_unlocked, is_equipped)
		
		# Connect to the card's selection signal with error handling
		if card.has_signal("skin_selected"):
			card.skin_selected.connect(_on_skin_selected)
		else:
			push_warning("SkinSelector: SkinCardUI for '%s' missing 'skin_selected' signal" % skin_id)
		
		# Set initial state for entrance animation
		card.modulate.a = 0.0
		card.scale = Vector2(0.5, 0.5)
		
		
		# Track the card for future updates
		skin_cards.append(card)
		card_count += 1
	
	if card_count == 0:
		push_error("SkinSelector: No skin cards were created")
		_show_message("Error", "Failed to load skins. Please restart the game.")
		return
	
	# Animate cards entrance with staggered timing
	_animate_card_entrance()
	
	print("SkinSelector: Populated grid with %d skin cards" % card_count)


func _animate_card_entrance() -> void:
	"""
	Animate the entrance of skin cards with staggered timing for a polished look
	"""
	var delay = 0.0
	var delay_increment = 0.08  # 80ms between each card
	
	for card in skin_cards:
		if not is_instance_valid(card):
			continue
		
		# Set initial state for entrance animation
		card.rotation_degrees = -5.0  # Slight initial rotation
		
		# Create entrance tween for this card
		var entrance_tween = create_tween()
		entrance_tween.set_ease(Tween.EASE_OUT)
		entrance_tween.set_trans(Tween.TRANS_BACK)
		entrance_tween.set_parallel(true)
		
		# Stagger the animation start
		entrance_tween.tween_property(card, "modulate:a", 1.0, 0.4).set_delay(delay)
		entrance_tween.tween_property(card, "scale", Vector2.ONE, 0.4).set_delay(delay)
		entrance_tween.tween_property(card, "rotation_degrees", 0.0, 0.4).set_delay(delay)
		
		delay += delay_increment


func _setup_audio_player() -> void:
	"""
	Setup audio player for UI sound effects
	"""
	# Create an AudioStreamPlayer for UI sounds
	ui_sound_player = AudioStreamPlayer.new()
	add_child(ui_sound_player)
	
	# Load the UI click sound if available
	var sound_path = "res://asset_musik/sound_efect_touch.mp3"
	if ResourceLoader.exists(sound_path):
		var audio_stream = load(sound_path) as AudioStream
		ui_sound_player.stream = audio_stream
		ui_sound_player.volume_db = -5.0  # Slightly quieter for UI
	else:
		push_warning("SkinSelector: UI sound effect not found at: " + sound_path)


func _on_button_hover() -> void:
	"""
	Play a subtle sound when hovering over buttons (optional)
	This is a lighter version of the click sound
	"""
	# Play a quieter hover sound for better feedback
	if ui_sound_player and ui_sound_player.stream:
		var original_volume = ui_sound_player.volume_db
		ui_sound_player.volume_db = -15.0  # Much quieter for hover
		ui_sound_player.play()
		# Reset volume after a short delay
		await get_tree().create_timer(0.1).timeout
		if is_instance_valid(ui_sound_player):
			ui_sound_player.volume_db = original_volume


func _on_skin_selected(skin_id: String) -> void:
	"""
	Handle skin card selection
	Updates preview area and action button state
	
	Args:
		skin_id: The ID of the selected skin
	"""
	if not skin_manager:
		return
	
	# Update selected skin ID
	selected_skin_id = skin_id
	
	# Update visual selection state on all cards
	for card in skin_cards:
		if card.has_method("set_selected"):
			card.set_selected(card.skin_id == skin_id)
	
	# Update preview area
	update_preview(skin_id)
	
	# Update action button state
	_update_action_button()


func update_preview(skin_id: String) -> void:
	"""
	Update the preview area to show the selected skin's details
	with smooth animated transitions and error handling
	
	Args:
		skin_id: The ID of the skin to preview
	"""
	if not skin_manager:
		push_error("SkinSelector: Cannot update preview - SkinManager not available")
		return
	
	# Validate skin_id
	if skin_id.is_empty():
		push_error("SkinSelector: update_preview called with empty skin_id")
		return
	
	# Get skin data
	var skin_data = skin_manager.get_skin_data(skin_id)
	if skin_data.is_empty():
		push_error("SkinSelector: Cannot preview invalid skin ID: %s" % skin_id)
		return
	
	# Kill any ongoing preview animation
	if preview_tween:
		preview_tween.kill()
	
	# Create animation for preview transition
	preview_tween = create_tween()
	preview_tween.set_parallel(false)
	preview_tween.set_ease(Tween.EASE_IN_OUT)
	preview_tween.set_trans(Tween.TRANS_CUBIC)
	
	# Fade out current preview
	if preview_sprite and is_instance_valid(preview_sprite):
		preview_tween.tween_property(preview_sprite, "modulate:a", 0.0, 0.15)
	else:
		push_warning("SkinSelector: preview_sprite not available")
	
	# Update content after fade out
	preview_tween.tween_callback(func():
		# Update skin name with animation
		if skin_name_label and is_instance_valid(skin_name_label):
			skin_name_label.text = skin_data.get("name", "Unknown Skin")
			# Animate label
			skin_name_label.modulate.a = 0.0
			var label_tween = create_tween()
			label_tween.tween_property(skin_name_label, "modulate:a", 1.0, 0.2)
		else:
			push_warning("SkinSelector: skin_name_label not available")
		
		# Update preview sprite with placeholder fallback
		if preview_sprite and is_instance_valid(preview_sprite):
			var thumbnail_path = skin_data.get("thumbnail_path", "")
			
			if thumbnail_path.is_empty():
				push_warning("SkinSelector: Skin '%s' has no thumbnail_path" % skin_id)
				_set_preview_placeholder()
			elif not ResourceLoader.exists(thumbnail_path):
				push_warning("SkinSelector: Preview thumbnail not found at: %s for skin '%s'" % [thumbnail_path, skin_id])
				_set_preview_placeholder()
			else:
				var texture = load(thumbnail_path) as Texture2D
				if texture:
					preview_sprite.texture = texture
					preview_sprite.modulate = Color.WHITE  # Reset tint if it was a placeholder
				else:
					push_error("SkinSelector: Failed to load preview texture from: %s" % thumbnail_path)
					_set_preview_placeholder()
		
		# Update status label with color coding
		if skin_status_label and is_instance_valid(skin_status_label):
			var is_unlocked = skin_manager.is_skin_unlocked(skin_id)
			var is_equipped = (skin_id == skin_manager.get_current_skin_id())
			var cost = skin_data.get("cost", 0)
			
			if is_equipped:
				skin_status_label.text = "Currently Equipped"
				skin_status_label.modulate = Color(0.2, 0.8, 0.2, 0.0)  # Green (alpha 0 for fade-in)
			elif is_unlocked:
				skin_status_label.text = "Unlocked"
				skin_status_label.modulate = Color(0.2, 0.6, 1.0, 0.0)  # Blue
			else:
				var total_diamonds = skin_manager.get_total_diamonds()
				if total_diamonds >= cost:
					skin_status_label.text = "Locked - Cost: %d Diamonds" % cost
					skin_status_label.modulate = Color(0.8, 0.6, 0.2, 0.0)  # Gold
				else:
					var needed = cost - total_diamonds
					skin_status_label.text = "Locked - Need %d more diamonds" % needed
					skin_status_label.modulate = Color(0.9, 0.3, 0.2, 0.0)  # Red
			
			# Animate status label
			var status_tween = create_tween()
			status_tween.tween_property(skin_status_label, "modulate:a", 1.0, 0.2)
		else:
			push_warning("SkinSelector: skin_status_label not available")
	)
	
	# Fade in new preview
	if preview_sprite and is_instance_valid(preview_sprite):
		preview_tween.tween_property(preview_sprite, "modulate:a", 1.0, 0.2)


## Set placeholder for preview sprite when thumbnail is missing
func _set_preview_placeholder() -> void:
	"""Display a placeholder in the preview area when thumbnail is missing"""
	if not preview_sprite or not is_instance_valid(preview_sprite):
		return
	
	# Try to use default skin thumbnail as fallback
	const DEFAULT_THUMBNAIL = "res://asset/asset_nara_act/ch_stand.png"
	
	if ResourceLoader.exists(DEFAULT_THUMBNAIL):
		var placeholder = load(DEFAULT_THUMBNAIL) as Texture2D
		if placeholder:
			preview_sprite.texture = placeholder
			preview_sprite.modulate = Color(0.7, 0.7, 0.7, 1.0)  # Tinted to show it's placeholder
			return
	
	# If no fallback available, clear texture
	preview_sprite.texture = null
	preview_sprite.modulate = Color(0.5, 0.5, 0.5, 1.0)


func update_diamond_display() -> void:
	"""
	Update the diamond count display to show current diamond total
	with smooth animation
	"""
	if not skin_manager:
		return
	
	if diamond_count_label:
		var total_diamonds = skin_manager.get_total_diamonds()
		var new_text = str(total_diamonds)
		
		# Only animate if the value actually changed
		if diamond_count_label.text != new_text:
			# Animate the diamond count change
			var diamond_tween = create_tween()
			diamond_tween.set_ease(Tween.EASE_OUT)
			diamond_tween.set_trans(Tween.TRANS_ELASTIC)
			
			# Scale up and down for emphasis
			diamond_tween.tween_property(diamond_count_label, "scale", Vector2(1.3, 1.3), 0.2)
			diamond_tween.tween_callback(func(): diamond_count_label.text = new_text)
			diamond_tween.tween_property(diamond_count_label, "scale", Vector2.ONE, 0.3)
		else:
			diamond_count_label.text = new_text


func _play_ui_sound() -> void:
	"""
	Play UI click sound effect
	"""
	if ui_sound_player and ui_sound_player.stream:
		ui_sound_player.play()


func _animate_success_feedback() -> void:
	"""
	Create a visual feedback animation for successful actions
	Animates the preview sprite with a pleasant bounce
	"""
	if not preview_sprite:
		return
	
	var success_tween = create_tween()
	success_tween.set_ease(Tween.EASE_OUT)
	success_tween.set_trans(Tween.TRANS_ELASTIC)
	
	# Bounce animation
	success_tween.tween_property(preview_sprite, "scale", Vector2(1.15, 1.15), 0.3)
	success_tween.tween_property(preview_sprite, "scale", Vector2.ONE, 0.4)
	
	# Also animate the action button for extra feedback
	if action_button:
		var button_tween = create_tween()
		button_tween.set_parallel(true)
		button_tween.tween_property(action_button, "modulate", Color(0.5, 1.0, 0.5, 1.0), 0.2)
		button_tween.chain().tween_property(action_button, "modulate", Color.WHITE, 0.3)
	
	# Add a subtle flash to the preview for extra visual appeal
	if preview_sprite:
		var flash_tween = create_tween()
		flash_tween.tween_property(preview_sprite, "modulate", Color(1.2, 1.2, 1.0, 1.0), 0.15)
		flash_tween.tween_property(preview_sprite, "modulate", Color.WHITE, 0.25)


func _animate_button_press(button: Control) -> void:
	"""
	Create a press animation for any button
	Provides tactile visual feedback
	
	Args:
		button: The button control to animate
	"""
	if not button or not is_instance_valid(button):
		return
	
	var press_tween = create_tween()
	press_tween.set_ease(Tween.EASE_OUT)
	press_tween.set_trans(Tween.TRANS_CUBIC)
	
	# Quick press down and release animation
	press_tween.tween_property(button, "scale", Vector2(0.95, 0.95), 0.1)
	press_tween.tween_property(button, "scale", Vector2.ONE, 0.15)


func _update_action_button() -> void:
	"""
	Update the action button based on selected skin state
	Changes text, enabled state, and behavior
	"""
	if not action_button or selected_skin_id.is_empty():
		return
	
	if not skin_manager:
		action_button.text = "Error"
		action_button.disabled = true
		return
	
	var is_unlocked = skin_manager.is_skin_unlocked(selected_skin_id)
	var is_equipped = (selected_skin_id == skin_manager.get_current_skin_id())
	var can_afford = skin_manager.can_afford_skin(selected_skin_id)
	
	if is_equipped:
		# Currently equipped skin
		action_button.text = "Equipped"
		action_button.disabled = true
	elif is_unlocked:
		# Unlocked but not equipped
		action_button.text = "Equip"
		action_button.disabled = false
	else:
		# Locked skin
		if can_afford:
			action_button.text = "Purchase"
			action_button.disabled = false
		else:
			action_button.text = "Insufficient Diamonds"
			action_button.disabled = true


func _on_action_button_pressed() -> void:
	"""
	Handle action button press (either Equip or Purchase)
	Includes debouncing to prevent rapid double-clicks
	"""
	# Debouncing: prevent rapid button clicking
	if is_processing_action:
		push_warning("SkinSelector: Action already in progress, ignoring click (debounce)")
		return
	
	# Validate preconditions
	if selected_skin_id.is_empty():
		push_error("SkinSelector: Action button pressed with no skin selected")
		return
	
	if not skin_manager:
		push_error("SkinSelector: Cannot process action - SkinManager not available")
		_show_message("Error", "System error. Please restart the game.")
		return
	
	# Set processing flag to prevent double-clicks
	is_processing_action = true
	
	# Disable button during processing
	if action_button:
		action_button.disabled = true
	
	# Play click sound
	_play_ui_sound()
	
	# Add button press animation for visual feedback
	_animate_button_press(action_button)
	
	var is_unlocked = skin_manager.is_skin_unlocked(selected_skin_id)
	
	if is_unlocked:
		# Equip the skin
		_on_equip_pressed()
	else:
		# Purchase the skin (show confirmation first)
		_on_purchase_pressed()
	
	# Re-enable button after cooldown
	await get_tree().create_timer(ACTION_COOLDOWN_MS / 1000.0).timeout
	
	# Clear processing flag
	is_processing_action = false
	
	# Re-enable button (unless it should be disabled for other reasons)
	_update_action_button()


func _on_equip_pressed() -> void:
	"""
	Handle equip action for an unlocked skin with error handling
	"""
	if selected_skin_id.is_empty():
		push_error("SkinSelector: Equip pressed with no skin selected")
		return
	
	if not skin_manager:
		push_error("SkinSelector: Cannot equip - SkinManager not available")
		_show_message("Error", "System error. Please try again.")
		return
	
	# Verify skin is actually unlocked
	if not skin_manager.is_skin_unlocked(selected_skin_id):
		push_error("SkinSelector: Attempted to equip locked skin: %s" % selected_skin_id)
		_show_message("Error", "This skin is locked. Please unlock it first.")
		return
	
	# Attempt to equip the skin
	var success = skin_manager.set_current_skin(selected_skin_id)
	
	if success:
		# Update all cards to reflect new equipped state
		_refresh_all_cards()
		
		# Update preview and button
		update_preview(selected_skin_id)
		_update_action_button()
		
		# Animate success feedback
		_animate_success_feedback()
		
		# Show success message
		var skin_data = skin_manager.get_skin_data(selected_skin_id)
		var skin_name = skin_data.get("name", "Skin")
		_show_message("Success", "%s equipped successfully!" % skin_name)
		
		print("SkinSelector: Successfully equipped skin '%s'" % selected_skin_id)
	else:
		# Show error message
		push_error("SkinSelector: Failed to equip skin '%s'" % selected_skin_id)
		_show_message("Error", "Failed to equip skin. Please try again.")


func _on_purchase_pressed() -> void:
	"""
	Handle purchase action for a locked skin
	Shows confirmation dialog before proceeding with error handling
	"""
	if selected_skin_id.is_empty():
		push_error("SkinSelector: Purchase pressed with no skin selected")
		return
	
	if not skin_manager:
		push_error("SkinSelector: Cannot purchase - SkinManager not available")
		_show_message("Error", "System error. Please try again.")
		return
	
	# Verify skin is actually locked
	if skin_manager.is_skin_unlocked(selected_skin_id):
		push_warning("SkinSelector: Attempted to purchase already unlocked skin: %s" % selected_skin_id)
		_show_message("Info", "This skin is already unlocked!")
		return
	
	# Verify player can afford the skin
	if not skin_manager.can_afford_skin(selected_skin_id):
		var affordability_check = skin_manager.get_skin_data(selected_skin_id)
		var cost = affordability_check.get("cost", 0)
		var total_diamonds = skin_manager.get_total_diamonds()
		var needed = cost - total_diamonds
		
		push_warning("SkinSelector: Insufficient diamonds for skin '%s'. Need %d more" % [selected_skin_id, needed])
		_show_message("Insufficient Diamonds", "You need %d more diamonds to unlock this skin!" % needed)
		return
	
	# Get skin data for confirmation message
	var skin_data = skin_manager.get_skin_data(selected_skin_id)
	
	# Validate skin data
	if skin_data.is_empty():
		push_error("SkinSelector: Failed to get skin data for '%s'" % selected_skin_id)
		_show_message("Error", "Invalid skin. Please try another.")
		return
	
	var skin_name = skin_data.get("name", "Unknown Skin")
	var purchase_cost = skin_data.get("cost", 0)
	
	# Update confirmation dialog
	if confirmation_dialog:
		confirmation_dialog.dialog_text = "Do you want to purchase %s for %d diamonds?" % [skin_name, purchase_cost]
		confirmation_dialog.popup_centered()
	else:
		push_error("SkinSelector: Confirmation dialog not available")
		_show_message("Error", "UI error. Please restart the game.")


func _on_purchase_confirmed() -> void:
	"""
	Handle confirmed purchase action with comprehensive error handling
	"""
	if selected_skin_id.is_empty():
		push_error("SkinSelector: Purchase confirmed with no skin selected")
		return
	
	if not skin_manager:
		push_error("SkinSelector: Cannot complete purchase - SkinManager not available")
		_show_message("Error", "System error. Please restart the game.")
		return
	
	# Double-check affordability (user might have spent diamonds elsewhere)
	if not skin_manager.can_afford_skin(selected_skin_id):
		var skin_data = skin_manager.get_skin_data(selected_skin_id)
		var cost = skin_data.get("cost", 0)
		var total_diamonds = skin_manager.get_total_diamonds()
		var needed = cost - total_diamonds
		
		push_warning("SkinSelector: Insufficient diamonds at purchase confirmation for '%s'" % selected_skin_id)
		_show_message("Insufficient Diamonds", "You need %d more diamonds to unlock this skin!" % needed)
		return
	
	# Check if skin is already unlocked (race condition protection)
	if skin_manager.is_skin_unlocked(selected_skin_id):
		push_warning("SkinSelector: Skin '%s' already unlocked at purchase confirmation" % selected_skin_id)
		_show_message("Info", "This skin is already unlocked!")
		_refresh_all_cards()
		_update_action_button()
		return
	
	# Attempt to unlock the skin
	var success = skin_manager.unlock_skin(selected_skin_id)
	
	if success:
		print("SkinSelector: Successfully purchased skin '%s'" % selected_skin_id)
		
		# Animate success feedback
		_animate_success_feedback()
		
		# Update diamond display
		update_diamond_display()
		
		# Update all cards to reflect new unlocked state
		_refresh_all_cards()
		
		# Update preview and button
		update_preview(selected_skin_id)
		_update_action_button()
		
		# Show success message
		var skin_data = skin_manager.get_skin_data(selected_skin_id)
		var skin_name = skin_data.get("name", "Skin")
		_show_message("Success", "%s unlocked successfully!" % skin_name)
	else:
		# Show error message with more details
		push_error("SkinSelector: Failed to unlock skin '%s'" % selected_skin_id)
		_show_message("Error", "Failed to unlock skin. Your diamonds were not deducted. Please try again.")


func _refresh_all_cards() -> void:
	"""
	Refresh all skin cards to reflect current state (unlocked/equipped status)
	with error handling
	"""
	if not skin_manager:
		push_error("SkinSelector: Cannot refresh cards - SkinManager not available")
		return
	
	var current_skin_id = skin_manager.get_current_skin_id()
	var refreshed_count = 0
	
	for card in skin_cards:
		if not is_instance_valid(card):
			push_warning("SkinSelector: Skipping invalid card during refresh")
			continue
		
		if not card.has_method("setup"):
			push_warning("SkinSelector: Card missing 'setup' method")
			continue
		
		var card_skin_id = card.skin_id
		if card_skin_id.is_empty():
			push_warning("SkinSelector: Card has empty skin_id")
			continue
		
		var skin_data = skin_manager.get_skin_data(card_skin_id)
		if skin_data.is_empty():
			push_warning("SkinSelector: Failed to get skin data for '%s'" % card_skin_id)
			continue
		
		var is_unlocked = skin_manager.is_skin_unlocked(card_skin_id)
		var is_equipped = (card_skin_id == current_skin_id)
		
		# Re-setup the card with updated state
		card.setup(skin_data, is_unlocked, is_equipped)
		
		# Maintain selection state
		if card.has_method("set_selected"):
			card.set_selected(card_skin_id == selected_skin_id)
		
		refreshed_count += 1
	
	print("SkinSelector: Refreshed %d skin cards" % refreshed_count)


func _show_message(title: String, text: String) -> void:
	"""
	Display a message dialog to the user
	
	Args:
		title: Dialog window title
		text: Message text to display
	"""
	if message_dialog:
		message_dialog.title = title
		message_dialog.dialog_text = text
		message_dialog.popup_centered()


func _on_back_pressed() -> void:
	"""
	Handle back button press - return to main menu
	Properly cleans up resources before navigation
	"""
	# Play click sound
	_play_ui_sound()
	
	# Add button press animation
	_animate_button_press(back_button)
	
	# Wait for animation to complete before transitioning
	await get_tree().create_timer(0.2).timeout
	
	# Clean up resources before leaving
	_cleanup_resources()
	
	# Navigate back to main menu
	get_tree().change_scene_to_file("res://scene/MainMenu.tscn")


func _cleanup_resources() -> void:
	"""
	Clean up dynamically created resources to prevent memory leaks
	Called when exiting the scene
	"""
	# Disconnect signals from skin cards before freeing them
	for card in skin_cards:
		if card and is_instance_valid(card):
			# Disconnect the skin_selected signal if connected
			if card.skin_selected.is_connected(_on_skin_selected):
				card.skin_selected.disconnect(_on_skin_selected)
			
			# Free the card node (this will also free its children and resources)
			card.queue_free()
	
	# Clear the skin cards array
	skin_cards.clear()
	
	# Clear the preview texture to free the resource
	if preview_sprite and preview_sprite.texture:
		preview_sprite.texture = null
	
	print("SkinSelector: Resources cleaned up successfully")


func _exit_tree() -> void:
	"""
	Called when the node is about to be removed from the scene tree
	Ensures cleanup happens even if scene is changed without using back button
	"""
	_cleanup_resources()


func _on_diamond_store_pressed() -> void:
	print("DiamondStoreButton pressed")
	if has_node("DiamondStore"):
		return

	_play_ui_sound()
	_animate_button_press(diamond_store_button)

	var store_scene: PackedScene = diamond_store_scene
	if store_scene == null:
		if not ResourceLoader.exists(DIAMOND_STORE_PATH):
			push_error("Assign Diamond Store Scene in SkinSelector Inspector. Scene not found: " + DIAMOND_STORE_PATH)
			return
		store_scene = load(DIAMOND_STORE_PATH) as PackedScene
	if store_scene == null:
		push_error("Failed to load Diamond Store scene")
		return

	var instance: Node = store_scene.instantiate()
	if not instance is Control:
		instance.free()
		push_error("DiamondStore root must be a Control node")
		return

	var diamond_store: Control = instance as Control
	diamond_store.name = "DiamondStore"
	add_child(diamond_store)
	diamond_store.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	diamond_store.show()
	print("Diamond Store opened")
