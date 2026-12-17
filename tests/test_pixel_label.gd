extends RefCounted
## PixelLabel: text in the built-in 5x7 pixel font.


func test_every_glyph_is_five_by_seven(ctx: TestContext) -> void:
	for key: String in PixelLabel.FONT:
		var rows: Array = PixelLabel.FONT[key]
		var ok: bool = rows.size() == PixelLabel.GLYPH_HEIGHT
		for row: String in rows:
			ok = ok and row.length() == PixelLabel.GLYPH_WIDTH
		ctx.check(ok, "Glyph %s should be 5x7" % key)
	for ch in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789":
		ctx.check(PixelLabel.FONT.has(ch), "The font should cover %s" % ch)


func test_size_scales_in_whole_pixels(ctx: TestContext) -> void:
	var label := PixelLabel.new()
	label.text = "GO"
	ctx.check(label.get_text_size() == Vector2i(11, 7), "Two glyphs and a gap: 11x7, got %s" % label.get_text_size())
	label.pixel_scale = 3
	ctx.check(label.get_text_size() == Vector2i(33, 21), "At scale 3: 33x21, got %s" % label.get_text_size())
	label.text = ""
	ctx.check(label.get_text_size() == Vector2i.ZERO, "No text, no size")
	label.free()
