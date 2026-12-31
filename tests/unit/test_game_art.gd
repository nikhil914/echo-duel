extends GutTest

var _ladder: LadderDef = load("res://data/ladder.tres")


func test_every_card_kind_has_an_image() -> void:
	for card: CardDef in _ladder.book.cards:
		assert_true(GameArt.CARDS.has(card.kind), card.id)
		assert_true(GameArt.HEROES.has(card.kind), card.id)


func test_every_power_has_an_image() -> void:
	assert_eq(GameArt.POWERS.size(), EchoPower.COUNT)


func test_every_chapter_has_a_scene() -> void:
	for c: int in _ladder.chapter_count():
		assert_not_null(GameArt.chapter(c), "chapter %d" % (c + 1))
	assert_null(GameArt.chapter(-1))
	assert_null(GameArt.chapter(_ladder.chapter_count()))


func test_icons_have_clear_corners() -> void:
	var icons: Array = GameArt.CARDS.values() + GameArt.POWERS + [GameArt.SHARD]
	for t: Texture2D in icons:
		assert_eq(t.get_size(), Vector2(256, 256), t.resource_path)
		var img: Image = t.get_image()
		for p: Vector2i in [Vector2i(0, 0), Vector2i(255, 0), Vector2i(0, 255), Vector2i(255, 255)]:
			assert_eq(img.get_pixelv(p).a, 0.0, t.resource_path)


func test_hush_is_drawn_when_small() -> void:
	assert_false(CardArt.is_painted(CardDef.Kind.HUSH, 46.0))
	assert_true(CardArt.is_painted(CardDef.Kind.HUSH, 112.0))
	assert_true(CardArt.is_painted(CardDef.Kind.GUARD, 46.0))


func test_cover_fills_the_box_without_stretching() -> void:
	for box: Vector2 in [Vector2(1000, 170), Vector2(1000, 214), Vector2(600, 400)]:
		var part: Rect2 = ChapterBanner.cover(Vector2(1024, 256), box)
		assert_true(Rect2(0, 0, 1, 1).grow(0.001).encloses(part), str(box))
		var pixels: Vector2 = part.size * Vector2(1024, 256)
		assert_almost_eq(pixels.x / pixels.y, box.x / box.y, 0.01, str(box))


func test_every_look_has_its_own_portrait() -> void:
	assert_eq(GameArt.RIVALS.size(), CharacterLook.RIVAL_LOOKS)
	assert_eq(GameArt.AVATARS.size(), CharacterLook.AVATAR_COUNT)
	var seen: Dictionary = {}
	for t: Texture2D in GameArt.RIVALS + GameArt.AVATARS:
		assert_eq(t.get_size(), Vector2(512, 512), t.resource_path)
		seen[t.resource_path] = true
	assert_eq(seen.size(), GameArt.RIVALS.size() + GameArt.AVATARS.size())


func test_looks_carry_their_portrait_and_copies_keep_it() -> void:
	assert_eq(CharacterLook.rival(2, Color.RED).portrait, GameArt.RIVALS[2])
	assert_eq(CharacterLook.avatar(4, 1).copy().portrait, GameArt.AVATARS[4])


func test_a_portrait_at_rest_stays_inside_its_picture() -> void:
	for p: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var uv: Vector2 = PaintedFace.picture_point(p, Vector2.ZERO, 1.0, 0.0)
		assert_true(Rect2(0, 0, 1, 1).has_point(uv), str(uv))
	assert_eq(PaintedFace.picture_point(Vector2.ZERO, Vector2.ZERO, 1.0, 0.3), Vector2(0.5, 0.5))
