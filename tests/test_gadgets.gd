extends RefCounted
## Picking up, carrying, using up and losing a gadget (the cannon arm).

const KIND: GadgetKind = preload("res://assets/gadgets/cannon_arm.tres")
const PICKUP_SCENE: PackedScene = preload("res://scenes/props/gadget_pickup.tscn")


## The test room with nobody in the way and Gigi on the floor.
func _room(ctx: TestContext) -> Node:
	GadgetHint.learned.clear()
	var room: Node = ctx.load_room()
	room.get_node("PatrolBot").free()
	await ctx.physics_frames(30)
	return room


func _pickup(room: Node, at: Vector2) -> GadgetPickup:
	var pickup: GadgetPickup = PICKUP_SCENE.instantiate()
	pickup.position = at
	room.add_child(pickup)
	return pickup


func _shots(room: Node) -> Array[CannonShot]:
	var shots: Array[CannonShot] = []
	for child in room.get_children():
		if child is CannonShot and not child.is_queued_for_deletion():
			shots.append(child)
	return shots


## Waits until the display has caught up: on a busy machine several physics
## frames can pass between two drawn ones.
func _redraw(ctx: TestContext) -> void:
	for i in 2:
		await ctx.tree.process_frame


## Fires and waits until the next shot is possible.
func _fire_and_wait(ctx: TestContext, room: Node) -> void:
	await ctx.tap_key(KEY_I)
	for i in 200:
		if _shots(room).is_empty():
			break
		await ctx.physics_frames(1)
	await ctx.physics_frames(20)


func test_touching_it_puts_the_cannon_on_her_arm(ctx: TestContext) -> void:
	var room: Node = await _room(ctx)
	var gigi: Sister = room.get_node("Gigi")
	var pickup: GadgetPickup = _pickup(room, gigi.global_position)
	await ctx.physics_frames(3)
	var gadget: Gadget = gigi.get_gadget_slot().get_gadget()
	ctx.check(gadget is CannonArm and gadget.uses_left == 5, "She should carry a cannon arm with 5 shots")
	ctx.check(pickup.is_taken() and not pickup.visible, "The pickup should be gone")
	var overlay: SpriteOverlay = gigi.get_sprite().get_parent().get_node("GadgetOverlay")
	await ctx.tap_key(KEY_D, 6)
	ctx.check(overlay.animation == gigi.get_sprite().animation and overlay.frame == gigi.get_sprite().frame, "The cannon should follow her pose")
	ctx.check(room.get_node("Evie").get_gadget_slot().get_gadget() == null, "Her sisters should not get one")


func test_cannon_art_covers_every_pose(ctx: TestContext) -> void:
	var gadget: Gadget = KIND.scene.instantiate()
	for path in ["sister_base/sister", "gigi/gigi", "evie/evie", "lucy/lucy"]:
		var body: SpriteFrames = load("res://assets/characters/%s_frames.tres" % path)
		for frames: SpriteFrames in [gadget.steel_frames, gadget.glow_frames]:
			for animation in body.get_animation_names():
				ctx.check(frames.has_animation(animation) and frames.get_frame_count(animation) == body.get_frame_count(animation), "%s: %s should match the cannon's" % [path, animation])
	gadget.free()
	await ctx.physics_frames(1)


func test_shots_run_out_and_the_cannon_pops_off(ctx: TestContext) -> void:
	var room: Node = await _room(ctx)
	var gigi: Sister = room.get_node("Gigi")
	var slot: GadgetSlot = gigi.get_gadget_slot()
	slot.take(KIND)
	await ctx.tap_key(KEY_I)
	ctx.check(gigi.get_sprite().animation == &"cannon_fire", "She should aim, got %s" % gigi.get_sprite().animation)
	ctx.check(_shots(room).size() == 1 and slot.get_gadget().uses_left == 4, "One shot should fly and cost one use")
	await ctx.physics_frames(20)
	await ctx.tap_key(KEY_C)
	ctx.check(_shots(room).size() == 1 and slot.get_gadget().uses_left == 4, "A press while a shot flies should cost nothing")
	await _fire_and_wait(ctx, room)
	for i in 6:
		if slot.get_gadget():
			await _fire_and_wait(ctx, room)
	ctx.check(slot.get_gadget() == null, "The empty cannon should pop off")
	ctx.check(not gigi.get_sprite().get_parent().has_node("GadgetOverlay"), "Its art should go with it")
	await ctx.tap_key(KEY_I)
	ctx.check(_shots(room).is_empty(), "Without a gadget the button should do nothing")


func test_nothing_is_spent_mid_slash_or_mid_dash(ctx: TestContext) -> void:
	var room: Node = await _room(ctx)
	var gigi: Sister = room.get_node("Gigi")
	gigi.get_gadget_slot().take(KIND)
	await ctx.tap_key(KEY_J)
	await ctx.tap_key(KEY_I)
	ctx.check(gigi.get_gadget_slot().get_gadget().is_full(), "A press mid-slash should cost nothing")
	await ctx.physics_frames(40)
	await ctx.tap_key(KEY_L)
	await ctx.tap_key(KEY_I)
	ctx.check(gigi.get_gadget_slot().get_gadget().is_full(), "A press mid-dash should cost nothing")


func test_it_fires_in_the_air_and_kicks_her_back(ctx: TestContext) -> void:
	var room: Node = await _room(ctx)
	var gigi: Sister = room.get_node("Gigi")
	gigi.get_gadget_slot().take(KIND)
	ctx.press_key(KEY_SPACE)
	await ctx.physics_frames(8)
	var before: float = gigi.global_position.x
	await ctx.tap_key(KEY_I)
	ctx.release_key(KEY_SPACE)
	await ctx.physics_frames(10)
	ctx.check(_shots(room).size() == 1, "It should fire in the air")
	var moved: float = gigi.global_position.x - before
	ctx.check(moved < -2.0 and moved > -10.0, "The kick should push her back a few pixels, got %.1f" % moved)


