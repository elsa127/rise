# SkinManager Autoload
# Centralized management of all skin-related data, state, and business logic
extends Node

# Skin definitions with complete metadata for all 6 available skins
var skins: Array[Dictionary] = [
	{
		"id": "default",
		"name": "Default Nara",
		"cost": 0,
		"thumbnail_path": "res://asset/asset_nara_act/ch_stand.png",
		"animation_paths": {
			"idle": ["res://asset/asset_nara_act/ch_stand.png"],
			"walk": [
				"res://asset/asset_nara_act/ch_walk1.png",
				"res://asset/asset_nara_act/ch_walk2.png"
			],
			"run": [
				"res://asset/asset_nara_act/ch_run1.png",
				"res://asset/asset_nara_act/ch_run2.png"
			],
			"jump": ["res://asset/asset_nara_act/ch_jump2.png"],
			"crouch": ["res://asset/asset_nara_act/ch_stand.png"]  # Fallback to idle
		}
	},
	{
		"id": "fire",
		"name": "Fire Nara",
		"cost": 100,
		"thumbnail_path": "res://asset/asset_nara/flame_nara.png",
		"animation_paths": {
			"idle": ["res://asset/asset_nara_skins/fire/idle.png"],
			"walk": [
				"res://asset/asset_nara_skins/fire/walk_1.png",
				"res://asset/asset_nara_skins/fire/walk_2.png"
			],
			"run": [
				"res://asset/asset_nara_skins/fire/run_1.png",
				"res://asset/asset_nara_skins/fire/run_2.png"
			],
			"jump": ["res://asset/asset_nara_skins/fire/jump.png"],
			"crouch": ["res://asset/asset_nara_skins/fire/crouch.png"]
		}
	},
	{
		"id": "dark",
		"name": "Dark Nara",
		"cost": 100,
		"thumbnail_path": "res://asset/asset_nara/night_nara.png",
		"animation_paths": {
			"idle": ["res://asset/asset_nara_skins/dark/idle.png"],
			"walk": [
				"res://asset/asset_nara_skins/dark/walk_1.png",
				"res://asset/asset_nara_skins/dark/walk_2.png"
			],
			"run": [
				"res://asset/asset_nara_skins/dark/run_1.png",
				"res://asset/asset_nara_skins/dark/run_2.png"
			],
			"jump": ["res://asset/asset_nara_skins/dark/jump.png"],
			"crouch": ["res://asset/asset_nara_skins/dark/crouch.png"]
		}
	},
	{
		"id": "ice",
		"name": "Ice Nara",
		"cost": 100,
		"thumbnail_path": "res://asset/asset_nara/ocean_nara.png",
		"animation_paths": {
			"idle": ["res://asset/asset_nara_skins/ice/idle.png"],
			"walk": [
				"res://asset/asset_nara_skins/ice/walk_1.png",
				"res://asset/asset_nara_skins/ice/walk_2.png"
			],
			"run": [
				"res://asset/asset_nara_skins/ice/run_1.png",
				"res://asset/asset_nara_skins/ice/run_2.png"
			],
			"jump": ["res://asset/asset_nara_skins/ice/jump.png"],
			"crouch": ["res://asset/asset_nara_skins/ice/crouch.png"]
		}
	},
	{
		"id": "earth",
		"name": "Earth Nara",
		"cost": 100,
		"thumbnail_path": "res://asset/asset_nara/golden_explorer.png",
		"animation_paths": {
			"idle": ["res://asset/asset_nara_skins/earth/idle.png"],
			"walk": [
				"res://asset/asset_nara_skins/earth/walk_1.png",
				"res://asset/asset_nara_skins/earth/walk_2.png"
			],
			"run": [
				"res://asset/asset_nara_skins/earth/run_1.png",
				"res://asset/asset_nara_skins/earth/run_2.png"
			],
			"jump": ["res://asset/asset_nara_skins/earth/jump.png"],
			"crouch": ["res://asset/asset_nara_skins/earth/crouch.png"]
		}
	},
	{
		"id": "flower",
		"name": "Flower Nara",
		"cost": 100,
		"thumbnail_path": "res://asset/asset_nara/sakura_nara.png",
		"animation_paths": {
			"idle": ["res://asset/asset_nara_skins/flower/idle.png"],
			"walk": [
				"res://asset/asset_nara_skins/flower/walk_1.png",
				"res://asset/asset_nara_skins/flower/walk_2.png"
			],
			"run": [
				"res://asset/asset_nara_skins/flower/run_1.png",
				"res://asset/asset_nara_skins/flower/run_2.png"
			],
			"jump": ["res://asset/asset_nara_skins/flower/jump.png"],
			"crouch": ["res://asset/asset_nara_skins/flower/crouch.png"]
		}
	}
]

