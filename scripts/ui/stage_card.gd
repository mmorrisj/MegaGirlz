class_name StageCard
extends Node2D
## One stage on the stage select screen: its picture in a frame, its title,
## and CLEAR once it has been beaten. Centered on the picture.

const PICTURE_SIZE := Vector2(128, 72)
const FRAME_WIDTH: float = 2.0

@export var color: Color = Color(0.45, 0.48, 0.58)
## Above 1.0 so the selected card glows with HDR glow.
@export var selected_color: Color = Color(2.2, 1.7, 0.8)
@export var clear_color: Color = Color(0.36, 1.71, 1.8)
## Unselected pictures are dimmed by this.
@export var dim: Color = Color(0.45, 0.45, 0.5)

## Set both before adding the card to the tree.
var stage: StageInfo
var is_cleared: bool = false

var is_selected: bool = false:
	set(value):
		is_selected = value
		_refresh()

var _title: PixelLabel


func _ready() -> void:
	_title = _add_label(stage.title, PICTURE_SIZE.y / 2.0 + 14.0)
	if is_cleared:
		_add_label("CLEAR", PICTURE_SIZE.y / 2.0 + 28.0).color = clear_color
	_refresh()


func _draw() -> void:
	var picture := Rect2(-PICTURE_SIZE / 2.0, PICTURE_SIZE)
	draw_rect(picture.grow(FRAME_WIDTH), _frame_color())
	if stage.picture:
		draw_texture_rect(stage.picture, picture, false, Color.WHITE if is_selected else dim)
	else:
		draw_rect(picture, Color.BLACK)


func _refresh() -> void:
	if not is_node_ready():
		return
	_title.color = _frame_color()
	queue_redraw()


func _frame_color() -> Color:
	return selected_color if is_selected else color


func _add_label(text: String, y: float) -> PixelLabel:
	var label := PixelLabel.new()
	label.text = text
	label.position = Vector2(0.0, y)
	add_child(label)
	return label
