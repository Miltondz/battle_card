class_name CardData
extends Resource

enum CardType { CREATURE, SPELL, ARTIFACT }
enum Rarity { COMMON, RARE, EPIC, LEGENDARY }

@export var id: String = ""
@export var card_name: String = ""
@export var cost: int = 0
@export var attack: int = 0
@export var defense: int = 0
@export var type: CardType = CardType.CREATURE
@export var rarity: Rarity = Rarity.COMMON
@export var artwork: Texture2D = null
