class_name RingSwing
extends Node3D
## Зелёное кольцо-качели на подвесах: в кольцо можно сесть (группа "ring_seats").

const HOLE_R := 0.42
const OUTER_R := 0.62
const ROD_HALF := 0.26

var hang_len: float = 2.4
var occupied: bool = false
var facing: float = 0.0
var _angle: float = 0.0
var _vel: float = 0.0
var _phase: float = 0.0


func setup(hang: float, ring_mat: Material, rod_mat: Material, phase: float, face: float = 0.0) -> void:
	hang_len = hang
	_phase = phase
	facing = face
	add_to_group("ring_seats")
	var mb := MeshBatch.new()
	for sx in [-1.0, 1.0]:
		var x := float(sx) * ROD_HALF
		var bottom_y := -hang_len + sqrt(maxf(0.0, OUTER_R * OUTER_R - ROD_HALF * ROD_HALF))
		mb.add_beam(Vector3(x, 0.0, 0.0), Vector3(x, bottom_y, 0.0), 0.034, 0.034, rod_mat)
	var rods := MeshInstance3D.new()
	rods.name = "Rods"
	rods.mesh = mb.commit_mesh()
	add_child(rods)
	var torus := TorusMesh.new()
	torus.inner_radius = HOLE_R
	torus.outer_radius = OUTER_R
	torus.rings = 28
	torus.ring_segments = 12
	var ring := MeshInstance3D.new()
	ring.name = "Ring"
	ring.mesh = torus
	ring.material_override = ring_mat
	ring.position = Vector3(0.0, -hang_len, 0.0)
	ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	add_child(ring)


func _physics_process(delta: float) -> void:
	var t := float(Time.get_ticks_msec()) * 0.001
	if occupied:
		_vel += (-_angle * 2.1 + sin(t * 1.15 + _phase) * 0.10) * delta
	else:
		_vel += (-_angle * 1.25 + sin(t * 0.80 + _phase) * 0.035) * delta
	_vel *= pow(0.5, delta)
	_angle += _vel * delta
	_angle = clampf(_angle, -0.34, 0.34)
	rotation.x = _angle


func swing_kick(amount: float) -> void:
	_vel += amount


func seat_origin(hs: float) -> Vector3:
	var w := to_global(Vector3(0.0, -hang_len - HOLE_R + 0.04, 0.0))
	w.y -= 0.98 * hs
	return w


func seat_yaw() -> float:
	return global_rotation.y + facing
