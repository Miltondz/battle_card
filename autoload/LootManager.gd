extends Node

# Loot Manager - handles card drops and loot management
# Autoload this in Project Settings -> AutoLoad as "LootManager"

signal loot_added(card_data)
signal loot_removed(card_data)
signal loot_cleared()

# Configuration
@export var drop_chance: float = 0.3  # 30% chance to drop loot when a card is played
@export var max_loot_slots: int = 10  # Maximum number of loot items to store

# Internal state
var _loot_items: Array[CardData] = []

func _ready() -> void:
	pass

func add_loot(card_data: CardData) -> void:
	"""Add a card to the loot pool"""
	if _loot_items.size() >= max_loot_slots:
		# Remove oldest loot item if we're at capacity
		var removed = _loot_items[0]
		_loot_items.remove_at(0)
		emit_signal("loot_removed", removed)

	_loot_items.append(card_data.duplicate())
	emit_signal("loot_added", card_data)

	print("LootManager: Added loot - ", card_data.card_name)
	print("LootManager: Current loot count: ", _loot_items.size())

func remove_loot(card_data: CardData) -> void:
	"""Remove a specific card from the loot pool"""
	var index = _loot_items.find(card_data)
	if index != -1:
		var removed = _loot_items[index]
		_loot_items.remove_at(index)
		emit_signal("loot_removed", removed)
		print("LootManager: Removed loot - ", card_data.card_name)

func get_loot_items() -> Array[CardData]:
	"""Get a copy of all current loot items"""
	return _loot_items.duplicate()

func clear_loot() -> void:
	"""Clear all loot items"""
	_loot_items.clear()
	emit_signal("loot_cleared")
	print("LootManager: Cleared all loot")

func try_drop_loot(card_data: CardData) -> void:
	"""Attempt to drop loot based on drop chance when a card is played"""
	if randf() < drop_chance:
		# Create a loot version of the card (could be modified for rarity, etc.)
		var loot_card = card_data.duplicate()
		add_loot(loot_card)
		print("LootManager: Dropped loot from ", card_data.card_name, " - chance: ", drop_chance)

func get_random_loot() -> CardData:
	"""Get a random loot item from the pool (does not remove it)"""
	if _loot_items.is_empty():
		return null
	return _loot_items[randi() % _loot_items.size()].duplicate()

func claim_random_loot() -> CardData:
	"""Claim and remove a random loot item from the pool"""
	if _loot_items.is_empty():
		return null
	var index = randi() % _loot_items.size()
	var loot_item = _loot_items[index]
	_loot_items.remove_at(index)
	emit_signal("loot_removed", loot_item)
	print("LootManager: Claimed loot - ", loot_item.card_name)
	return loot_item.duplicate()

func get_loot_count() -> int:
	"""Get the current number of loot items"""
	return _loot_items.size()

func has_loot() -> bool:
	"""Check if there's any loot available"""
	return !_loot_items.is_empty()