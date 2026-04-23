class_name Card
extends Control

signal card_played(card_data)

@export var card_data: CardData
@export var card_size: Vector2 = Vector2(120, 180)
@export var is_face_up: bool = true
@export var is_player_card: bool = true
var _click_start_pos: Vector2 = Vector2.ZERO
const DRAG_THRESHOLD: float = 8.0
# Nodes - using explicit $ paths
@onready var card_back: TextureRect = $CardBack
@onready var card_front: Control = $CardFront
@onready var artwork_rect: TextureRect = $CardFront/ArtworkRect
@onready var name_label: Label = $CardFront/NameLabel
@onready var stats_floating: Control = $StatsFloating
@onready var cost_label: Label = $StatsFloating/CostLabel
@onready var atk_label: Label = $StatsFloating/AtkLabel
@onready var def_label: Label = $StatsFloating/DefLabel
@onready var rarity_bar: ColorRect = $StatsFloating/RarityBar
@onready var glare_layer: ColorRect = $GlareLayer

# Placeholder card back texture (solid color fallback)
var _card_back_texture: Texture2D
var hover_tween: Tween
var original_y: float = 0.0
var base_position: Vector2 = Vector2.ZERO
var base_z_index: int = 0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	for child in get_children():
		_set_mouse_filter_recursive(child)
	original_y = position.y
	custom_minimum_size = card_size
	_load_textures()
	_update_visibility()
	_update_visuals()
	_apply_layout()
	# Connect mouse signals
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	await get_tree().process_frame
	base_position = global_position
	base_z_index = z_index
	if not is_player_card:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	print("Card ready: ", card_data.card_name if card_data else "No data", " | mouse_filter: ", mouse_filter)

func _set_mouse_filter_recursive(node: Node) -> void:
	if node is Control:
		node.mouse_filter = Control.MOUSE_FILTER_PASS
	for child in node.get_children():
		_set_mouse_filter_recursive(child)

func _load_textures() -> void:
	# Set artwork from card_data
	if card_data and card_data.artwork and artwork_rect:
		artwork_rect.texture = card_data.artwork
		artwork_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		artwork_rect.stretch_mode = TextureRect.STRETCH_SCALE
	elif artwork_rect:
		# Fallback: solid color placeholder
		artwork_rect.modulate = Color(0.3, 0.3, 0.3)
		artwork_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		artwork_rect.stretch_mode = TextureRect.STRETCH_SCALE

	# Set card back texture - load tarot_marseilles_back.png
	if not _card_back_texture:
		_card_back_texture = load("res://assets/card_artwork/tarot_marseilles_back.png") as Texture2D
		if not _card_back_texture:
			_card_back_texture = _create_placeholder_texture()
	if card_back:
		card_back.texture = _card_back_texture
		card_back.expand_mode = TextureRect.EXPAND_FIT_WIDTH
		card_back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

func _create_placeholder_texture() -> Texture2D:
	# Create a simple gradient texture for card back
	var img = Image.create(64, 96, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.15, 0.1, 0.25))  # Dark purple base
	# Add border
	for x in range(64):
		for y in range(96):
			if x < 4 or x > 59 or y < 4 or y > 91:
				img.set_pixel(x, y, Color(0.3, 0.2, 0.4))
	return ImageTexture.create_from_image(img)

func _update_visibility() -> void:
	card_back.visible = not is_face_up
	card_front.visible = is_face_up

func _update_visuals() -> void:
	if not is_inside_tree():
		return
	if not card_data:
		return
	# Set text values
	if name_label:
		name_label.text = card_data.card_name
	if cost_label:
		cost_label.text = str(card_data.cost)
	if atk_label:
		atk_label.text = "⚔ " + str(card_data.attack)
	if def_label:
		def_label.text = "🛡 " + str(card_data.defense)
	# Set rarity color
	if rarity_bar:
		match card_data.rarity:
			CardData.Rarity.COMMON:
				rarity_bar.color = Color(0.6, 0.6, 0.6)
			CardData.Rarity.RARE:
				rarity_bar.color = Color(0.2, 0.4, 1.0)
			CardData.Rarity.EPIC:
				rarity_bar.color = Color(0.6, 0.1, 0.9)
			CardData.Rarity.LEGENDARY:
				rarity_bar.color = Color(1.0, 0.6, 0.0)

