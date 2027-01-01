class_name Party
extends Node
## The sisters one player controls. Exactly one is on stage at a time; the
## swap buttons hand control to the next or previous sister, who appears in
## place and keeps the momentum (even mid-jump).
##
## Each sister has her own health. A knocked-out sister drops out: the next
## sister still standing takes over, and swaps skip her. When all of them
## are down, the team respawns at full health at the last Checkpoint
## reached (or where the active sister started).
##
## Place this node after the sisters, so that it can start with the level.

signal swapped(from: Sister, to: Sister)
signal member_down(sister: Sister)
signal team_respawned

@export var members: Array[Sister] = []
@export var player_index: int = 0
## Who is on stage first: her place in `members`.
@export var first_member: int = 0
## Minimum seconds between swaps, so mashing the button doesn't flicker.
@export var swap_cooldown: float = 0.2
## How long a sister is safe after taking over from a knocked-out one.
@export var handover_invulnerable_time: float = 1.0
## Pause after the last sister falls, so her knock-out is seen before the
## camera cuts to the checkpoint.
@export var respawn_delay: float = 0.6
## How long the team is safe after a respawn.
@export var respawn_invulnerable_time: float = 1.5

## Where the team respawns: the last checkpoint, else the start.
var respawn_point: Vector2 = Vector2.ZERO

var _active_index: int = 0
var _input: PlayerInput = null
var _cooldown_timer: float = 0.0
var _checkpoint: Checkpoint = null


func _ready() -> void:
	for sister in members:
		# A sister added in an inherited scene gets ready after this node,
		# wherever she is placed.
		if not sister.is_node_ready():
			await sister.ready
	_active_index = clampi(first_member, 0, members.size() - 1)
	_input = PlayerManager.get_input(player_index)
	for i in members.size():
		members[i].set_active(i == _active_index)
		members[i].get_health().died.connect(_on_member_down.bind(members[i]))
	get_active().input = _input
	respawn_point = get_active().global_position
	# Checkpoints may come after this node in the scene.
	_connect_checkpoints.call_deferred()


func get_active() -> Sister:
	return members[_active_index]


func is_down(sister: Sister) -> bool:
	return sister.get_health().is_dead()


func _physics_process(delta: float) -> void:
	_cooldown_timer -= delta
	if _input == null or members.size() < 2 or _cooldown_timer > 0.0:
		return
	if _input.is_swap_next_just_pressed():
		swap_by(1)
	elif _input.is_swap_prev_just_pressed():
		swap_by(-1)


## Hands control to the next sister still standing, `step` (1 or -1) at a
## time along the roster, wrapping around. Does nothing if no one else is, or
## if she is sliding under something too low for the next one to stand.
func swap_by(step: int) -> void:
	if not get_active().has_headroom():
		return
	var index: int = _next_standing(step)
	if index != _active_index:
		_hand_over(index)


## Sends the active sister back to the respawn point, e.g. after a pit.
func return_to_checkpoint() -> void:
	get_active().arrive_at(respawn_point, handover_invulnerable_time)


## Falling out of the stage costs the active sister 1 health and puts the
## team back at the checkpoint.
func fall_into_pit() -> void:
	fall_back_to(respawn_point)


## The same, but back to a place of its own instead of the checkpoint, e.g.
## the edge she fell from.
func fall_back_to(at: Vector2) -> void:
	get_active().get_health().take_damage(1)
	if not is_down(get_active()):
		get_active().arrive_at(at, handover_invulnerable_time)


func respawn_team() -> void:
	for sister in members:
		sister.get_health().restore()
	get_active().set_active(true)
	get_active().input = _input
	get_active().arrive_at(respawn_point, respawn_invulnerable_time)
	get_tree().call_group(GadgetPickup.GROUP, &"restore")
	team_respawned.emit()


func _repair_team(post: RepairPost) -> void:
	var hurt: Array[Sister] = members.filter(func(sister: Sister) -> bool:
		return sister.get_health().health < sister.get_health().max_health)
	for sister in hurt:
		sister.get_health().restore()
	if not hurt.is_empty():
		post.repaired.emit()


func _next_standing(step: int) -> int:
	for offset in range(1, members.size()):
		var index: int = posmod(_active_index + step * offset, members.size())
		if not is_down(members[index]):
			return index
	return _active_index


func _hand_over(index: int) -> void:
	var from: Sister = get_active()
	_active_index = index
	var to: Sister = get_active()
	to.set_active(true)
	to.take_over_from(from)
	from.set_active(false)
	to.input = _input
	_cooldown_timer = swap_cooldown
	swapped.emit(from, to)


func _on_member_down(sister: Sister) -> void:
	member_down.emit(sister)
	if sister != get_active():
		return
	var index: int = _next_standing(1)
	if index == _active_index:
		_respawn_after_delay()
		return
	_hand_over(index)
	# She arrives where her sister fell, so give her a moment to get clear.
	get_active().get_hurtbox().make_invulnerable(handover_invulnerable_time)


func _respawn_after_delay() -> void:
	get_active().set_active(false)
	# Counts game time, so it holds while the game is paused.
	await get_tree().create_timer(respawn_delay, false).timeout
	respawn_team()


func _connect_checkpoints() -> void:
	for node in get_tree().get_nodes_in_group(Checkpoint.GROUP):
		var checkpoint := node as Checkpoint
		checkpoint.reached.connect(_on_checkpoint_reached)


func _on_checkpoint_reached(checkpoint: Checkpoint, sister: Sister) -> void:
	if sister != get_active():
		return
	if checkpoint is RepairPost:
		_repair_team(checkpoint)
	if checkpoint == _checkpoint:
		return
	if _checkpoint:
		_checkpoint.set_lit(false, Color.WHITE)
	_checkpoint = checkpoint
	respawn_point = checkpoint.get_respawn_position()
	checkpoint.set_lit(true, sister.signature_color)