func test_she_keeps_it_through_swaps(ctx: TestContext) -> void:
	var room: Node = await _room(ctx)
	var gigi: Sister = room.get_node("Gigi")
	gigi.get_gadget_slot().take(KIND)
	await _fire_and_wait(ctx, room)
	await ctx.tap_key(KEY_E)
	await ctx.physics_frames(20)
	await ctx.tap_key(KEY_I)
	ctx.check(_shots(room).is_empty(), "Evie has no cannon to fire")
	await ctx.tap_key(KEY_Q)
	await ctx.physics_frames(20)
	var gadget: Gadget = gigi.get_gadget_slot().get_gadget()
	ctx.check(gadget != null and gadget.uses_left == 4, "Gigi should still have her cannon and its 4 shots")


func test_swapping_right_after_the_last_shot(ctx: TestContext) -> void:
	var room: Node = await _room(ctx)
	var gigi: Sister = room.get_node("Gigi")
	gigi.get_gadget_slot().take(KIND)
	gigi.get_gadget_slot().get_gadget().uses_left = 1
	await ctx.tap_key(KEY_I)
	await ctx.tap_key(KEY_E)
	await ctx.physics_frames(5)
	ctx.check(gigi.get_gadget_slot().get_gadget() == null, "An empty cannon should not leave the stage with her")


func test_a_knock_out_loses_it_but_a_pit_does_not(ctx: TestContext) -> void:
	var room: Node = await _room(ctx)
	var gigi: Sister = room.get_node("Gigi")
	var party: Party = room.get_node("Party")
	gigi.get_gadget_slot().take(KIND)
	party.fall_into_pit()
	await ctx.physics_frames(3)
	ctx.check(gigi.get_gadget_slot().get_gadget() != null, "A pit fall she survives should not cost it")
	gigi.get_health().take_damage(10)
	await ctx.physics_frames(3)
	ctx.check(gigi.get_gadget_slot().get_gadget() == null, "A knock-out should lose it")


func test_same_kind_refills_and_another_replaces(ctx: TestContext) -> void:
	var room: Node = await _room(ctx)
	var gigi: Sister = room.get_node("Gigi")
	var slot: GadgetSlot = gigi.get_gadget_slot()
	slot.take(KIND)
	var pickup: GadgetPickup = _pickup(room, gigi.global_position)
	await ctx.physics_frames(4)
	ctx.check(not pickup.is_taken(), "With a full one she should leave it")
	slot.get_gadget().uses_left = 2
	await ctx.physics_frames(4)
	ctx.check(pickup.is_taken() and slot.get_gadget().uses_left == 5, "The same kind should refill it")
	var other: GadgetKind = KIND.duplicate()
	other.max_uses = 3
	ctx.check(slot.take(other), "Another kind should be taken")
	await ctx.physics_frames(2)
	ctx.check(slot.get_gadget().kind == other and slot.get_gadget().uses_left == 3, "It should replace the old one")
	var carried: Array[Node] = gigi.get_children().filter(func(n: Node) -> bool: return n is Gadget)
	ctx.check(carried.size() == 1, "She should carry one gadget, got %d" % carried.size())


func test_a_team_wipe_brings_the_pickup_back(ctx: TestContext) -> void:
	var room: Node = await _room(ctx)
	var gigi: Sister = room.get_node("Gigi")
	var party: Party = room.get_node("Party")
	var pickup: GadgetPickup = _pickup(room, gigi.global_position)
	await ctx.physics_frames(3)
	ctx.check(pickup.is_taken(), "She should take it")
	pickup.position = Vector2(400, 40)
	for sister in party.members:
		sister.get_health().take_damage(10)
	await ctx.physics_frames(int(party.respawn_delay * 60.0) + 20)
	ctx.check(not pickup.is_taken() and pickup.visible, "It should be back")
	ctx.check(gigi.get_gadget_slot().get_gadget() == null, "Nobody should still carry one")


func test_the_hint_names_the_button_until_it_is_used(ctx: TestContext) -> void:
	var room: Node = await _room(ctx)
	var gigi: Sister = room.get_node("Gigi")
	var hint: GadgetHint = room.get_node("HealthHud/GadgetHint")
	ctx.check(not hint.visible, "No gadget, no hint")
	gigi.get_gadget_slot().take(KIND)
	await _redraw(ctx)
	ctx.check(hint.visible and hint.text.contains("CANNON ARM") and hint.text.ends_with(" I"), "It should name the cannon and its key, got %s" % hint.text)
	await ctx.tap_key(KEY_I)
	await _redraw(ctx)
	ctx.check(not hint.visible, "It should go once the cannon is fired")


func test_every_button_has_its_own_job(ctx: TestContext) -> void:
	InputBindings.bind_keyboard(0)
	InputBindings.add_joypad(0, 0)
	var seen: Dictionary = {}
	for action in InputBindings.ACTIONS:
		for event in InputMap.action_get_events(InputBindings.action_name(0, action)):
			var label: String = event.as_text()
			ctx.check(not seen.has(label), "%s should not do both %s and %s" % [label, seen.get(label), action])
			seen[label] = action
	ctx.joy_button(0, JOY_BUTTON_Y, true)
	await ctx.physics_frames(1)
	ctx.check(Input.is_action_pressed(&"p1_gadget"), "Y should use the gadget")
	ctx.joy_button(0, JOY_BUTTON_Y, false)
