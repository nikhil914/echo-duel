class_name KindStyle
extends RefCounted
## Colours and wording for each card kind, shared by every duel widget.

const COLORS: Dictionary = {
	CardDef.Kind.HUSH: Color("#a7b4d4"),
	CardDef.Kind.GUARD: Color("#4dabf7"),
	CardDef.Kind.BREAK: Color("#ffd43b"),
	CardDef.Kind.CHARGE: Color("#66d9e8"),
	CardDef.Kind.STRIKE: Color("#ff6b6b"),
	CardDef.Kind.PIERCE: Color("#ff922b"),
	CardDef.Kind.DRAIN: Color("#f06595"),
	CardDef.Kind.MEND: Color("#69db7c"),
}

const BLURBS: Dictionary = {
	CardDef.Kind.STRIKE: "Hits the rival. Guard blocks it.",
	CardDef.Kind.PIERCE: "Hits the rival and ignores guard.",
	CardDef.Kind.DRAIN: "Hits and heals you for what lands.",
	CardDef.Kind.GUARD: "Blocks damage for this round.",
	CardDef.Kind.BREAK: "Strips the rival's guard first.",
	CardDef.Kind.CHARGE: "Adds power to your attacks this round.",
	CardDef.Kind.MEND: "Heals you.",
	CardDef.Kind.HUSH: "Cancels the rival's newest echoes.",
}


static func color(kind: int) -> Color:
	return COLORS.get(kind, Ui.TEXT)


static func blurb(kind: int) -> String:
	return BLURBS.get(kind, "")


## Card face background: the panel colour with a hint of the kind colour.
static func face(kind: int) -> Color:
	return Ui.PANEL_HI.lerp(color(kind), 0.12)


## Single-line label that keeps its natural width inside a row (Ui.label wraps, which
## collapses it to one letter per line in an HBox).
static func tag(text: String, size: int, col: Color = Ui.TEXT) -> Label:
	var l: Label = Ui.label(text, size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l
