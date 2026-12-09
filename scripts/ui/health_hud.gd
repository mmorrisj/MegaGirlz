class_name HealthHud
extends CanvasLayer
## Top-left health display: one row of pips per sister, in her color. The
## active sister's row is bright with a marker; a knocked-out sister's row
## is dimmed. Drawn in code, in pixels, on its own canvas layer so it stays
## put while the camera moves.

@export var party: Party
## Top-left corner of the first row, in pixels.
@export var origin: Vector2 = Vector2(10, 8)
@export var pip_size: Vector2 = Vector2(5, 4)
@export var pip_gap: float = 1.0
@export var row_gap: float = 3.0
@export var empty_color: Color = Color(0.12, 0.12, 0.16)
## Brightness of the active sister's pips (above 1.0 glows).
@export var active_brightness: float = 1.3
@export var inactive_brightness: float = 0.75

var _canvas: Node2D


func _ready() -> void:
	_canvas = Node2D.new()
	_canvas.name = "Pips"
	add_child(_canvas)
	_canvas.draw.connect(_draw_pips)


func _process(_delta: float) -> void:
	_canvas.queue_redraw()


func _draw_pips() -> void:
	if party == null:
		return
	var active: Sister = party.get_active()
	for row in party.members.size():
		var sister: Sister = party.members[row]
		var health: HealthComponent = sister.get_health()
		var y: float = origin.y + row * (pip_size.y + row_gap)
		var brightness: float = active_brightness if sister == active else inactive_brightness
		if health.is_dead():
			brightness = 0.3
		if sister == active:
			# Marker: a small arrow left of the active row.
			_canvas.draw_rect(Rect2(origin.x - 5.0, y + 1.0, 2.0, 2.0), sister.signature_color * active_brightness)
		for pip in health.max_health:
			var x: float = origin.x + pip * (pip_size.x + pip_gap)
			var color: Color = empty_color
			if pip < health.health:
				color = sister.signature_color * brightness
				color.a = 1.0
			_canvas.draw_rect(Rect2(Vector2(x, y), pip_size), color)
