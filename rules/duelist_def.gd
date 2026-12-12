class_name DuelistDef
extends Resource
## A rival on the ladder: health, deck and how the AI plays.

enum Style { BRAWLER, WARDEN, PLANNER }

@export var id: String = ""
@export var title: String = ""
@export var epithet: String = ""
@export var hp: int = 30
@export var deck: PackedStringArray = PackedStringArray()
@export var style: Style = Style.BRAWLER
## 0 plays almost at random, 1 always takes its best scored card.
@export_range(0.0, 1.0) var skill: float = 0.5
@export var color: Color = Color.WHITE
## Card added to the player's deck after the first win against this rival.
@export var reward: String = ""
