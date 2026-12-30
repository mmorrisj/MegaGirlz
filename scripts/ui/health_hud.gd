class_name HealthHud
extends CanvasLayer
## Top-left health display: one row of pips per sister, in her color. The
## active sister's row is bright with a marker; a knocked-out sister's row
## is dimmed. A sister carrying a gadget shows it right of her pips, with a
## dot for each use left. Drawn in code, in pixels, on its own canvas layer so it stays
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

@onready var _gadget_hint: GadgetHint = $GadgetHint


func _ready() -> void:
	_canvas = Node2D.new()
	_canvas.name = "Pips"
	add_child(_canvas)
	_canvas.draw.connect(_draw_pips)


func _process(_delta: float) -> void:
	_canvas.queue_redraw()
	if party:
		_gadget_hint.update_for(party.get_active())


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
		var gadget: Gadget = sister.get_gadget_slot().get_gadget()
		if gadget:
			var gadget_x: float = origin.x + health.max_health * (pip_size.x + pip_gap) + 4.0
			_draw_gadget(gadget, Vector2(gadget_x, y), sister.signature_color, brightness)


func _draw_gadget(gadget: Gadget, at: Vector2, color: Color, brightness: float) -> void:
	var icon: PackedStringArray = gadget.kind.small_icon
	var glow: Color = color * brightness
	glow.a = 1.0
	var steel := Color(0.8, 0.84, 0.9) * minf(brightness, 1.0)
	steel.a = 1.0
	GadgetKind.draw_icon(_canvas, icon, at, steel, glow)
	for use in gadget.kind.max_uses:
		var dot := Rect2(at + Vector2(icon[0].length() + 2 + use * 3, 1), Vector2(2, 2))
		_canvas.draw_rect(dot, glow if use < gadget.uses_left else empty_color)
