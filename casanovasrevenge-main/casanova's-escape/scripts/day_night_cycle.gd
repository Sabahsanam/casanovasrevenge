## DayNightCycle — attach to a Node in the scene (not the DirectionalLight itself).
## Expects siblings named "DirectionalLight3D" and "WorldEnvironment" under the same parent.
extends Node

# ── Tunables ──────────────────────────────────────────────────────────────────
## Full day length in real seconds (default 5 minutes)
@export var day_duration_seconds: float = 300.0

## Start time as a fraction of the day (0.0=midnight, 0.25=sunrise, 0.5=noon, 0.75=sunset)
@export var start_time: float = 0.25

# ── State ─────────────────────────────────────────────────────────────────────
## Current time, 0.0–1.0 (fraction of a full day)
var time_of_day: float = 0.0

signal phase_changed(phase: String)

# Phase thresholds (start of each phase)
const PHASES := [
	[0.0,  "Night"],
	[0.2,  "Sunrise"],
	[0.3,  "Day"],
	[0.7,  "Sunset"],
	[0.8,  "Night"],
]

var _current_phase: String = ""
var _sun:    DirectionalLight3D
var _env:    WorldEnvironment


func _ready() -> void:
	add_to_group("day_night_cycle")
	_sun = get_parent().get_node_or_null("DirectionalLight3D")
	_env = get_parent().get_node_or_null("WorldEnvironment")
	time_of_day = start_time
	_apply(time_of_day)


func _process(delta: float) -> void:
	time_of_day = fmod(time_of_day + delta / day_duration_seconds, 1.0)
	_apply(time_of_day)


# ── Core update ───────────────────────────────────────────────────────────────

func _apply(t: float) -> void:
	_update_sun(t)
	_update_sky(t)
	_update_phase(t)


func _update_sun(t: float) -> void:
	if _sun == null:
		return
	# Rotate around the X axis: 0=midnight (below), 0.5=noon (overhead)
	# angle_degrees: -90 at midnight, +90 at noon
	var angle_deg: float = (t * 360.0) - 90.0
	_sun.rotation_degrees.x = angle_deg

	# Energy: full at noon, zero at night
	var noon_dist: float = abs(t - 0.5)           # 0 at noon, 0.5 at midnight
	_sun.light_energy = clamp(1.0 - noon_dist * 3.0, 0.0, 1.2)

	# Colour: warm orange near horizon, white midday
	var horizon_blend: float = clamp(1.0 - abs(noon_dist - 0.25) * 8.0, 0.0, 1.0)
	_sun.light_color = Color(1.0, lerp(1.0, 0.55, horizon_blend), lerp(1.0, 0.25, horizon_blend))


func _update_sky(t: float) -> void:
	if _env == null or _env.environment == null:
		return
	var env := _env.environment
	var sky_mat := env.sky.sky_material if env.sky else null
	if sky_mat == null or not sky_mat is ProceduralSkyMaterial:
		return
	var mat := sky_mat as ProceduralSkyMaterial

	# Sky top colour
	var sky_top: Color
	var sky_horizon: Color
	var noon_dist: float = abs(t - 0.5)

	if t >= 0.2 and t < 0.3:
		# Sunrise blend
		var p := (t - 0.2) / 0.1
		sky_top     = Color(0.05, 0.05, 0.2).lerp(Color(0.27, 0.47, 0.80), p)
		sky_horizon = Color(0.7, 0.3, 0.1).lerp(Color(0.6, 0.65, 0.7), p)
	elif t >= 0.3 and t < 0.7:
		# Daytime
		sky_top     = Color(0.27, 0.47, 0.80)
		sky_horizon = Color(0.6, 0.65, 0.7)
	elif t >= 0.7 and t < 0.8:
		# Sunset blend
		var p := (t - 0.7) / 0.1
		sky_top     = Color(0.27, 0.47, 0.80).lerp(Color(0.05, 0.05, 0.2), p)
		sky_horizon = Color(0.6, 0.65, 0.7).lerp(Color(0.6, 0.2, 0.05), p)
	else:
		# Night
		sky_top     = Color(0.02, 0.02, 0.08)
		sky_horizon = Color(0.04, 0.04, 0.12)

	mat.sky_top_color      = sky_top
	mat.sky_horizon_color  = sky_horizon
	mat.ground_horizon_color = sky_horizon.darkened(0.3)

	# Ambient light follows sky brightness
	env.ambient_light_energy = clamp(1.0 - noon_dist * 1.8, 0.08, 1.0)


func _update_phase(t: float) -> void:
	var new_phase: String = "Night"
	for entry in PHASES:
		if t >= entry[0]:
			new_phase = entry[1]
	if new_phase != _current_phase:
		_current_phase = new_phase
		phase_changed.emit(_current_phase)


func get_phase() -> String:
	return _current_phase


func get_time_of_day() -> float:
	return time_of_day


## Instantly jump to a specific time and apply all visual changes immediately.
func jump_to_time(t: float) -> void:
	time_of_day = clamp(t, 0.0, 1.0)
	_apply(time_of_day)
