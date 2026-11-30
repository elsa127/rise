# Test script for SkinCardUI component
extends Control

func _ready() -> void:
	# Wait for scene to be fully loaded
	await get_tree().process_frame
	
	# Get references to the three card instances
	var cards = $HBoxContainer.get_children()
	
	if cards.size() >= 3:
		# Card 1: Default skin (unlocked, equipped)
		cards[0].setup({
			"id": "default",
			"name": "Default Nara",
			"cost": 0,
			"thumbnail_path": "res://asset/asset_nara_act/ch_stand.png"
		}, true, true)
		
		# Card 2: Fire skin (unlocked, not equipped)
		cards[1].setup({
			"id": "fire",
			"name": "Fire Nara",
			"cost": 100,
			"thumbnail_path": "res://asset/asset_nara/flame_nara.png"
		}, true, false)
		
		# Card 3: Ice skin (locked)
		cards[2].setup({
			"id": "ice",
			"name": "Ice Nara",
			"cost": 100,
			"thumbnail_path": "res://asset/asset_nara/ocean_nara.png"
		}, false, false)
		
		# Connect signals to test interaction
		for card in cards:
			card.skin_selected.connect(_on_skin_selected)

func _on_skin_selected(skin_id: String) -> void:
	print("Skin selected: ", skin_id)
