extends OmniLight3D
## Лёгкое мерцание пламени вечного огня / фонарей.

@export var base_energy: float = 2.2
@export var flicker: float = 0.35
var _t: float = 0.0


func _process(delta: float) -> void:
	_t += delta
	light_energy = base_energy + sin(_t * 11.0) * flicker * 0.45 + sin(_t * 17.3 + 1.2) * flicker * 0.35 + sin(_t * 4.1) * flicker * 0.2
