extends Control

# References to UI zones
@onready var zone_p2: HBoxContainer = $ZoneP2
@onready var zone_center: Control = $CenterZone
@onready var zone_p1: HBoxContainer = $ZoneP1

# Preload Card scene
const CardScene: PackedScene = preload("res://scenes/Card.tscn")

const HAND_SIZE: int = 5
const FAN_MIN_ANGLE: float = -8.0
const FAN_MAX_ANGLE: float = 8.0
const FACE_DOWN_ROTATION: float = 180.0

func _ready() -> void:
	call_deferred("_setup_game")


func _setup_game() -> void:
	_clear_zones()

	# Deal cards
	var p2_cards: Array = DeckManager.deal(HAND_SIZE)
	var p1_cards: Array = DeckManager.deal(HAND_SIZE)

	# Populate P2 zone (face down)
	for card_data in p2_cards:
		_add_card_to_zone(zone_p2, card_data, false, FACE_DOWN_ROTATION)

	# Populate P1 zone (face up)
	for card_data in p1_cards:
		_add_card_to_zone(zone_p1, card_data, true, 0.0)

	# Wait for layout
	await get_tree().process_frame
	await get_tree().process_frame

	# Apply layout
	await _update_hand_layout(zone_p1, true)
	await _update_hand_layout(zone_p2, false)


func _clear_zones() -> void:
	for child: Node in zone_p1.get_children():
		child.queue_free()

	for child: Node in zone_p2.get_children():
		child.queue_free()


func _add_card_to_zone(container: HBoxContainer, card_data, face_up: bool, rotation: float) -> void:
	var card_instance: Control = CardScene.instantiate()

	card_instance.card_data = card_data
	card_instance.is_face_up = face_up
	card_instance.is_player_card = (container == zone_p1)

	card_instance.clip_contents = true

	container.add_child(card_instance)

	card_instance.rotation_degrees = rotation
	card_instance.pivot_offset = Vector2.ZERO


func _update_hand_layout(container: HBoxContainer, is_player_hand: bool) -> void:
	var count: int = container.get_child_count()
	if count <= 0:
		return

	var separation: int = max(10, 120 - (count * 5))
	container.add_theme_constant_override("separation", separation)

	container.queue_sort()

	await get_tree().process_frame

	var children: Array = container.get_children()

	for i: int in range(children.size()):
		var child: Control = children[i]

		child.clip_contents = true
		child.pivot_offset = child.size * 0.5

		if is_player_hand:
			var t: float = float(i) / float(max(children.size() - 1, 1))
			child.rotation_degrees = lerp(FAN_MIN_ANGLE, FAN_MAX_ANGLE, t)
		else:
			child.rotation_degrees = FACE_DOWN_ROTATION

		child.z_index = i
