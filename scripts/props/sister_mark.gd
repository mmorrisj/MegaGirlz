@tool
class_name SisterMark
extends PixelShape
## A sister's symbol in her glowing color, for whatever only she can get past:
## Gigi's blade, Evie's star, Lucy's rope ring, Hush's closed eye. The shapes
## differ, so the color is never the only sign.

enum Who { GIGI, EVIE, LUCY, HUSH }

const SHAPES: Dictionary = {
	Who.GIGI: [
		".......##",
		"......###",
		".....###.",
		"....###..",
		"#..###...",
		"#####....",
		".###.....",
		"####.....",
		"##.##....",
	],
	Who.EVIE: [
		"....#....",
		"....#....",
		"...###...",
		"..##.##..",
		"###...###",
		"..##.##..",
		"...###...",
		"....#....",
		"....#....",
	],
	Who.LUCY: [
		"..#####..",
		".##...##.",
		"##.....##",
		"#...#...#",
		"#..###..#",
		"#...#...#",
		"##.....##",
		".##...##.",
		"..#####..",
	],
	Who.HUSH: [
		".........",
		".........",
		"#.......#",
		"##.....##",
		".##...##.",
		"..#####..",
		".#..#..#.",
		"#...#...#",
		".........",
	],
}
## Above 1.0 so they glow with HDR glow.
const COLORS: Dictionary = {
	Who.GIGI: Color(0.4, 1.8, 2.0),
	Who.EVIE: Color(2.1, 0.7, 1.7),
	Who.LUCY: Color(1.6, 0.8, 0.1),
	Who.HUSH: Color(0.65, 0.4, 2.1),
}

@export var who: Who = Who.GIGI:
	set(value):
		who = value
		rows = PackedStringArray(SHAPES[who])
		color = COLORS[who]


func _init() -> void:
	who = who
	outline_color = Color(0.07, 0.05, 0.12)
