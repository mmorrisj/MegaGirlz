extends RefCounted
## Each sister is her own scene (scenes/characters/<name>.tscn, inheriting
## sister.tscn), so every level that places her gets the same sister: her
## colors, look, weapon and abilities, in the same order.

const LEVELS: Array[String] = [
	"res://scenes/levels/test_room.tscn",
	"res://scenes/levels/magic_cliffs.tscn",
	"res://scenes/levels/sunset_harbor.tscn",
	"res://scenes/levels/neon_city.tscn",
]


func _ability_names(sister: Sister) -> Array[String]:
	var names: Array[String] = []
	for child in sister.get_children():
		if child is SisterAbility:
			names.append(child.name)
	return names


func test_every_level_places_the_same_sisters(ctx: TestContext) -> void:
	for path in LEVELS:
		var level: Node = ctx.load_room(path)
		await ctx.physics_frames(1)
		var gigi: Sister = level.get_node("Gigi")
		var evie: Sister = level.get_node("Evie")
		var lucy: Sister = level.get_node("Lucy")
		for sister: Sister in [gigi, evie, lucy]:
			var expected: String = "res://scenes/characters/%s.tscn" % sister.name.to_lower()
			ctx.check(sister.scene_file_path == expected,
				"%s in %s should come from %s (got %s)" % [sister.name, path, expected, sister.scene_file_path])
		ctx.check(_ability_names(gigi) == ["Dash", "RisingSlash"], "Gigi should dash and rise in %s" % path)
		ctx.check(_ability_names(evie) == ["Slide"], "Evie should slide in %s" % path)
		# Order matters: the grapple gets first say over movement.
		ctx.check(_ability_names(lucy) == ["Grapple", "DoubleJump"], "Lucy should grapple, then double jump, in %s" % path)
		ctx.check(evie.weapon == Sister.Weapon.SHURIKEN and gigi.weapon == Sister.Weapon.SWORD and lucy.weapon == Sister.Weapon.SWORD,
			"Evie throws shuriken; Gigi and Lucy use swords (%s)" % path)
		ctx.check(evie.hairstyle_frames != null and gigi.hairstyle_frames == null, "Only Evie wears bangs (%s)" % path)
		var colors: Array[Color] = [gigi.signature_color, evie.signature_color, lucy.signature_color]
		ctx.check(colors[0] != colors[1] and colors[1] != colors[2] and colors[0] != colors[2],
			"Each sister should have her own signature color (%s)" % path)
