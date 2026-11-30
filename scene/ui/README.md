# SkinCardUI Component

## Overview
SkinCardUI is a reusable UI component for displaying individual skin cards in the skin selector grid. Each card shows a skin's thumbnail, name, cost, lock status, and equipped badge.

## Files Created
- `scene/ui/skin_card_ui.tscn` - The scene file defining the UI layout
- `script/ui/skin_card_ui.gd` - The script handling card behavior and state
- `scene/ui/skin_card_test.tscn` - Test scene for verifying the component
- `script/ui/skin_card_test.gd` - Test script demonstrating card usage

## Features

### Visual Elements
1. **Thumbnail Image** - Displays the skin's preview image (180x180px)
2. **Lock Icon Overlay** - Shows a lock icon for locked skins (centered on thumbnail)
3. **Equipped Badge** - Shows a star badge for the currently equipped skin (top-right corner)
4. **Skin Name Label** - Displays the skin name (18pt font)
5. **Cost Label** - Shows "X Diamonds" for locked skins (14pt font, golden color)

### Visual States
1. **Normal State** - Light beige background with subtle border
2. **Hover State** - Brighter background with golden border (4px)
3. **Selected State** - Highlighted background with thick golden border (5px)

### Interactive Features
- Emits `skin_selected(skin_id: String)` signal when clicked
- Visual hover feedback (highlights on mouse over)
- Selection indicator (distinct border style)
- Supports both locked and unlocked states
- Displays equipped status

## Usage

### Basic Setup
```gdscript
# Get a reference to the card
var card = preload("res://scene/ui/skin_card_ui.tscn").instantiate()

# Setup the card with skin data
card.setup({
    "id": "fire",
    "name": "Fire Nara",
    "cost": 100,
    "thumbnail_path": "res://asset/asset_nara/flame_nara.png"
}, true, false)  # unlocked=true, equipped=false

# Connect to the selection signal
card.skin_selected.connect(_on_skin_selected)

# Add to scene
add_child(card)
```

### Updating Card State
```gdscript
# Update visual state after unlocking
card.is_unlocked = true
card.update_visual_state()

# Update visual state after equipping
card.is_equipped = true
card.update_visual_state()

# Update selection state
card.set_selected(true)
```

### Signal Handling
```gdscript
func _on_skin_selected(skin_id: String) -> void:
    print("Player selected skin: ", skin_id)
    # Update preview, show action buttons, etc.
```

## Component Structure

```
SkinCardUI (PanelContainer)
├── VBoxContainer
│   ├── ThumbnailContainer (CenterContainer)
│   │   ├── Thumbnail (TextureRect)
│   │   └── OverlayContainer (Control)
│   │       ├── LockIcon (TextureRect)
│   │       └── EquippedBadge (TextureRect)
│   └── InfoContainer (VBoxContainer)
│       ├── SkinName (Label)
│       └── CostLabel (Label)
```

## Testing

To test the component, open `scene/ui/skin_card_test.tscn` in Godot. This scene displays three cards:
1. Default Nara (unlocked, equipped)
2. Fire Nara (unlocked, not equipped)
3. Ice Nara (locked)

Click on the cards to see the selection signal output in the console.

## Requirements Satisfied

This component satisfies the following requirements from the spec:

### Requirement 6.1 (Visual Feedback Requirements)
- ✅ Lock icon overlay displayed for locked skins (15.1)
- ✅ Equipped badge displayed for equipped skin (15.2)
- ✅ Visual feedback on hover (highlight/outline) (15.3)
- ✅ Selection indicator displayed when selected (15.4)

### Requirement 6.2 (Skin Selector UI)
- ✅ Displays skin thumbnail image (5.1 partial)
- ✅ Displays skin name (5.4 partial)
- ✅ Shows lock icon for locked skins (5.5 partial)
- ✅ Shows "Equipped" badge for equipped skin (5.7 partial)
- ✅ Shows cost label for locked skins (5.5 partial)

### Requirement 6.3 (Component Design)
- ✅ Reusable component that can be instantiated by SkinSelector
- ✅ Emits signals for parent communication
- ✅ Maintains its own visual state
- ✅ Matches existing UI visual style (beige/golden theme)

## Design Decisions

### Visual Style
The card uses a beige/golden color scheme matching the existing game UI (from LevelCompleteUI):
- Normal: `Color(0.98, 0.94, 0.85)` with `Color(0.97, 0.88, 0.68)` border
- Hover: `Color(1.0, 0.96, 0.88)` with `Color(1.0, 0.85, 0.4)` border
- Selected: `Color(1.0, 0.98, 0.92)` with `Color(1.0, 0.75, 0.2)` border

### Size
- Card minimum size: 200x280px
- Thumbnail size: 180x180px
- Suitable for a 3-column grid layout (as per requirements)

### Overlay System
Lock icon and equipped badge are overlaid on the thumbnail using a separate Control node with `mouse_filter = 2` (ignore) to prevent interfering with card clicks.

### Signal-Based Communication
The component uses signals rather than direct parent references, making it more flexible and reusable.

## Future Enhancements
- Add animation transitions for state changes
- Add sound effect on click (when audio system is ready)
- Support for disabled state (if needed)
- Tooltip on hover showing full skin description (if needed)

## Integration Notes

When integrating with SkinSelector:
1. Create cards dynamically in a GridContainer (3 columns)
2. Call `setup()` for each skin from SkinManager
3. Connect `skin_selected` signal to update the preview area
4. Use `set_selected()` to highlight the currently selected card
5. Call `update_visual_state()` after purchase/equip operations
