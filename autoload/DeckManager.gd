extends Node

signal deck_changed(remaining:int)

@export var initial_deck: Array[CardData] = []

var _deck: Array[CardData] = []

# List of artwork textures (22 images)
var _artwork_paths: Array[String] = [
    "res://assets/card_artwork/tarot_marseilles (1).png",
    "res://assets/card_artwork/tarot_marseilles (2).png",
    "res://assets/card_artwork/tarot_marseilles (3).png",
    "res://assets/card_artwork/tarot_marseilles (4).png",
    "res://assets/card_artwork/tarot_marseilles (5).png",
    "res://assets/card_artwork/tarot_marseilles (6).png",
    "res://assets/card_artwork/tarot_marseilles (7).png",
    "res://assets/card_artwork/tarot_marseilles (8).png",
    "res://assets/card_artwork/tarot_marseilles (9).png",
    "res://assets/card_artwork/tarot_marseilles (10).png",
    "res://assets/card_artwork/tarot_marseilles (11).png",
    "res://assets/card_artwork/tarot_marseilles (12).png",
    "res://assets/card_artwork/tarot_marseilles (13).png",
    "res://assets/card_artwork/tarot_marseilles (14).png",
    "res://assets/card_artwork/tarot_marseilles (15).png",
    "res://assets/card_artwork/tarot_marseilles (16).png",
    "res://assets/card_artwork/tarot_marseilles (17).png",
    "res://assets/card_artwork/tarot_marseilles (18).png",
    "res://assets/card_artwork/tarot_marseilles (19).png",
    "res://assets/card_artwork/tarot_marseilles (20).png",
    "res://assets/card_artwork/tarot_marseilles (21).png",
    "res://assets/card_artwork/tarot_marseilles (22).png"
]

func _ready() -> void:
    randomize()
    _initialize_deck()
    shuffle()
    emit_signal("deck_changed", _deck.size())

func _initialize_deck() -> void:
    # Create 40 cards with artwork distributed from the 22 images
    for i in 40:
        var card = CardData.new()
        card.id = str(i)
        card.card_name = "Card %d" % i
        card.cost = randi() % 5 + 1
        card.attack = randi() % 5 + 1
        card.defense = randi() % 5 + 1
        card.type = CardData.CardType.CREATURE
        card.rarity = CardData.Rarity.COMMON
        # Assign artwork cycling through the list
        var texture_path = _artwork_paths[i % _artwork_paths.size()]
        card.artwork = load(texture_path) as Texture2D
        _deck.append(card)
    initial_deck = _deck.duplicate()

func shuffle() -> void:
    var n = _deck.size()
    for i in range(n - 1, 0, -1):
        var j = randi() % (i + 1)
        var temp = _deck[i]
        _deck[i] = _deck[j]
        _deck[j] = temp
    emit_signal("deck_changed", _deck.size())

func deal(n: int) -> Array[CardData]:
    var dealt: Array[CardData] = []
    for i in n:
        if _deck.is_empty():
            push_error("Deck is empty, cannot deal more cards")
            break
        dealt.append(_deck.pop_back())
    emit_signal("deck_changed", _deck.size())
    return dealt