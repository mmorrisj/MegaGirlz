class_name BladeProbe
extends RefCounted
## Finds the sword in a slash animation, so tests can compare it with the
## trail a SlashArc draws.


## The tip of the blade in one frame, measured from the arc's center: the
## farthest lit pixel of the slash glow, which holds only the blade.
static func get_tip(glow: AnimatedSprite2D, animation: StringName, frame: int, arc: SlashArc) -> Vector2:
	var image: Image = glow.sprite_frames.get_frame_texture(animation, frame).get_image()
	var center: Vector2 = arc.position - glow.position
	var tip := Vector2.ZERO
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a > 0.0:
				var at: Vector2 = Vector2(x + 0.5, y + 0.5) - image.get_size() / 2.0 - center
				if at.length() > tip.length():
					tip = at
	return tip


## A hitbox's rectangle, in the same space as the arc's position.
static func get_hit_area(hitbox: Area2D) -> Rect2:
	var shape: CollisionShape2D = hitbox.get_child(0)
	var area: Rect2 = shape.shape.get_rect()
	area.position += hitbox.position + shape.position
	return area