# Reference to GameProgress autoload for persistence
@onready var game_progress: Node = null


func _ready() -> void:
	# Get reference to GameProgress autoload
	if has_node("/root/GameProgress"):
		game_progress = get_node("/root/GameProgress")
	else:
		push_error("SkinManager: GameProgress autoload not found!")


## Get the currently equipped skin ID
## Returns the skin ID string (e.g., "default", "fire")
func get_current_skin_id() -> String:
	if game_progress and "current_skin_id" in game_progress:
		return game_progress.current_skin_id
	return "default"  # Fallback to default skin


## Set the equipped skin and persist to GameProgress
## Parameters:
##   skin_id: The ID of the skin to equip
## Returns: true if equip succeeded, false if failed (invalid ID, locked skin, or no GameProgress)
func set_current_skin(skin_id: String) -> bool:
	# Validate that GameProgress is available
	if not game_progress:
		push_error("SkinManager: Cannot equip skin - GameProgress not available")
		return false
	
	# Validate that the skin exists
	var skin_data = get_skin_data(skin_id)
	if skin_data.is_empty():
		push_error("SkinManager: Cannot equip invalid skin ID: %s" % skin_id)
		return false
	
	# Validate that the skin is unlocked
	if not is_skin_unlocked(skin_id):
		push_error("SkinManager: Cannot equip locked skin: %s" % skin_id)
		return false
	
	# Set current skin in GameProgress
	game_progress.current_skin_id = skin_id
	
	# Persist the change
	game_progress.save_game()
	
	print("SkinManager: Successfully equipped skin '%s'" % skin_id)
	return true


## Check if a skin is unlocked
## Parameters:
##   skin_id: The ID of the skin to check
## Returns: true if the skin is unlocked, false otherwise
func is_skin_unlocked(skin_id: String) -> bool:
	if game_progress and "unlocked_skins" in game_progress:
		return skin_id in game_progress.unlocked_skins
	# Default skin is always unlocked
	return skin_id == "default"


## Unlock a skin by spending diamonds with atomic transaction handling
## Parameters:
##   skin_id: The ID of the skin to unlock
## Returns: true if unlock succeeded, false if failed (insufficient funds or already unlocked)
func unlock_skin(skin_id: String) -> bool:
	# Pre-condition validations (fast fail before any state changes)
	if not game_progress:
		push_error("SkinManager: GameProgress not available")
		return false
	
	# Validate skin exists
	var skin_data = get_skin_data(skin_id)
	if skin_data.is_empty():
		push_error("SkinManager: Cannot unlock invalid skin ID: %s" % skin_id)
		return false
	
	# Check if already unlocked
	if is_skin_unlocked(skin_id):
		push_warning("SkinManager: Skin %s is already unlocked" % skin_id)
		return false
	
	# Check affordability
	if not can_afford_skin(skin_id):
		push_warning("SkinManager: Insufficient diamonds to unlock skin: %s" % skin_id)
		return false
	
	# ATOMIC TRANSACTION: Both diamond deduction and skin unlock must succeed together
	# Save current state for potential rollback
	var original_level_diamonds = game_progress.level_diamonds.duplicate()
	var original_unlocked_skins = game_progress.unlocked_skins.duplicate()
	
	var cost = skin_data.get("cost", 0)
	
	# Step 1: Attempt to spend diamonds
	var spend_success = game_progress.spend_diamonds(cost)
	if not spend_success:
		# Transaction failed at diamond deduction - nothing to rollback
		push_error("SkinManager: Diamond deduction failed for skin: %s" % skin_id)
		return false
	
	# Step 2: Add skin to unlocked list
	if not game_progress.unlocked_skins.has(skin_id):
		game_progress.unlocked_skins.append(skin_id)
	
	# Step 3: Verify the transaction completed correctly
	var verification_passed = true
	
	# Verify skin was added
	if not (skin_id in game_progress.unlocked_skins):
		push_error("SkinManager: Failed to add skin to unlocked list")
		verification_passed = false
	
	# Verify diamonds were deducted correctly
	var expected_diamonds = 0
	for level in original_level_diamonds:
		expected_diamonds += original_level_diamonds[level]
	expected_diamonds -= cost
	
	var actual_diamonds = game_progress.get_total_diamonds()
	if actual_diamonds != expected_diamonds:
		push_error("SkinManager: Diamond count mismatch after unlock")
		verification_passed = false
	
	# If verification failed, rollback the transaction
	if not verification_passed:
		push_error("SkinManager: Transaction verification failed, rolling back")
		game_progress.level_diamonds = original_level_diamonds
		game_progress.unlocked_skins = original_unlocked_skins
		return false
	
	# Step 4: Persist the changes (both diamond deduction and skin unlock)
	game_progress.save_game()
	
	print("SkinManager: Successfully unlocked skin '%s' for %d diamonds" % [skin_id, cost])
	return true


