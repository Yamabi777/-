class_name UiTheme
extends RefCounted
## Единая дизайн-система игры «Отрадная — Центр»:
## строгий тёмно-графитовый минимализм + приглушённый золотисто-латунный акцент.

const BG_DEEP := Color(0.039, 0.047, 0.055, 1.0)
const BG_OVERLAY := Color(0.020, 0.025, 0.032, 0.76)
const BG_PANEL := Color(0.063, 0.075, 0.088, 0.94)
const BG_HUD := Color(0.047, 0.057, 0.068, 0.78)
const BG_CARD := Color(0.078, 0.094, 0.110, 0.94)
const BG_CARD_HOVER := Color(0.112, 0.132, 0.152, 0.98)
const BG_CARD_ACTIVE := Color(0.135, 0.125, 0.098, 0.98)
const BG_INPUT := Color(0.045, 0.055, 0.066, 0.96)

const BORDER_SUBTLE := Color(0.24, 0.28, 0.32, 0.55)
const BORDER_PANEL := Color(0.32, 0.35, 0.38, 0.50)
const BORDER_GOLD := Color(0.84, 0.71, 0.42, 0.85)
const BORDER_GOLD_SOFT := Color(0.84, 0.71, 0.42, 0.38)

const GOLD := Color(0.88, 0.74, 0.42, 1.0)
const GOLD_BRIGHT := Color(0.96, 0.84, 0.54, 1.0)
const GOLD_DARK := Color(0.68, 0.55, 0.28, 1.0)

const TEXT_MAIN := Color(0.94, 0.93, 0.90, 1.0)
const TEXT_SOFT := Color(0.76, 0.79, 0.81, 1.0)
const TEXT_MUTED := Color(0.54, 0.58, 0.62, 1.0)
const TEXT_DARK := Color(0.07, 0.06, 0.04, 1.0)

const DANGER_BG := Color(0.17, 0.08, 0.08, 0.94)
const DANGER_BG_HOVER := Color(0.26, 0.10, 0.10, 0.98)
const DANGER_BORDER := Color(0.74, 0.30, 0.28, 0.75)
const DANGER_TEXT := Color(0.98, 0.82, 0.80, 1.0)

const OK_COLOR := Color(0.50, 0.86, 0.64, 1.0)


static func box(bg: Color, border: Color = BORDER_SUBTLE, bw: int = 1, radius: int = 8, pad_x: int = 12, pad_y: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func box_accent_left(bg: Color, accent: Color, left_w: int = 3, border: Color = BORDER_SUBTLE, radius: int = 6, pad_x: int = 14, pad_y: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_width_left = left_w
	if left_w >= 3:
		sb.border_color = accent
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func style_primary_btn(b: Button, fs: int = 17, radius: int = 8) -> void:
	b.add_theme_font_size_override("font_size", fs)
	b.add_theme_color_override("font_color", TEXT_DARK)
	b.add_theme_color_override("font_hover_color", Color(0.03, 0.03, 0.02))
	b.add_theme_color_override("font_pressed_color", TEXT_DARK)
	b.add_theme_color_override("font_disabled_color", Color(0.45, 0.45, 0.45))
	b.add_theme_stylebox_override("normal", box(GOLD, GOLD_BRIGHT, 1, radius, 16, 10))
	b.add_theme_stylebox_override("hover", box(GOLD_BRIGHT, Color(1.0, 0.94, 0.72), 1, radius, 16, 10))
	b.add_theme_stylebox_override("pressed", box(GOLD_DARK, GOLD, 1, radius, 16, 10))
	b.add_theme_stylebox_override("focus", box(GOLD, GOLD_BRIGHT, 1, radius, 16, 10))
	b.add_theme_stylebox_override("disabled", box(Color(0.14, 0.16, 0.18), BORDER_SUBTLE, 1, radius, 16, 10))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_secondary_btn(b: Button, fs: int = 13, radius: int = 6, pad_x: int = 12, pad_y: int = 6) -> void:
	b.add_theme_font_size_override("font_size", fs)
	b.add_theme_color_override("font_color", TEXT_MAIN)
	b.add_theme_color_override("font_hover_color", GOLD_BRIGHT)
	b.add_theme_color_override("font_pressed_color", GOLD)
	b.add_theme_color_override("font_disabled_color", TEXT_MUTED)
	b.add_theme_stylebox_override("normal", box(BG_CARD, BORDER_SUBTLE, 1, radius, pad_x, pad_y))
	b.add_theme_stylebox_override("hover", box(BG_CARD_HOVER, BORDER_GOLD, 1, radius, pad_x, pad_y))
	b.add_theme_stylebox_override("pressed", box(BG_CARD_ACTIVE, GOLD, 1, radius, pad_x, pad_y))
	b.add_theme_stylebox_override("focus", box(BG_CARD, BORDER_GOLD_SOFT, 1, radius, pad_x, pad_y))
	b.add_theme_stylebox_override("disabled", box(Color(0.055, 0.064, 0.074), Color(0.18, 0.20, 0.22, 0.45), 1, radius, pad_x, pad_y))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_danger_btn(b: Button, fs: int = 13, radius: int = 6) -> void:
	b.add_theme_font_size_override("font_size", fs)
	b.add_theme_color_override("font_color", DANGER_TEXT)
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.90, 0.88))
	b.add_theme_color_override("font_pressed_color", DANGER_TEXT)
	b.add_theme_stylebox_override("normal", box(DANGER_BG, DANGER_BORDER, 1, radius, 14, 7))
	b.add_theme_stylebox_override("hover", box(DANGER_BG_HOVER, Color(0.95, 0.42, 0.38), 1, radius, 14, 7))
	b.add_theme_stylebox_override("pressed", box(Color(0.13, 0.06, 0.06), DANGER_BORDER, 1, radius, 14, 7))
	b.add_theme_stylebox_override("focus", box(DANGER_BG, DANGER_BORDER, 1, radius, 14, 7))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_line_edit(le: LineEdit, fs: int = 12) -> void:
	le.add_theme_font_size_override("font_size", fs)
	le.add_theme_color_override("font_color", TEXT_MAIN)
	le.add_theme_color_override("font_placeholder_color", TEXT_MUTED)
	le.add_theme_color_override("caret_color", GOLD_BRIGHT)
	le.add_theme_stylebox_override("normal", box(BG_INPUT, BORDER_SUBTLE, 1, 6, 10, 6))
	le.add_theme_stylebox_override("focus", box(BG_INPUT, BORDER_GOLD, 1, 6, 10, 6))
	le.add_theme_stylebox_override("read_only", box(Color(0.04, 0.048, 0.056, 0.6), Color(0.18, 0.20, 0.22, 0.4), 1, 6, 10, 6))


