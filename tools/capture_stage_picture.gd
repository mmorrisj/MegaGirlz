extends SceneTree
## Takes a stage's picture for the stage select screen: a 128x72 crop of the
## running game at 1:1, so the pixels stay sharp. Needs a display.
##
## godot --path . --rendering-method gl_compatibility --resolution 480x270 \
##   -s tools/capture_stage_picture.gd -- <scene> <out.png> <sister x> <sister y>

const SIZE := Vector2i(128, 72)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var stage: Node = load(args[0]).instantiate()
	root.add_child(stage)
	for layer in stage.find_children("*", "CanvasLayer", true, false):
		layer.hide()
	var gigi: Node2D = stage.get_node("Gigi")
	gigi.global_position = Vector2(float(args[2]), float(args[3]))
	for i in 90:
		await physics_frame
	await process_frame
	var shot: Image = root.get_texture().get_image()
	shot.convert(Image.FORMAT_RGB8)
	# Her feet near the bottom of the picture, and a little room ahead of her.
	var at := Vector2i(gigi.get_global_transform_with_canvas().origin) - Vector2i(48, 48)
	shot.get_region(Rect2i(at.clamp(Vector2i.ZERO, shot.get_size() - SIZE), SIZE)).save_png(args[1])
	quit()