## Get skin data by ID with comprehensive error handling
## Parameters:
##   skin_id: The ID of the skin to retrieve
## Returns: Dictionary containing skin data, or default skin data if not found
func get_skin_data(skin_id: String) -> Dictionary:
	# Validate input
	if skin_id.is_empty():
		push_error("SkinManager: get_skin_data called with empty skin_id")
		return _get_default_skin_data()
	
	# Search for requested skin
	for skin in skins:
		if skin.get("id", "") == skin_id:
			# Validate skin data structure before returning
			if _validate_skin_data(skin):
				return skin
			else:
				push_error("SkinManager: Skin '%s' has invalid data structure" % skin_id)
				return _get_default_skin_data()
	
	# Skin not found, log error and return default skin as fallback
	if skin_id != "default":
		push_error("SkinManager: Skin ID '%s' not found in skin definitions, returning default skin" % skin_id)
	
	return _get_default_skin_data()


## Get default skin data with error handling
func _get_default_skin_data() -> Dictionary:
	# Search for default skin
	for skin in skins:
		if skin.get("id", "") == "default":
			return skin
	
	# Critical error - default skin not found (shouldn't happen)
	push_error("SkinManager: CRITICAL - default skin not found in skin definitions!")
	
	# Return minimal valid structure to prevent crashes
	return {
		"id": "default",
		"name": "Default Nara",
		"cost": 0,
		"thumbnail_path": "",
		"animation_paths": {}
	}


## Validate skin data dictionary structure
func _validate_skin_data(skin_data: Dictionary) -> bool:
	# Check required fields
	if not skin_data.has("id") or not skin_data["id"] is String:
		push_error("SkinManager: Skin data missing or invalid 'id' field")
		return false
	
	if not skin_data.has("name") or not skin_data["name"] is String:
		push_warning("SkinManager: Skin '%s' missing or invalid 'name' field" % skin_data.get("id", "unknown"))
		return false
	
	if not skin_data.has("cost") or not skin_data["cost"] is int:
		push_warning("SkinManager: Skin '%s' missing or invalid 'cost' field" % skin_data.get("id", "unknown"))
		return false
	
	if not skin_data.has("thumbnail_path") or not skin_data["thumbnail_path"] is String:
		push_warning("SkinManager: Skin '%s' missing or invalid 'thumbnail_path' field" % skin_data.get("id", "unknown"))
		return false
	
	if not skin_data.has("animation_paths") or not skin_data["animation_paths"] is Dictionary:
		push_error("SkinManager: Skin '%s' missing or invalid 'animation_paths' field" % skin_data.get("id", "unknown"))
		return false
	
	return true


## Get all available skins
## Returns: Array of all skin dictionaries
func get_all_skins() -> Array[Dictionary]:
	return skins


## Get animation paths for the currently equipped skin
## Returns: Dictionary mapping animation names to arrays of texture paths
## If current skin is invalid or missing animations, returns default skin animations
func get_current_skin_animations() -> Dictionary:
	var current_id = get_current_skin_id()
	var skin_data = get_skin_data(current_id)
	var animation_paths = skin_data.get("animation_paths", {})
	
	# Validate that animation paths exist and are not empty
	if animation_paths.is_empty():
		push_error("SkinManager: No animation paths found for skin '%s', falling back to default" % current_id)
		
		# If this isn't already the default skin, try to get default animations
		if current_id != "default":
			var default_data = get_skin_data("default")
			animation_paths = default_data.get("animation_paths", {})
			
			if not animation_paths.is_empty():
				push_warning("SkinManager: Using default skin animations as fallback")
			else:
				push_error("SkinManager: Critical error - even default skin has no animations!")
	
	return animation_paths


## Check if player can afford a skin
## Parameters:
##   skin_id: The ID of the skin to check
## Returns: true if player has enough diamonds, false otherwise
func can_afford_skin(skin_id: String) -> bool:
	var skin_data = get_skin_data(skin_id)
	if skin_data.is_empty():
		return false
	
	var cost = skin_data.get("cost", 0)
	var total_diamonds = get_total_diamonds()
	return total_diamonds >= cost


## Get total diamonds available
## Returns: Total diamond count across all levels
func get_total_diamonds() -> int:
	if game_progress:
		return game_progress.get_total_diamonds()
	return 0