static func build_tabs_theme() -> Theme:
	var t := Theme.new()
	t.set_stylebox("panel", "TabContainer", box(Color(0.052, 0.062, 0.074, 0.94), BORDER_SUBTLE, 1, 8, 12, 10))
	t.set_stylebox("tab_selected", "TabContainer", box(BG_CARD_ACTIVE, BORDER_GOLD, 1, 6, 18, 7))
	t.set_stylebox("tab_unselected", "TabContainer", box(Color(0.050, 0.060, 0.070, 0.8), Color(0.20, 0.23, 0.26, 0.4), 1, 6, 18, 7))
	t.set_stylebox("tab_hovered", "TabContainer", box(BG_CARD_HOVER, BORDER_GOLD_SOFT, 1, 6, 18, 7))
	t.set_color("font_selected_color", "TabContainer", GOLD_BRIGHT)
	t.set_color("font_unselected_color", "TabContainer", TEXT_SOFT)
	t.set_color("font_hovered_color", "TabContainer", TEXT_MAIN)
	t.set_font_size("font_size", "TabContainer", 13)
	t.set_color("font_color", "CheckBox", TEXT_MAIN)
	t.set_color("font_hover_color", "CheckBox", GOLD_BRIGHT)
	t.set_color("font_pressed_color", "CheckBox", TEXT_MAIN)
	var empty_sb := StyleBoxEmpty.new()
	empty_sb.content_margin_left = 4
	empty_sb.content_margin_right = 8
	empty_sb.content_margin_top = 4
	empty_sb.content_margin_bottom = 4
	t.set_stylebox("normal", "CheckBox", empty_sb)
	t.set_stylebox("hover", "CheckBox", empty_sb)
	t.set_stylebox("pressed", "CheckBox", empty_sb)
	t.set_stylebox("hover_pressed", "CheckBox", empty_sb)
	t.set_stylebox("focus", "CheckBox", empty_sb)
	t.set_stylebox("normal", "Button", box(BG_CARD, BORDER_SUBTLE, 1, 6, 12, 6))
	t.set_stylebox("hover", "Button", box(BG_CARD_HOVER, BORDER_GOLD, 1, 6, 12, 6))
	t.set_stylebox("pressed", "Button", box(BG_CARD_ACTIVE, GOLD, 1, 6, 12, 6))
	t.set_stylebox("focus", "Button", box(BG_CARD, BORDER_GOLD_SOFT, 1, 6, 12, 6))
	t.set_color("font_color", "Button", TEXT_MAIN)
	t.set_color("font_hover_color", "Button", GOLD_BRIGHT)
	t.set_stylebox("normal", "LineEdit", box(BG_INPUT, BORDER_SUBTLE, 1, 6, 10, 6))
	t.set_stylebox("focus", "LineEdit", box(BG_INPUT, BORDER_GOLD, 1, 6, 10, 6))
	t.set_color("font_color", "LineEdit", TEXT_MAIN)
	t.set_color("font_placeholder_color", "LineEdit", TEXT_MUTED)
	return t
