class_name Projectile
extends Area2D
## Straight-flying projectile (shuriken, an enemy's pellet). Damages the
## first Hurtbox it touches (when its collision mask includes that layer).
## Only the level itself (the world layer) stops it otherwise: characters are
## hit through their hurtboxes, so an invulnerable sister lets it pass.
## Disappears on a hit or when it leaves the screen.

const IMPACT_SPARK_SCENE: PackedScene = preload("res://scenes/vfx/impact_spark.tscn")

@export var speed: float = 360.0
## Safety net in case the shot never leaves the screen or hits anything.
@export var max_lifetime: float = 2.0
@export var damage: int = 1
## Which attack this is (e.g. &"shuriken"); see Hitbox.attack.
@export var attack: StringName = &""
## Screen-shake trauma added when the shot hits something (0 to disable).
@export_range(0.0, 1.0) var impact_shake: float = 0.5
## Flies on after a hit that destroys what it hit.
@export var pierces_destroyed: bool = false

## Which way it flies (a unit vector). Set before adding to the tree.
var direction: Vector2 = Vector2.RIGHT

var _age: float = 0.0

@onready var _screen_notifier: VisibleOnScreenNotifier2D = $VisibleOnScreenNotifier2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	_screen_notifier.screen_exited.connect(queue_free)


func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	_age += delta
	if _age >= max_lifetime:
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	var hurtbox := area as Hurtbox
	if hurtbox == null:
		return
	if hurtbox.try_block(global_position, attack):
		_impact()
		return
	if not hurtbox.receive_hit(damage, global_position, attack):
		return
	if pierces_destroyed and hurtbox.health and hurtbox.health.is_dead():
		_spawn_impact_spark()
		return
	_impact()


func _on_body_entered(body: Node2D) -> void:
	var object := body as CollisionObject2D
	if object and not object.collision_layer & 1:
		return  # A character's body; its hurtbox decides.
	_impact()


func _impact() -> void:
	_spawn_impact_spark()
	ShakeCamera.shake(get_tree(), impact_shake)
	queue_free()


func _spawn_impact_spark() -> void:
	var spark: CPUParticles2D = IMPACT_SPARK_SCENE.instantiate()
	# Sparks fly back toward the shooter.
	spark.direction = -direction
	# Sibling of the shot, positioned in world space, so it outlives the shot.
	spark.top_level = true
	get_parent().add_child(spark)
	spark.global_position = global_position
