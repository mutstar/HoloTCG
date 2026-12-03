class_name EmblemCanvas
extends Control

var entity_id: String = ""
var accent_color: Color = Color(0.5, 0.8, 1.0)
var secondary_color: Color = Color(0.2, 0.2, 0.3)
var portrait_texture: Texture2D = null
var is_enemy: bool = false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func setup(p_id: String, p_accent: Color, p_secondary: Color, p_portrait_path: String = "", p_enemy: bool = false) -> void:
	entity_id = p_id
	accent_color = p_accent
	secondary_color = p_secondary
	is_enemy = p_enemy
	portrait_texture = null

	var candidates: Array = []
	if p_portrait_path != "":
		candidates.append(p_portrait_path)
	if p_id != "":
		candidates.append("res://assets/portraits/%s.png" % p_id)
		candidates.append("res://assets/sprites/%s.png" % p_id)

	for path in candidates:
		if ResourceLoader.exists(String(path)):
			var res := ResourceLoader.load(String(path))
			if res is Texture2D:
				portrait_texture = res
				break
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 2.0 or h <= 2.0:
		return
	var cx := w * 0.5
	var cy := h * 0.5
	var r := minf(w, h) * 0.47

	# Stylized gothic crest frame behind sprite
	draw_circle(Vector2(cx, cy), r, Color(0.07, 0.06, 0.13, 0.95))
	draw_arc(Vector2(cx, cy), r, 0.0, TAU, 36, accent_color, maxf(3.0, r * 0.07), true)
	draw_arc(Vector2(cx, cy), r * 0.88, 0.0, TAU, 32, Color(secondary_color.r, secondary_color.g, secondary_color.b, 0.55), 1.5, true)

	if portrait_texture != null:
		var tw := float(portrait_texture.get_width())
		var th := float(portrait_texture.get_height())
		if tw > 0.0 and th > 0.0:
			var max_dim := minf(w, h) * 0.88
			var scale_f := minf(max_dim / tw, max_dim / th)
			var dw := tw * scale_f
			var dh := th * scale_f
			var rect := Rect2(cx - dw * 0.5, cy - dh * 0.5, dw, dh)
			draw_texture_rect(portrait_texture, rect, false)
		return

	# Fallback icon if no PNG sprite exists
	draw_circle(Vector2(cx, cy), r * 0.45, accent_color)