func _apply_layout() -> void:
	# Apply absolute positioning after card_size is known
	if not card_front:
		return
	# Name label below artwork (positioned relative to CardFront)
	if name_label:
		name_label.position = Vector2(4, card_size.y - 56)
		name_label.size = Vector2(card_size.x - 8, 16)
	# Stats floating container below the card
	if stats_floating:
		stats_floating.position = Vector2(0, card_size.y + 4)
		stats_floating.size = Vector2(card_size.x, 48)
		# Cost badge — top right corner, overlapping the card edge
		if cost_label:
			cost_label.position = Vector2(card_size.x - 22, -10)
			cost_label.size = Vector2(20, 20)
		# ATK and DEF — below the card, side by side
		if atk_label:
			atk_label.position = Vector2(0, 0)
			atk_label.set_deferred("size", Vector2(card_size.x / 2, 18))
			if card_data:
				atk_label.text = "⚔ " + str(card_data.attack)
			else:
				atk_label.text = "⚔ 0"
		if def_label:
			def_label.position = Vector2(card_size.x / 2, 0)
			def_label.set_deferred("size", Vector2(card_size.x / 2, 18))
			if card_data:
				def_label.text = "🛡 " + str(card_data.defense)
			else:
				def_label.text = "🛡 0"
		def_label.horizontal_alignment = 2
		# Rarity bar — below ATK/DEF
		if rarity_bar:
			rarity_bar.position = Vector2(0, 20)
			rarity_bar.set_deferred("size", Vector2(card_size.x, 6))
			# Set rarity color (will be updated in _update_visuals, but set a default)
			rarity_bar.color = Color(0.8, 0.8, 0.8, 1)
	# Debug print to confirm positions
	if card_data:
		print("=== STATS LAYOUT: ", card_data.card_name)
		print("atk_label pos: ", atk_label.global_position if atk_label else "None")
		print("def_label pos: ", def_label.global_position if def_label else "None")
		print("rarity_bar pos: ", rarity_bar.global_position if rarity_bar else "None")

func _on_mouse_entered() -> void:
	if not is_player_card: return
	print("HOVER IN: ", card_data.card_name if card_data else "No data")
	var tw = create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector2(1.12, 1.12), 0.15).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "global_position:y", base_position.y - 20.0, 0.15).set_ease(Tween.EASE_OUT)
	z_index = 10

func _on_mouse_exited() -> void:
	if not is_player_card: return
	print("HOVER OUT: ", card_data.card_name if card_data else "No data")
	var tw = create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector2(1.0, 1.0), 0.20).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "global_position:y", base_position.y, 0.20).set_ease(Tween.EASE_IN_OUT)
	z_index = base_z_index

# Drag handling (simplified)
var _dragging: bool = false
var _drag_offset: Vector2 = Vector2.ZERO

func _gui_input(event: InputEvent) -> void:
    print("_gui_input fired: ", event.get_class())
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_click_start_pos = get_global_mouse_position()
				_dragging = true
				_drag_offset = get_global_mouse_position() - global_position
				get_viewport().set_input_as_handled()
			else:
				_dragging = false
				var drag_distance = _click_start_pos.distance_to(get_global_mouse_position())
				if drag_distance < DRAG_THRESHOLD:
					print("CLICK DETECTED on: ", card_data.card_name if card_data else "No data")
				else:
					print("DRAG RELEASE on: ", card_data.card_name if card_data else "No data")
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _dragging:
		global_position = get_global_mouse_position() - _drag_offset
# Right‑click zoom (placeholder)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed and is_player_card:
		# Placeholder: emit signal to trigger zoom; actual zoom handled by GameScene or external logic
		pass
# Play effect enum and stub methods
enum PlayEffect { FIRE, ELECTRIC, VOID, CRYSTAL, BLOOD }

func get_effect() -> PlayEffect:
	if card_data.rarity == CardData.Rarity.LEGENDARY and card_data.type == CardData.CardType.CREATURE:
		return PlayEffect.BLOOD
	if card_data.rarity == CardData.Rarity.LEGENDARY or card_data.rarity == CardData.Rarity.EPIC:
		if card_data.type == CardData.CardType.ARTIFACT:
			return PlayEffect.CRYSTAL
		return PlayEffect.VOID
	if card_data.type == CardData.CardType.SPELL:
		return PlayEffect.ELECTRIC
	return PlayEffect.FIRE

func play_card() -> void:
	match get_effect():
		PlayEffect.FIRE:
			await _play_fire()
		PlayEffect.ELECTRIC:
			await _play_electric()
		PlayEffect.VOID:
			await _play_void()
		PlayEffect.CRYSTAL:
			await _play_crystal()
		PlayEffect.BLOOD:
			await _play_blood()
	emit_signal("card_played", card_data)
	# Attempt to drop loot when card is played
	var loot_manager = get_node_or_null("/root/LootManager")
	if loot_manager:
		loot_manager.try_drop_loot(card_data)
	queue_free()

# Stub effect coroutines
func _play_fire() -> void:
	# TODO: implement fire effect
	await get_tree().process_frame
func _play_electric() -> void:
	await get_tree().process_frame
func _play_void() -> void:
	await get_tree().process_frame
func _play_crystal() -> void:
	await get_tree().process_frame
func _play_blood() -> void:
	await get_tree().process_frame
