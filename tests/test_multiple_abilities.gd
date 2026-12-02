extends RefCounted
## A sister can hold several SisterAbility children (e.g. Lucy's double jump
## plus a rope). Each hook asks the abilities in child order.


class StubAbility:
	extends SisterAbility

	var moves: bool = false
	var air_jumps: bool = false
	var attacks: bool = false
	var animation: StringName = &""
	var movement_calls: int = 0
	var air_jump_calls: int = 0
	var attack_calls: int = 0
	var cancelled: bool = false

	func process_movement(_delta: float) -> bool:
		movement_calls += 1
		return moves

	func try_air_jump() -> bool:
		air_jump_calls += 1
		return air_jumps

	func try_attack() -> bool:
		attack_calls += 1
		return attacks

	func get_animation_override() -> StringName:
		return animation

	func cancel() -> void:
		cancelled = true


## Adds a fresh sister with two stub abilities to the test room. Abilities
## are registered when the sister enters the tree, so they go in first.
func _sister_with_two_abilities(ctx: TestContext) -> Sister:
	var room: Node = ctx.load_room()
	var sister: Sister = load("res://scenes/characters/sister.tscn").instantiate()
	var first := StubAbility.new()
	first.name = "First"
	var second := StubAbility.new()
	second.name = "Second"
	sister.add_child(first)
	sister.add_child(second)
	sister.position = Vector2(240, 200)
	room.add_child(sister)
	return sister


func test_both_abilities_run_until_one_takes_over_movement(ctx: TestContext) -> void:
	var sister: Sister = _sister_with_two_abilities(ctx)
	var first: StubAbility = sister.get_node("First")
	var second: StubAbility = sister.get_node("Second")
	await ctx.physics_frames(3)
	ctx.check(first.movement_calls > 0 and second.movement_calls > 0, "Every ability should get its movement step")
	first.moves = true
	var calls_before: int = second.movement_calls
	await ctx.physics_frames(3)
	ctx.check(second.movement_calls == calls_before, "While the first ability controls movement, later ones should wait")


func test_first_animation_override_wins(ctx: TestContext) -> void:
	var sister: Sister = _sister_with_two_abilities(ctx)
	var first: StubAbility = sister.get_node("First")
	var second: StubAbility = sister.get_node("Second")
	second.animation = &"slide"
	ctx.check(sister.get_ability_animation() == &"slide", "A later ability's animation should show when earlier ones have none")
	first.animation = &"dash"
	ctx.check(sister.get_ability_animation() == &"dash", "The first ability's animation should win")


func test_attack_goes_to_the_ability_that_handles_it(ctx: TestContext) -> void:
	var sister: Sister = _sister_with_two_abilities(ctx)
	var first: StubAbility = sister.get_node("First")
	var second: StubAbility = sister.get_node("Second")
	second.attacks = true
	sister.input = PlayerManager.get_input(0)
	await ctx.physics_frames(10)
	await ctx.tap_key(KEY_J)
	ctx.check(first.attack_calls == 1 and second.attack_calls == 1, "Both abilities should be offered the attack, in order")
	ctx.check(not sister.is_attacking(), "A handled attack should replace the normal attack")


func test_air_jump_goes_to_the_ability_that_handles_it(ctx: TestContext) -> void:
	var sister: Sister = _sister_with_two_abilities(ctx)
	var first: StubAbility = sister.get_node("First")
	var second: StubAbility = sister.get_node("Second")
	first.air_jumps = true
	sister.input = PlayerManager.get_input(0)
	await ctx.physics_frames(10)
	await ctx.tap_key(KEY_SPACE, 12)
	await ctx.tap_key(KEY_SPACE)
	ctx.check(first.air_jump_calls >= 1, "The first ability should be offered the air jump")
	ctx.check(second.air_jump_calls == 0, "Once one ability air-jumps, later ones should not be asked")


func test_swapping_out_cancels_every_ability(ctx: TestContext) -> void:
	var sister: Sister = _sister_with_two_abilities(ctx)
	var first: StubAbility = sister.get_node("First")
	var second: StubAbility = sister.get_node("Second")
	sister.set_active(false)
	ctx.check(first.cancelled and second.cancelled, "Leaving the stage should cancel every ability")
