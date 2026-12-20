class_name FoldbackFxLayer
extends Node2D
## Pooled particle bursts and floating score popups (no runtime instancing).

const L := preload("res://examples/foldback/scripts/view/foldback_layout.gd")
const POPUP_SECONDS := 0.7
const POPUP_RISE := 90.0
## kind -> [color, particle size scale, speed]
const BURSTS := {
	&"gem": [L.COLOR_GEM, 0.8, 260.0],
	&"fold": [L.COLOR_ACTIVE, 0.6, 180.0],
	&"shield": [L.COLOR_SHIELD, 1.0, 300.0],
	&"death": [L.COLOR_HAZARD, 1.6, 520.0],
}
const BASE_SIZE_MIN := 4.0
const BASE_SIZE_MAX := 9.0

var reduced_motion: bool = false

var _particles: OGKObjectPool
var _popups: OGKObjectPool


func _ready() -> void:
	_particles = OGKObjectPool.new(_make_particles, self, 6, 16)
	_popups = OGKObjectPool.new(_make_popup, self, 4, 12)


## Emits a burst of [param kind] (see [constant BURSTS]) at [param at].
func burst(kind: StringName, at: Vector2) -> void:
	var spec: Array = BURSTS[kind]
	var p := _particles.acquire() as CPUParticles2D
	p.position = at
	p.color = spec[0]
	var size_scale: float = spec[1] * (0.6 if reduced_motion else 1.0)
	p.scale_amount_min = BASE_SIZE_MIN * size_scale
	p.scale_amount_max = BASE_SIZE_MAX * size_scale
	p.initial_velocity_min = float(spec[2]) * 0.4
	p.initial_velocity_max = float(spec[2])
	p.restart()
	get_tree().create_timer(p.lifetime + 0.1, false).timeout.connect(_particles.release.bind(p))


## Shows rising text such as "+20" or "CLUTCH!".
func popup(text: String, at: Vector2, color: Color = Color.WHITE) -> void:
	var label := _popups.acquire() as Label
	label.text = text
	label.modulate = color
	label.position = at - Vector2(150, 40)
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "position:y", label.position.y - POPUP_RISE, POPUP_SECONDS).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, POPUP_SECONDS).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(_popups.release.bind(label))


func clear() -> void:
	_particles.release_all()
	_popups.release_all()


static func _make_particles() -> Node:
	var p := CPUParticles2D.new()
	p.emitting = false
	p.one_shot = true
	p.amount = 28
	p.lifetime = 0.55
	p.explosiveness = 1.0
	p.spread = 180.0
	p.gravity = Vector2.ZERO
	p.damping_min = 300.0
	p.damping_max = 500.0
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	return p


static func _make_popup() -> Node:
	var label := Label.new()
	label.size = Vector2(300, 80)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 40)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("outline_size", 8)
	return label
