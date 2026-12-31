class_name PixelLabel
extends Node2D
## Text in a built-in 5x7 pixel font, drawn as rectangles at a whole-number
## scale, so it stays crisp at the game's integer-scaled resolution. No font
## file means no font license to track. Centered on the node's position.
##
## Covers A-Z, 0-9, space and ! ? . , - : > (lowercase is drawn as uppercase;
## other characters are left blank).

const GLYPH_WIDTH: int = 5
const GLYPH_HEIGHT: int = 7
const FONT: Dictionary = {
	"A": [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
	"B": ["####.", "#...#", "#...#", "####.", "#...#", "#...#", "####."],
	"C": [".###.", "#...#", "#....", "#....", "#....", "#...#", ".###."],
	"D": ["####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####."],
	"E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
	"F": ["#####", "#....", "#....", "####.", "#....", "#....", "#...."],
	"G": [".###.", "#...#", "#....", "#.###", "#...#", "#...#", ".####"],
	"H": ["#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
	"I": [".###.", "..#..", "..#..", "..#..", "..#..", "..#..", ".###."],
	"J": ["..###", "...#.", "...#.", "...#.", "...#.", "#..#.", ".##.."],
	"K": ["#...#", "#..#.", "#.#..", "##...", "#.#..", "#..#.", "#...#"],
	"L": ["#....", "#....", "#....", "#....", "#....", "#....", "#####"],
	"M": ["#...#", "##.##", "#.#.#", "#.#.#", "#...#", "#...#", "#...#"],
	"N": ["#...#", "#...#", "##..#", "#.#.#", "#..##", "#...#", "#...#"],
	"O": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
	"P": ["####.", "#...#", "#...#", "####.", "#....", "#....", "#...."],
	"Q": [".###.", "#...#", "#...#", "#...#", "#.#.#", "#..#.", ".##.#"],
	"R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
	"S": [".####", "#....", "#....", ".###.", "....#", "....#", "####."],
	"T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
	"U": ["#...#", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
	"V": ["#...#", "#...#", "#...#", "#...#", "#...#", ".#.#.", "..#.."],
	"W": ["#...#", "#...#", "#...#", "#.#.#", "#.#.#", "#.#.#", ".#.#."],
	"X": ["#...#", "#...#", ".#.#.", "..#..", ".#.#.", "#...#", "#...#"],
	"Y": ["#...#", "#...#", ".#.#.", "..#..", "..#..", "..#..", "..#.."],
	"Z": ["#####", "....#", "...#.", "..#..", ".#...", "#....", "#####"],
	"0": [".###.", "#...#", "#..##", "#.#.#", "##..#", "#...#", ".###."],
	"1": ["..#..", ".##..", "..#..", "..#..", "..#..", "..#..", ".###."],
	"2": [".###.", "#...#", "....#", "...#.", "..#..", ".#...", "#####"],
	"3": ["####.", "....#", "....#", ".###.", "....#", "....#", "####."],
	"4": ["...#.", "..##.", ".#.#.", "#..#.", "#####", "...#.", "...#."],
	"5": ["#####", "#....", "####.", "....#", "....#", "#...#", ".###."],
	"6": [".###.", "#....", "#....", "####.", "#...#", "#...#", ".###."],
	"7": ["#####", "....#", "...#.", "..#..", ".#...", ".#...", ".#..."],
	"8": [".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###."],
	"9": [".###.", "#...#", "#...#", ".####", "....#", "....#", ".###."],
	"?": [".###.", "#...#", "....#", "...#.", "..#..", ".....", "..#.."],
	"!": ["..#..", "..#..", "..#..", "..#..", "..#..", ".....", "..#.."],
	".": [".....", ".....", ".....", ".....", ".....", ".....", "..#.."],
	",": [".....", ".....", ".....", ".....", ".....", "..#..", ".#..."],
	"-": [".....", ".....", ".....", "#####", ".....", ".....", "....."],
	":": [".....", "..#..", ".....", ".....", ".....", "..#..", "....."],
	">": ["#....", ".#...", "..#..", "...#.", "..#..", ".#...", "#...."],
}

@export var text: String = "":
	set(value):
		text = value
		queue_redraw()
## Above 1.0 glows with HDR glow.
@export var color: Color = Color.WHITE:
	set(value):
		color = value
		queue_redraw()
## Drop shadow one font pixel down and right, so text reads on any
## background. Fully transparent turns it off.
@export var shadow_color: Color = Color(0.05, 0.05, 0.08):
	set(value):
		shadow_color = value
		queue_redraw()
## Screen pixels per font pixel. Whole numbers only, so it stays crisp.
@export_range(1, 8) var pixel_scale: int = 1:
	set(value):
		pixel_scale = value
		queue_redraw()
## How many characters to draw, so text can type itself out in place. -1 is
## all of them.
@export var visible_characters: int = -1:
	set(value):
		visible_characters = value
		queue_redraw()
## Font pixels between characters.
@export var spacing: int = 1


## Size of the drawn text in screen pixels, without the shadow.
func get_text_size() -> Vector2i:
	var count: int = text.length()
	if count == 0:
		return Vector2i.ZERO
	var width: int = count * GLYPH_WIDTH + (count - 1) * spacing
	return Vector2i(width, GLYPH_HEIGHT) * pixel_scale


func _draw() -> void:
	# Whole-pixel top-left corner, so a centered odd width doesn't land
	# between pixels.
	var origin: Vector2 = Vector2(-get_text_size() / 2)
	if shadow_color.a > 0.0:
		_draw_text(origin + Vector2(pixel_scale, pixel_scale), shadow_color)
	_draw_text(origin, color)


func _draw_text(origin: Vector2, ink: Color) -> void:
	var advance: int = (GLYPH_WIDTH + spacing) * pixel_scale
	var upper: String = text.to_upper()
	var count: int = upper.length() if visible_characters < 0 else mini(visible_characters, upper.length())
	for i in count:
		var rows: Array = FONT.get(upper[i], [])
		for y in rows.size():
			var row: String = rows[y]
			for x in GLYPH_WIDTH:
				if row[x] == "#":
					var at := origin + Vector2(i * advance + x * pixel_scale, y * pixel_scale)
					draw_rect(Rect2(at, Vector2(pixel_scale, pixel_scale)), ink)
