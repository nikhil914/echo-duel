class_name GameArt
extends RefCounted
## The painted images in art/, looked up by what they show.

const CARDS: Dictionary = {
	CardDef.Kind.STRIKE: preload("res://art/card_strike.png"),
	CardDef.Kind.PIERCE: preload("res://art/card_pierce.png"),
	CardDef.Kind.DRAIN: preload("res://art/card_drain.png"),
	CardDef.Kind.GUARD: preload("res://art/card_guard.png"),
	CardDef.Kind.BREAK: preload("res://art/card_break.png"),
	CardDef.Kind.CHARGE: preload("res://art/card_charge.png"),
	CardDef.Kind.MEND: preload("res://art/card_mend.png"),
	CardDef.Kind.HUSH: preload("res://art/card_hush.png"),
}
## The hero on a card's face, by kind.
const HEROES: Dictionary = {
	CardDef.Kind.STRIKE: preload("res://art/hero_strike.png"),
	CardDef.Kind.PIERCE: preload("res://art/hero_pierce.png"),
	CardDef.Kind.DRAIN: preload("res://art/hero_drain.png"),
	CardDef.Kind.GUARD: preload("res://art/hero_guard.png"),
	CardDef.Kind.BREAK: preload("res://art/hero_break.png"),
	CardDef.Kind.CHARGE: preload("res://art/hero_charge.png"),
	CardDef.Kind.MEND: preload("res://art/hero_mend.png"),
	CardDef.Kind.HUSH: preload("res://art/hero_hush.png"),
}
## By CharacterLook rival index and avatar index. Clothes are grey so the look's colour can
## be laid over them.
const RIVALS: Array[Texture2D] = [
	preload("res://art/rival_1.png"),
	preload("res://art/rival_2.png"),
	preload("res://art/rival_3.png"),
	preload("res://art/rival_4.png"),
	preload("res://art/rival_5.png"),
	preload("res://art/rival_6.png"),
	preload("res://art/rival_7.png"),
	preload("res://art/rival_8.png"),
]
const AVATARS: Array[Texture2D] = [
	preload("res://art/avatar_1.png"),
	preload("res://art/avatar_2.png"),
	preload("res://art/avatar_3.png"),
	preload("res://art/avatar_4.png"),
	preload("res://art/avatar_5.png"),
	preload("res://art/avatar_6.png"),
]
## By EchoPower id.
const POWERS: Array[Texture2D] = [
	preload("res://art/power_amplify.png"),
	preload("res://art/power_freeze.png"),
	preload("res://art/power_rewind.png"),
]
const SHARD: Texture2D = preload("res://art/shard.png")
const TITLE: Texture2D = preload("res://art/title_backdrop.png")
## By chapter. A chapter past the end keeps the plain header.
const CHAPTERS: Array[Texture2D] = [
	preload("res://art/chapter_01_apprentice_hall.png"),
	preload("res://art/chapter_02_lantern_docks.png"),
	preload("res://art/chapter_03_glass_orchard.png"),
	preload("res://art/chapter_04_salt_marsh.png"),
	preload("res://art/chapter_05_clocktower.png"),
	preload("res://art/chapter_06_ember_wastes.png"),
	preload("res://art/chapter_07_mirror_lake.png"),
	preload("res://art/chapter_08_storm_spire.png"),
	preload("res://art/chapter_09_hushed_vault.png"),
	preload("res://art/chapter_10_the_last_hall.png"),
]


static func chapter(index: int) -> Texture2D:
	return CHAPTERS[index] if index >= 0 and index < CHAPTERS.size() else null


## A square image that keeps its shape and stays sharp when drawn small.
static func icon(texture: Texture2D, side: float) -> TextureRect:
	var r: TextureRect = TextureRect.new()
	r.texture = texture
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.custom_minimum_size = Vector2(side, side)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
