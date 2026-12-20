class_name OGKCameraShake2D
extends Camera2D
## Trauma-based screen shake that only processes while shaking.
##
## Shake strength is [code]trauma²[/code], so small hits feel subtle and big
## hits feel big. Disable it via [member shake_enabled] for reduced-motion players.

@export var shake_enabled: bool = true
@export var max_offset: Vector2 = Vector2(22.0, 16.0)
@export var max_roll: float = 0.03
## Trauma lost per second.
@export var decay: float = 1.6

var trauma: float = 0.0

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	ignore_rotation = false
	set_process(false)


## Adds [param amount] (0..1) trauma and starts shaking.
func add_trauma(amount: float) -> void:
	if not shake_enabled or amount <= 0.0:
		return
	trauma = minf(trauma + amount, 1.0)
	set_process(true)


## Stops shaking immediately.
func stop_shake() -> void:
	trauma = 0.0
	offset = Vector2.ZERO
	rotation = 0.0
	set_process(false)


func _process(delta: float) -> void:
	trauma = maxf(trauma - decay * delta, 0.0)
	if trauma <= 0.0:
		stop_shake()
		return
	var strength := trauma * trauma
	offset = Vector2(
		max_offset.x * strength * _rng.randf_range(-1.0, 1.0), max_offset.y * strength * _rng.randf_range(-1.0, 1.0)
	)
	rotation = max_roll * strength * _rng.randf_range(-1.0, 1.0)
