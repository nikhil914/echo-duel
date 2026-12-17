class_name RivalPortrait
extends CharacterBust
## A rival's bust: one of the original looks, tinted with the rival's colour. It faces
## down the screen toward the player.

const LOOKS: int = CharacterLook.RIVAL_LOOKS

var color: Color = Color.WHITE
var variant: int = 0


func setup(tint: Color, index: int) -> void:
	color = tint
	variant = posmod(index, LOOKS)
	toward = Vector2(0, 1)
	set_look(CharacterLook.rival(variant, tint))
