class_name CharacterLook
extends RefCounted
## What a duelist looks like: which parts the bust draws, and in which colour. Rivals and
## the player's avatar share the same part library, so any part can go on anyone.

enum Gear { NONE, POINTED_CAP, PLUMED_VISOR, MASK_BAND, TOPKNOT, HOOD_VEIL, BOX_HELM, FLAME_CROWN, RING_HALO, DEEP_HOOD, GOGGLES, FEATHER_CAP, OPEN_HELM, FLAME_HEAD, PLAIN_MASK }
enum Prop { NONE, WOODEN_SWORD, LEAF_SHIELD, TWIN_BLADES, HOURGLASS, RAISED_FINGER, TOWER_SHIELD, FIREBALL, RING_ORB, RING_STAFF, TUNING_FORK, HAND_BELL, BUCKLER, WISP_ORB, FAN }
enum Eyes { ROUND, SLIT, VISOR, CALM, VEILED, GLOW, BAND, MASK }
enum Body { ROBE, ARMOUR, CLOAK, COAT, NARROW }

## The player's avatar looks, in picker order.
enum Avatar { WANDERER, TINKER, BARD, SQUIRE, WISP, MASKED }
const AVATAR_COUNT: int = 6
## Colours the player can pick for an avatar. Picked for contrast on the dark board.
const AVATAR_COLORS: Array[Color] = [
	Color("#7fd3c4"), Color("#8fb3ff"), Color("#c59bff"), Color("#ff9fc6"),
	Color("#ffb36b"), Color("#f0dc6a"), Color("#9ad97a"), Color("#d9dbe6"),
]
## Original rival looks, by DuelistDef.look.
const RIVAL_LOOKS: int = 8

var gear: Gear = Gear.NONE
var prop: Prop = Prop.NONE
var eyes: Eyes = Eyes.ROUND
var body: Body = Body.ROBE
var color: Color = Color.WHITE
## Painted portrait; without one the bust is drawn from the parts above.
var portrait: Texture2D
## Glow used by poses that cast, and by eyes that shine.
var accent: Color = Ui.ECHO


func _init(g: Gear = Gear.NONE, p: Prop = Prop.NONE, e: Eyes = Eyes.ROUND, b: Body = Body.ROBE, tint: Color = Color.WHITE) -> void:
	gear = g
	prop = p
	eyes = e
	body = b
	color = tint
	accent = tint.lightened(0.45)


func copy() -> CharacterLook:
	var c: CharacterLook = CharacterLook.new(gear, prop, eyes, body, color)
	c.accent = accent
	c.portrait = portrait
	return c


## One of the eight original rival looks, tinted with the rival's colour.
static func rival(index: int, tint: Color) -> CharacterLook:
	var l: CharacterLook = _rival_parts(index, tint)
	l.portrait = GameArt.RIVALS[posmod(index, RIVAL_LOOKS)]
	return l


static func _rival_parts(index: int, tint: Color) -> CharacterLook:
	match posmod(index, RIVAL_LOOKS):
		0: return CharacterLook.new(Gear.POINTED_CAP, Prop.WOODEN_SWORD, Eyes.ROUND, Body.ROBE, tint)
		1: return CharacterLook.new(Gear.PLUMED_VISOR, Prop.LEAF_SHIELD, Eyes.VISOR, Body.ARMOUR, tint)
		2: return CharacterLook.new(Gear.MASK_BAND, Prop.TWIN_BLADES, Eyes.SLIT, Body.COAT, tint)
		3: return CharacterLook.new(Gear.TOPKNOT, Prop.HOURGLASS, Eyes.CALM, Body.ROBE, tint)
		4: return CharacterLook.new(Gear.HOOD_VEIL, Prop.RAISED_FINGER, Eyes.VEILED, Body.CLOAK, tint)
		5: return CharacterLook.new(Gear.BOX_HELM, Prop.TOWER_SHIELD, Eyes.GLOW, Body.ARMOUR, tint)
		6: return CharacterLook.new(Gear.FLAME_CROWN, Prop.FIREBALL, Eyes.SLIT, Body.CLOAK, tint)
		_: return CharacterLook.new(Gear.RING_HALO, Prop.RING_ORB, Eyes.BAND, Body.NARROW, tint)


## One of the player's avatar looks in one of AVATAR_COLORS.
static func avatar(index: int, color_index: int) -> CharacterLook:
	var l: CharacterLook = _avatar_parts(index, color_index)
	l.portrait = GameArt.AVATARS[posmod(index, AVATAR_COUNT)]
	return l


static func _avatar_parts(index: int, color_index: int) -> CharacterLook:
	var tint: Color = AVATAR_COLORS[posmod(color_index, AVATAR_COLORS.size())]
	match posmod(index, AVATAR_COUNT):
		Avatar.WANDERER: return CharacterLook.new(Gear.DEEP_HOOD, Prop.RING_STAFF, Eyes.GLOW, Body.CLOAK, tint)
		Avatar.TINKER: return CharacterLook.new(Gear.GOGGLES, Prop.TUNING_FORK, Eyes.ROUND, Body.COAT, tint)
		Avatar.BARD: return CharacterLook.new(Gear.FEATHER_CAP, Prop.HAND_BELL, Eyes.ROUND, Body.ROBE, tint)
		Avatar.SQUIRE: return CharacterLook.new(Gear.OPEN_HELM, Prop.BUCKLER, Eyes.ROUND, Body.ARMOUR, tint)
		Avatar.WISP: return CharacterLook.new(Gear.FLAME_HEAD, Prop.WISP_ORB, Eyes.GLOW, Body.NARROW, tint)
		_: return CharacterLook.new(Gear.PLAIN_MASK, Prop.FAN, Eyes.MASK, Body.ROBE, tint)


## The player's look as saved in settings.
static func saved_avatar() -> CharacterLook:
	return avatar(int(Save.get_value("avatar", 0)), int(Save.get_value("avatar_color", 0)))
