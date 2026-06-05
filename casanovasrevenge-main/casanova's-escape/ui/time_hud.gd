## TimeHUD — small top-right overlay showing current time of day phase.
## Attach to a CanvasLayer node.
extends CanvasLayer

const PHASE_ICONS := {
	"Sunrise": "🌅",
	"Day":     "☀️",
	"Sunset":  "🌇",
	"Night":   "🌙",
}

var _label: Label
var _cycle_node: Node


func _ready() -> void:
	layer = 8   # below crosshair (5) — wait, above hotbar (10)? Let's use 12
	layer = 12
	_build_ui()


func _process(_delta: float) -> void:
	if _cycle_node == null:
		_cycle_node = get_tree().get_first_node_in_group("day_night_cycle")
	if _cycle_node == null:
		return

	var phase: String = _cycle_node.get_phase()
	var t: float      = _cycle_node.get_time_of_day()

	# Convert fraction to a 12-hour clock string (cosmetic only)
	var total_minutes: int = int(t * 24.0 * 60.0)
	var hour: int   = (total_minutes / 60) % 24
	var minute: int = total_minutes % 60
	var ampm: String = "AM" if hour < 12 else "PM"
	var display_hour: int = hour % 12
	if display_hour == 0:
		display_hour = 12
	var time_str: String = "%d:%02d %s" % [display_hour, minute, ampm]

	var icon: String = PHASE_ICONS.get(phase, "")
	_label.text = "%s  %s  %s" % [icon, phase, time_str]


func _build_ui() -> void:
	var panel := Panel.new()
	panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_left   = -210.0
	panel.offset_top    =   10.0
	panel.offset_right  =  -10.0
	panel.offset_bottom =   42.0
	# panel.mouse_filter  = Control.MOUSE_FILTER_IGNORE

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.55)
	style.set_corner_radius_all(6)
	style.set_expand_margin_all(0.0)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 14)
	_label.add_theme_color_override("font_color", Color.WHITE)
	#_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.text         = "..."
	panel.add_child(_label)
