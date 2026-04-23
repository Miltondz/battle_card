extends Control

@onready var loot_label: Label = $LootLabel
@onready var loot_container: HBoxContainer = $LootContainer

func _ready() -> void:
	var loot_manager = LootManager
	if loot_manager:
		loot_manager.loot_added.connect(_on_loot_added)
		loot_manager.loot_removed.connect(_on_loot_removed)
		loot_manager.loot_cleared.connect(_on_loot_cleared)
		_update_display()

func _on_loot_added(card_data) -> void:
	_update_display()
	_add_loot_icon(card_data)

func _on_loot_removed(card_data) -> void:
	_update_display()
	# Note: We're not removing specific icons for simplicity, just refreshing
	_refresh_all_loot_icons()

func _on_loot_cleared() -> void:
	_update_display()
	_clear_loot_container()

func _update_display() -> void:
	var loot_manager = LootManager
	if loot_manager and loot_label:
		loot_label.text = "Loot: %d items" % loot_manager.get_loot_count()

func _add_loot_icon(card_data) -> void:
	# Create a small card icon to represent the loot item
	var card_scene = preload("res://scenes/Card.tscn")
	var card_instance = card_scene.instantiate()
	card_instance.card_data = card_data
	card_instance.is_face_up = true
	card_instance.custom_minimum_size = Vector2(60, 90)  # Smaller size for loot display
	card_instance.mouse_filter = Control.MOUSE_FILTER_IGNORE  # Prevent interaction
	loot_container.add_child(card_instance)

func _clear_loot_container() -> void:
	for child in loot_container.get_children():
		child.queue_free()

func _refresh_all_loot_icons() -> void:
	_clear_loot_container()
	var loot_manager = LootManager
	if loot_manager:
		var loot_items = loot_manager.get_loot_items()
		for card_data in loot_items:
			_add_loot_icon(card_data)
