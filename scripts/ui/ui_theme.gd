class_name UITheme
extends RefCounted


static func build_korean_theme() -> Theme:
	var theme := Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Malgun Gothic", "맑은 고딕", "NanumGothic", "Noto Sans KR", "Segoe UI"])
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	theme.default_font = font
	theme.default_font_size = 15

	# Button styling
	var btn_normal := make_box(Color(0.14, 0.12, 0.22, 0.96), Color(0.45, 0.42, 0.65, 0.8), 2, 8)
	var btn_hover := make_box(Color(0.22, 0.18, 0.34, 1.0), Color(0.95, 0.72, 0.35, 1.0), 2, 8)
	var btn_pressed := make_box(Color(0.10, 0.08, 0.16, 1.0), Color(0.95, 0.72, 0.35, 1.0), 2, 8)
	var btn_disabled := make_box(Color(0.10, 0.09, 0.14, 0.6), Color(0.25, 0.24, 0.32, 0.5), 1, 8)

	theme.set_stylebox("normal", "Button", btn_normal)
	theme.set_stylebox("hover", "Button", btn_hover)
	theme.set_stylebox("pressed", "Button", btn_pressed)
	theme.set_stylebox("disabled", "Button", btn_disabled)
	theme.set_color("font_color", "Button", Color(0.96, 0.96, 0.98))
	theme.set_color("font_hover_color", "Button", Color(1.0, 0.94, 0.72))
	theme.set_color("font_color", "Label", Color(0.94, 0.94, 0.97))

	return theme


static func make_box(bg: Color, border: Color = Color.TRANSPARENT, border_w: int = 0, radius: int = 6, pad_x: int = 8, pad_y: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = border_w
	sb.border_width_right = border_w
	sb.border_width_top = border_w
	sb.border_width_bottom = border_w
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb
