class_name CharacterAnimLibrary
extends RefCounted
## Библиотека процедурных анимаций для общего гуманоидного скелета.
## Все клипы содержат полный набор костей, поэтому переключение состояний не оставляет «залипших» рук.

const BONE_NAMES := [
	"Root", "Hips", "Spine", "Chest", "Neck", "Head",
	"LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand",
	"RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand",
	"LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "LeftToes",
	"RightUpperLeg", "RightLowerLeg", "RightFoot", "RightToes",
	"Cloak1", "Cloak2", "Cloak3",
]
const BASE_HIPS_Y := 0.98
const CLIP_NAMES := [
	"idle", "walk", "run", "jump", "fall", "land", "wave", "dance",
	"emote_joy", "emote_sad", "emote_angry", "emote_surprise",
	"emote_laugh", "emote_greet", "emote_dance", "emote_bow",
]
const LOOP_CLIPS := ["idle", "walk", "run", "fall", "wave", "dance", "emote_greet", "emote_dance"]
static var _clips: Dictionary = {}


static func get_clips() -> Dictionary:
	if not _clips.is_empty():
		return _clips
	var meta := {
		"idle": [4.0, 25], "walk": [1.0, 25], "run": [0.64, 25], "jump": [0.58, 29],
		"fall": [0.85, 21], "land": [0.34, 21], "wave": [1.0, 25], "dance": [1.2, 31],
		"emote_joy": [2.8, 37], "emote_sad": [2.9, 29], "emote_angry": [2.5, 41],
		"emote_surprise": [2.1, 29], "emote_laugh": [2.9, 49], "emote_greet": [1.0, 25],
		"emote_dance": [1.2, 31], "emote_bow": [2.5, 31],
	}
	for clip_name in CLIP_NAMES:
		var info: Array = meta[clip_name]
		_clips[clip_name] = _build_clip(clip_name, float(info[0]), int(info[1]), LOOP_CLIPS.has(clip_name))
	return _clips


static func _sstep(a: float, b: float, x: float) -> float:
	var t := clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func _env(u: float, in_end: float, out_start: float, out_end: float = 1.0) -> float:
	return _sstep(0.0, in_end, u) * (1.0 - _sstep(out_start, out_end, u))


static func _r(p: Dictionary, b: String, x: float, y: float = 0.0, z: float = 0.0) -> void:
	p[b] = Vector3(x, y, z)


static func _rest(p: Dictionary) -> void:
	# Нейтральная стойка: руки чуть разведены, колени мягкие, спина прямая.
	_r(p, "LeftUpperArm", 0.02, 0.0, 0.095)
	_r(p, "RightUpperArm", 0.02, 0.0, -0.095)
	_r(p, "LeftLowerArm", 0.14, 0.0, 0.0)
	_r(p, "RightLowerArm", 0.14, 0.0, 0.0)
	_r(p, "LeftHand", 0.03, 0.0, 0.0)
	_r(p, "RightHand", 0.03, 0.0, 0.0)
	_r(p, "LeftUpperLeg", 0.0, 0.0, 0.025)
	_r(p, "RightUpperLeg", 0.0, 0.0, -0.025)
	_r(p, "LeftLowerLeg", -0.045, 0.0, 0.0)
	_r(p, "RightLowerLeg", -0.045, 0.0, 0.0)
	_r(p, "LeftFoot", 0.04, 0.0, -0.02)
	_r(p, "RightFoot", 0.04, 0.0, 0.02)
	p["Hips"] = Vector3.ZERO
	p["Spine"] = Vector3(-0.025, 0.0, 0.0)
	p["Chest"] = Vector3(0.02, 0.0, 0.0)
	p["Neck"] = Vector3(0.0, 0.0, 0.0)
	p["Head"] = Vector3(-0.01, 0.0, 0.0)
	_r(p, "Cloak1", -0.06, 0.0, 0.0)
	_r(p, "Cloak2", -0.04, 0.0, 0.0)
	_r(p, "Cloak3", -0.03, 0.0, 0.0)


static func _empty_pose() -> Dictionary:
	var p: Dictionary = {}
	for b in BONE_NAMES:
		p[b] = Vector3.ZERO
	return p


static func _pose(clip: String, t: float, length: float) -> Dictionary:
	var p := _empty_pose()
	_rest(p)
	var hips_pos := Vector3(0.0, BASE_HIPS_Y, 0.0)
	match clip:
		"idle":
			var ph := TAU * t / length
			var s := sin(ph)
			_r(p, "Spine", -0.025 + 0.022 * s, 0.0, 0.006 * sin(ph * 0.5))
			_r(p, "Chest", 0.02 + 0.022 * sin(ph - 0.35), 0.008 * sin(ph * 0.5 + 0.4), 0.010 * s)
			_r(p, "Neck", -0.018 * s, 0.02 * sin(ph * 0.5 + 0.3), 0.0)
			_r(p, "Head", -0.012 + 0.018 * sin(ph - 0.7), 0.045 * sin(ph * 0.5 + 0.5), 0.012 * sin(ph * 0.5))
			_r(p, "LeftShoulder", 0.0, 0.0, 0.028 * s)
			_r(p, "RightShoulder", 0.0, 0.0, -0.028 * s)
			_r(p, "LeftUpperArm", 0.02 + 0.03 * sin(ph - 0.4), 0.0, 0.095 + 0.025 * s)
			_r(p, "RightUpperArm", 0.02 + 0.03 * sin(ph - 0.4), 0.0, -0.095 - 0.025 * s)
			_r(p, "LeftLowerArm", 0.14 + 0.03 * s, 0.0, 0.0)
			_r(p, "RightLowerArm", 0.14 + 0.03 * s, 0.0, 0.0)
			_r(p, "LeftHand", 0.03 + 0.02 * sin(ph - 0.6), 0.0, 0.03 * sin(ph * 0.5))
			_r(p, "RightHand", 0.03 + 0.02 * sin(ph - 0.6), 0.0, -0.03 * sin(ph * 0.5))
			_r(p, "LeftUpperLeg", 0.0, 0.0, 0.03)
			_r(p, "RightUpperLeg", 0.0, 0.0, -0.03)
			_r(p, "LeftLowerLeg", -0.05 + 0.01 * s, 0.0, 0.0)
			_r(p, "RightLowerLeg", -0.05 + 0.01 * s, 0.0, 0.0)
			_r(p, "LeftFoot", 0.05, 0.0, -0.02)
			_r(p, "RightFoot", 0.05, 0.0, 0.02)
			_r(p, "Cloak1", -0.06 + 0.025 * sin(ph * 0.5), 0.0, 0.02 * sin(ph * 0.5 + 0.6))
			_r(p, "Cloak2", -0.04 + 0.03 * sin(ph * 0.5 + 0.3), 0.0, 0.025 * sin(ph * 0.5 + 0.9))
			_r(p, "Cloak3", -0.03 + 0.035 * sin(ph * 0.5 + 0.6), 0.0, 0.03 * sin(ph * 0.5 + 1.2))
			hips_pos = Vector3(0.006 * sin(ph * 0.5), BASE_HIPS_Y + 0.009 * s, 0.0)
			_r(p, "Hips", 0.0, 0.018 * sin(ph * 0.5), 0.012 * sin(ph * 0.5))
		"walk":
			var ph := TAU * t / length
			var lph := ph
			var rph := ph + PI
			_r(p, "LeftUpperLeg", 0.50 * sin(lph) + 0.03, 0.0, 0.02 + 0.02 * sin(ph))
			_r(p, "RightUpperLeg", 0.50 * sin(rph) + 0.03, 0.0, -0.02 - 0.02 * sin(ph))
			_r(p, "LeftLowerLeg", -(0.08 + 0.82 * pow(maxf(0.0, cos(lph)), 1.25)), 0.0, 0.0)
			_r(p, "RightLowerLeg", -(0.08 + 0.82 * pow(maxf(0.0, cos(rph)), 1.25)), 0.0, 0.0)
			_r(p, "LeftFoot", 0.19 * sin(lph + 0.28) + 0.03, 0.0, -0.01)
			_r(p, "RightFoot", 0.19 * sin(rph + 0.28) + 0.03, 0.0, 0.01)
			_r(p, "LeftToes", 0.10 * maxf(0.0, -sin(lph + 0.25)), 0.0, 0.0)
			_r(p, "RightToes", 0.10 * maxf(0.0, -sin(rph + 0.25)), 0.0, 0.0)
			_r(p, "LeftShoulder", -0.06 * sin(lph), 0.0, 0.02)
			_r(p, "RightShoulder", 0.06 * sin(lph), 0.0, -0.02)
			_r(p, "LeftUpperArm", -0.42 * sin(lph) - 0.04, 0.0, 0.10 + 0.03 * sin(ph * 2.0))
			_r(p, "RightUpperArm", 0.42 * sin(lph) - 0.04, 0.0, -0.10 - 0.03 * sin(ph * 2.0))
			_r(p, "LeftLowerArm", 0.26 + 0.28 * maxf(0.0, -sin(lph)), 0.0, 0.0)
			_r(p, "RightLowerArm", 0.26 + 0.28 * maxf(0.0, sin(lph)), 0.0, 0.0)
			_r(p, "LeftHand", 0.05, 0.0, 0.04)
			_r(p, "RightHand", 0.05, 0.0, -0.04)
			_r(p, "Hips", -0.03, 0.085 * sin(ph), 0.04 * sin(ph))
			_r(p, "Spine", -0.060, -0.050 * sin(ph), -0.025 * sin(ph))
			_r(p, "Chest", -0.030, -0.085 * sin(ph), 0.014 * sin(ph * 2.0) + 0.012 * sin(ph))
			_r(p, "Neck", 0.022, 0.012 * sin(ph), 0.0)
			_r(p, "Head", 0.012 + 0.02 * cos(ph * 2.0), 0.045 * sin(ph), -0.016 * sin(ph))
			_r(p, "Cloak1", -0.20 - 0.05 * sin(ph * 2.0), 0.0, 0.04 * sin(ph))
			_r(p, "Cloak2", -0.13 + 0.05 * sin(ph * 2.0 + 0.5), 0.0, 0.05 * sin(ph + 0.3))
			_r(p, "Cloak3", -0.10 + 0.06 * sin(ph * 2.0 + 1.0), 0.0, 0.06 * sin(ph + 0.6))
			hips_pos = Vector3(0.014 * sin(ph), BASE_HIPS_Y + 0.006 + 0.019 * cos(ph * 2.0), 0.0)
		"run":
			var ph := TAU * t / length
			var lph := ph
			var rph := ph + PI
			_r(p, "LeftUpperLeg", 0.92 * sin(lph) + 0.18, 0.0, 0.03)
			_r(p, "RightUpperLeg", 0.92 * sin(rph) + 0.18, 0.0, -0.03)
			_r(p, "LeftLowerLeg", -(0.22 + 1.22 * pow(maxf(0.0, cos(lph - 0.12)), 1.25)), 0.0, 0.0)
			_r(p, "RightLowerLeg", -(0.22 + 1.22 * pow(maxf(0.0, cos(rph - 0.12)), 1.25)), 0.0, 0.0)
			_r(p, "LeftFoot", 0.25 * sin(lph + 0.35) + 0.04, 0.0, -0.02)
			_r(p, "RightFoot", 0.25 * sin(rph + 0.35) + 0.04, 0.0, 0.02)
			_r(p, "LeftToes", 0.15 * maxf(0.0, -sin(lph + 0.35)), 0.0, 0.0)
			_r(p, "RightToes", 0.15 * maxf(0.0, -sin(rph + 0.35)), 0.0, 0.0)
			_r(p, "LeftShoulder", -0.12 * sin(lph), 0.0, 0.05)
			_r(p, "RightShoulder", 0.12 * sin(lph), 0.0, -0.05)
			_r(p, "LeftUpperArm", -0.88 * sin(lph) + 0.12, 0.0, 0.16)
			_r(p, "RightUpperArm", 0.88 * sin(lph) + 0.12, 0.0, -0.16)
			_r(p, "LeftLowerArm", 1.12 + 0.34 * maxf(0.0, -sin(lph)), 0.0, 0.0)
			_r(p, "RightLowerArm", 1.12 + 0.34 * maxf(0.0, sin(lph)), 0.0, 0.0)
			_r(p, "LeftHand", 0.16, 0.0, 0.06)
			_r(p, "RightHand", 0.16, 0.0, -0.06)
			_r(p, "Hips", -0.10, 0.13 * sin(ph), 0.055 * sin(ph))
			_r(p, "Spine", -0.20, -0.075 * sin(ph), -0.03 * sin(ph))
			_r(p, "Chest", -0.115, -0.13 * sin(ph), 0.022 * sin(ph * 2.0) + 0.02 * sin(ph))
			_r(p, "Neck", 0.13, 0.02 * sin(ph), 0.0)
			_r(p, "Head", 0.13 + 0.025 * cos(ph * 2.0), 0.045 * sin(ph), -0.025 * sin(ph))
			_r(p, "Cloak1", -0.55 - 0.09 * sin(ph * 2.0), 0.0, 0.07 * sin(ph))
			_r(p, "Cloak2", -0.36 + 0.10 * sin(ph * 2.0 + 0.5), 0.0, 0.09 * sin(ph + 0.3))
			_r(p, "Cloak3", -0.24 + 0.13 * sin(ph * 2.0 + 1.0), 0.0, 0.11 * sin(ph + 0.6))
			hips_pos = Vector3(0.02 * sin(ph), BASE_HIPS_Y + 0.018 + 0.036 * cos(ph * 2.0), 0.0)
		"jump":
			var crouch := _sstep(0.0, 0.10, t) * (1.0 - _sstep(0.10, 0.25, t))
			var extend := _sstep(0.10, 0.27, t)
			var hold := _sstep(0.27, 0.36, t)
			_r(p, "LeftUpperLeg", 0.82 * crouch + 0.08 * extend, 0.0, 0.05 + 0.03 * crouch)
			_r(p, "RightUpperLeg", 0.82 * crouch + 0.08 * extend, 0.0, -0.05 - 0.03 * crouch)
			_r(p, "LeftLowerLeg", -1.25 * crouch - 0.18 * extend - 0.12 * hold, 0.0, 0.0)
			_r(p, "RightLowerLeg", -1.25 * crouch - 0.18 * extend - 0.12 * hold, 0.0, 0.0)
			_r(p, "LeftFoot", 0.36 * crouch - 0.42 * extend, 0.0, -0.02)
			_r(p, "RightFoot", 0.36 * crouch - 0.42 * extend, 0.0, 0.02)
			_r(p, "LeftUpperArm", -0.92 * crouch + 2.30 * extend + 0.04, 0.0, 0.095 + 0.25 * extend)
			_r(p, "RightUpperArm", -0.92 * crouch + 2.30 * extend + 0.04, 0.0, -0.095 - 0.25 * extend)
			_r(p, "LeftLowerArm", 0.14 + 0.25 * crouch - 0.05 * extend, 0.0, 0.0)
			_r(p, "RightLowerArm", 0.14 + 0.25 * crouch - 0.05 * extend, 0.0, 0.0)
			_r(p, "Spine", -0.03 - 0.38 * crouch + 0.16 * extend, 0.0, 0.0)
			_r(p, "Chest", 0.02 - 0.14 * crouch + 0.09 * extend, 0.0, 0.0)
			_r(p, "Neck", 0.02 + 0.10 * crouch - 0.06 * extend, 0.0, 0.0)
			_r(p, "Head", -0.01 + 0.16 * crouch - 0.08 * extend, 0.0, 0.0)
			_r(p, "Cloak1", -0.06 - 0.28 * crouch - 0.40 * extend, 0.0, 0.0)
			_r(p, "Cloak2", -0.04 - 0.22 * crouch - 0.30 * extend, 0.0, 0.0)
			_r(p, "Cloak3", -0.03 - 0.18 * crouch - 0.22 * extend, 0.0, 0.0)
			hips_pos = Vector3(0.0, BASE_HIPS_Y - 0.20 * crouch + 0.055 * extend, 0.0)
		"fall":
			var ph := TAU * t / length
			var sw := sin(ph)
			var sw2 := sin(ph + 1.2)
			_r(p, "LeftUpperArm", 0.62 + 0.12 * sw, 0.0, 1.02 + 0.10 * sw)
			_r(p, "RightUpperArm", 0.62 - 0.12 * sw, 0.0, -1.02 + 0.10 * sw)
			_r(p, "LeftLowerArm", 0.42 + 0.08 * sw2, 0.0, 0.0)
			_r(p, "RightLowerArm", 0.42 - 0.08 * sw2, 0.0, 0.0)
			_r(p, "LeftHand", 0.10, 0.0, 0.10 * sw2)
			_r(p, "RightHand", 0.10, 0.0, -0.10 * sw2)
			_r(p, "LeftUpperLeg", 0.30 + 0.12 * sw, 0.0, 0.12)
			_r(p, "RightUpperLeg", -0.06 - 0.10 * sw, 0.0, -0.12)
			_r(p, "LeftLowerLeg", -0.58 - 0.10 * sw2, 0.0, 0.0)
			_r(p, "RightLowerLeg", -0.30 + 0.10 * sw2, 0.0, 0.0)
			_r(p, "LeftFoot", -0.28, 0.0, -0.04)
			_r(p, "RightFoot", -0.30, 0.0, 0.04)
			_r(p, "Spine", -0.05 + 0.04 * sw, 0.03 * sw, 0.0)
			_r(p, "Chest", 0.02, -0.03 * sw, 0.02 * sw2)
			_r(p, "Head", -0.12 + 0.03 * sw, 0.04 * sw2, 0.0)
			_r(p, "Cloak1", -0.42 + 0.16 * sin(ph * 2.0), 0.0, 0.08 * sw)
			_r(p, "Cloak2", -0.28 + 0.18 * sin(ph * 2.0 + 0.7), 0.0, 0.10 * sw2)
			_r(p, "Cloak3", -0.20 + 0.20 * sin(ph * 2.0 + 1.4), 0.0, 0.12 * sin(ph + 0.8))
			hips_pos = Vector3(0.015 * sw, BASE_HIPS_Y + 0.02 + 0.012 * sw2, 0.0)
		"land":
			var u := t / length
			var impact := 1.0 - _sstep(0.0, 0.28, t)
			var settle := sin(PI * clampf(u, 0.0, 1.0)) * 0.18
			var k := impact + settle * 0.35
			_r(p, "LeftUpperLeg", 0.72 * k, 0.0, 0.06)
			_r(p, "RightUpperLeg", 0.72 * k, 0.0, -0.06)
			_r(p, "LeftLowerLeg", -1.15 * k - 0.045, 0.0, 0.0)
			_r(p, "RightLowerLeg", -1.15 * k - 0.045, 0.0, 0.0)
			_r(p, "LeftFoot", 0.32 * k + 0.04, 0.0, -0.03)
			_r(p, "RightFoot", 0.32 * k + 0.04, 0.0, 0.03)
			_r(p, "LeftUpperArm", 0.40 * impact + 0.02, 0.0, 0.095 + 0.28 * impact)
			_r(p, "RightUpperArm", 0.40 * impact + 0.02, 0.0, -0.095 - 0.28 * impact)
			_r(p, "LeftLowerArm", 0.14 + 0.38 * impact, 0.0, 0.0)
			_r(p, "RightLowerArm", 0.14 + 0.38 * impact, 0.0, 0.0)
			_r(p, "Spine", -0.025 - 0.30 * k, 0.0, 0.0)
			_r(p, "Chest", 0.02 - 0.10 * k, 0.0, 0.0)
			_r(p, "Neck", 0.08 * k, 0.0, 0.0)
			_r(p, "Head", -0.01 + 0.12 * k, 0.0, 0.0)
			_r(p, "Cloak1", -0.06 - 0.32 * k, 0.0, 0.0)
			_r(p, "Cloak2", -0.04 - 0.24 * k, 0.0, 0.0)
			_r(p, "Cloak3", -0.03 - 0.18 * k, 0.0, 0.0)
			hips_pos = Vector3(0.0, BASE_HIPS_Y - 0.21 * k, 0.0)
		"wave":
			var ph := TAU * t / length
			var w := sin(ph * 2.0)
			var w2 := sin(ph)
			_r(p, "RightShoulder", 0.0, 0.0, -0.16 - 0.05 * w)
			_r(p, "RightUpperArm", 0.20, 0.20, -2.38 + 0.05 * w2)
			_r(p, "RightLowerArm", 0.12, 0.0, -0.30 + 0.42 * w)
			_r(p, "RightHand", 0.05, 0.0, -0.05 + 0.42 * sin(ph * 2.0 + 0.45))
			_r(p, "LeftUpperArm", 0.06 + 0.04 * w2, 0.0, 0.14 + 0.03 * w2)
			_r(p, "LeftLowerArm", 0.26 + 0.16 * maxf(0.0, w2), 0.0, 0.0)
			_r(p, "LeftHand", 0.06, 0.0, 0.05)
			_r(p, "Hips", 0.0, 0.05 * w2, 0.025 * w2)
			_r(p, "Spine", -0.02, -0.03 * w2, -0.03 * w2)
			_r(p, "Chest", 0.02, 0.03 * w2, 0.035 * w2)
			_r(p, "Neck", 0.0, -0.05, 0.0)
			_r(p, "Head", -0.025 + 0.02 * sin(ph * 2.0), -0.10 + 0.04 * w2, 0.07 + 0.02 * w2)
			_r(p, "LeftUpperLeg", 0.0, 0.0, 0.035)
			_r(p, "RightUpperLeg", 0.0, 0.0, -0.035)
			_r(p, "LeftLowerLeg", -0.07, 0.0, 0.0)
			_r(p, "RightLowerLeg", -0.07, 0.0, 0.0)
			_r(p, "Cloak1", -0.07 + 0.04 * sin(ph), 0.0, 0.04 * w2)
			_r(p, "Cloak2", -0.05 + 0.05 * sin(ph + 0.5), 0.0, 0.05 * w2)
			_r(p, "Cloak3", -0.04 + 0.06 * sin(ph + 1.0), 0.0, 0.06 * w2)
			hips_pos = Vector3(0.018 * w2, BASE_HIPS_Y + 0.012 * sin(ph * 2.0), 0.0)
		"dance":
			var ph := TAU * t / length
			var s := sin(ph)
			var c := cos(ph)
			var s2 := sin(ph * 2.0)
			_r(p, "LeftUpperArm", 0.48 + 0.78 * s, 0.0, 0.58 + 0.24 * c)
			_r(p, "RightUpperArm", 0.48 - 0.78 * s, 0.0, -0.58 + 0.24 * c)
			_r(p, "LeftLowerArm", 0.82 + 0.38 * s, 0.0, 0.10 * c)
			_r(p, "RightLowerArm", 0.82 - 0.38 * s, 0.0, 0.10 * c)
			_r(p, "LeftHand", 0.12 + 0.12 * s2, 0.0, 0.10 * c)
			_r(p, "RightHand", 0.12 - 0.12 * s2, 0.0, -0.10 * c)
			_r(p, "LeftUpperLeg", 0.13 + 0.24 * maxf(0.0, s), 0.0, 0.08 + 0.03 * s)
			_r(p, "RightUpperLeg", 0.13 + 0.24 * maxf(0.0, -s), 0.0, -0.08 + 0.03 * s)
			_r(p, "LeftLowerLeg", -0.22 - 0.44 * maxf(0.0, s), 0.0, 0.0)
			_r(p, "RightLowerLeg", -0.22 - 0.44 * maxf(0.0, -s), 0.0, 0.0)
			_r(p, "LeftFoot", 0.14 * maxf(0.0, s), 0.0, -0.04)
			_r(p, "RightFoot", 0.14 * maxf(0.0, -s), 0.0, 0.04)
			_r(p, "Hips", -0.035, 0.25 * s, 0.10 * s)
			_r(p, "Spine", -0.045, -0.12 * s, -0.08 * s)
			_r(p, "Chest", -0.02, -0.22 * s, -0.09 * s)
			_r(p, "Neck", -0.02, 0.05 * s, 0.02 * s)
			_r(p, "Head", -0.02 + 0.07 * s2, 0.16 * s, 0.07 * s)
			_r(p, "Cloak1", -0.22 + 0.12 * s2, 0.0, 0.16 * s)
			_r(p, "Cloak2", -0.16 + 0.14 * sin(ph * 2.0 + 0.5), 0.0, 0.18 * s)
			_r(p, "Cloak3", -0.12 + 0.16 * sin(ph * 2.0 + 1.0), 0.0, 0.20 * sin(ph + 0.3))
			hips_pos = Vector3(0.055 * s, BASE_HIPS_Y - 0.015 + 0.040 * absf(s2), 0.03 * c)
		"emote_joy":
			var u := t / length
			var e := _env(u, 0.16, 0.80)
			var b := absf(sin(TAU * t / 0.82)) * e
			var w := sin(TAU * t / 1.64)
			_r(p, "LeftUpperArm", 0.02 + 2.35 * e, 0.0, 0.095 + 0.32 * e + 0.05 * w)
			_r(p, "RightUpperArm", 0.02 + 2.35 * e, 0.0, -0.095 - 0.32 * e + 0.05 * w)
			_r(p, "LeftLowerArm", 0.14 + 0.20 * e, 0.0, 0.0)
			_r(p, "RightLowerArm", 0.14 + 0.20 * e, 0.0, 0.0)
			_r(p, "LeftHand", 0.03 + 0.20 * e * sin(TAU * t / 0.82), 0.0, 0.16 * e * w)
			_r(p, "RightHand", 0.03 - 0.20 * e * sin(TAU * t / 0.82), 0.0, -0.16 * e * w)
			_r(p, "LeftShoulder", 0.0, 0.0, 0.16 * e)
			_r(p, "RightShoulder", 0.0, 0.0, -0.16 * e)
			_r(p, "LeftUpperLeg", 0.02 + 0.26 * b, 0.0, 0.03 + 0.04 * e)
			_r(p, "RightUpperLeg", 0.02 + 0.26 * b, 0.0, -0.03 - 0.04 * e)
			_r(p, "LeftLowerLeg", -0.05 - 0.50 * b, 0.0, 0.0)
			_r(p, "RightLowerLeg", -0.05 - 0.50 * b, 0.0, 0.0)
			_r(p, "LeftFoot", 0.05 + 0.12 * b, 0.0, -0.03)
			_r(p, "RightFoot", 0.05 + 0.12 * b, 0.0, 0.03)
			_r(p, "Hips", -0.02 * b, 0.10 * w * e, 0.03 * w * e)
			_r(p, "Spine", -0.025 - 0.06 * e + 0.05 * b, -0.05 * w * e, 0.03 * w * e)
			_r(p, "Chest", 0.02 + 0.08 * e - 0.03 * b, 0.06 * w * e, 0.04 * w * e)
			_r(p, "Neck", 0.02 * e, -0.03 * w * e, 0.0)
			_r(p, "Head", -0.01 + 0.17 * e - 0.03 * b, 0.10 * w * e, -0.05 * w * e)
			_r(p, "Cloak1", -0.06 - 0.25 * e * (0.6 + 0.4 * b), 0.0, 0.10 * w * e)
			_r(p, "Cloak2", -0.04 - 0.20 * e * (0.6 + 0.4 * b), 0.0, 0.12 * w * e)
			_r(p, "Cloak3", -0.03 - 0.16 * e * (0.6 + 0.4 * b), 0.0, 0.14 * w * e)
			hips_pos = Vector3(0.02 * w * e, BASE_HIPS_Y - 0.13 * b + 0.03 * e, 0.0)
		"emote_sad":
			var u := t / length
			var e := _env(u, 0.30, 0.76)
			var sw := sin(TAU * t / 2.2)
			_r(p, "Spine", -0.025 - 0.27 * e + 0.02 * sw * e, 0.0, 0.02 * sw * e)
			_r(p, "Chest", 0.02 - 0.20 * e, 0.03 * sw * e, 0.0)
			_r(p, "Neck", -0.14 * e, 0.0, 0.0)
			_r(p, "Head", -0.01 - 0.32 * e + 0.02 * sw * e, 0.05 * sw * e, 0.07 * e)
			_r(p, "LeftShoulder", 0.0, 0.0, -0.04 * e)
			_r(p, "RightShoulder", 0.0, 0.0, 0.04 * e)
			_r(p, "LeftUpperArm", 0.02 + 0.12 * e, 0.0, 0.095 - 0.035 * e)
			_r(p, "RightUpperArm", 0.02 + 0.12 * e, 0.0, -0.095 + 0.035 * e)
			_r(p, "LeftLowerArm", 0.14 + 0.22 * e, 0.0, 0.0)
			_r(p, "RightLowerArm", 0.14 + 0.22 * e, 0.0, 0.0)
			_r(p, "LeftHand", 0.03 + 0.08 * e, 0.0, 0.0)
			_r(p, "RightHand", 0.03 + 0.08 * e, 0.0, 0.0)
			_r(p, "LeftUpperLeg", 0.07 * e, 0.0, 0.03)
			_r(p, "RightUpperLeg", 0.07 * e, 0.0, -0.03)
			_r(p, "LeftLowerLeg", -0.05 - 0.10 * e, 0.0, 0.0)
			_r(p, "RightLowerLeg", -0.05 - 0.10 * e, 0.0, 0.0)
			_r(p, "LeftFoot", 0.05 + 0.05 * e, 0.0, -0.02)
			_r(p, "RightFoot", 0.05 + 0.05 * e, 0.0, 0.02)
			_r(p, "Hips", -0.02 * e, 0.02 * sw * e, 0.012 * sw * e)
			_r(p, "Cloak1", -0.06 - 0.08 * e, 0.0, 0.02 * sw * e)
			_r(p, "Cloak2", -0.04 - 0.06 * e, 0.0, 0.03 * sw * e)
			_r(p, "Cloak3", -0.03 - 0.05 * e, 0.0, 0.03 * sw * e)
			hips_pos = Vector3(0.012 * sw * e, BASE_HIPS_Y - 0.035 * e + 0.006 * sw * e, 0.0)
		"emote_angry":
			var u := t / length
			var e := _env(u, 0.15, 0.78)
			var sh := sin(TAU * t / 0.34)
			var st := maxf(0.0, sin(TAU * t / 0.82))
			_r(p, "Spine", -0.025 - 0.15 * e + 0.02 * sh * e, 0.0, 0.0)
			_r(p, "Chest", 0.02 - 0.12 * e, 0.05 * sh * e, 0.02 * sh * e)
			_r(p, "Neck", 0.04 * e, 0.0, 0.0)
			_r(p, "Head", -0.01 - 0.11 * e + 0.04 * sh * e, 0.05 * sin(TAU * t / 0.6) * e, 0.02 * sh * e)
			_r(p, "LeftShoulder", 0.0, 0.0, 0.15 * e)
			_r(p, "RightShoulder", 0.0, 0.0, -0.15 * e)
			_r(p, "LeftUpperArm", 0.02 + 0.55 * e, 0.0, 0.095 + 0.36 * e)
			_r(p, "RightUpperArm", 0.02 + 0.55 * e, 0.0, -0.095 - 0.36 * e)
			_r(p, "LeftLowerArm", 0.14 + 1.20 * e + 0.04 * sh * e, 0.0, 0.0)
			_r(p, "RightLowerArm", 0.14 + 1.20 * e - 0.04 * sh * e, 0.0, 0.0)
			_r(p, "LeftHand", 0.03 + 0.30 * e, 0.0, 0.08 * sh * e)
			_r(p, "RightHand", 0.03 + 0.30 * e, 0.0, -0.08 * sh * e)
			_r(p, "LeftUpperLeg", 0.04 * e, 0.0, 0.03 + 0.08 * e)
			_r(p, "RightUpperLeg", 0.04 * e + 0.34 * e * st, 0.0, -0.03 - 0.08 * e)
			_r(p, "LeftLowerLeg", -0.05 - 0.20 * e, 0.0, 0.0)
			_r(p, "RightLowerLeg", -0.05 - 0.20 * e - 0.68 * e * st, 0.0, 0.0)
			_r(p, "LeftFoot", 0.05, 0.0, -0.02)
			_r(p, "RightFoot", 0.05 + 0.2 * e * st, 0.0, 0.02)
			_r(p, "Hips", -0.03 * e, 0.03 * sh * e, 0.02 * sin(TAU * t / 0.82) * e)
			_r(p, "Cloak1", -0.06 - 0.13 * e, 0.0, 0.04 * sh * e)
			_r(p, "Cloak2", -0.04 - 0.10 * e, 0.0, 0.05 * sh * e)
			_r(p, "Cloak3", -0.03 - 0.08 * e, 0.0, 0.06 * sh * e)
			hips_pos = Vector3(0.012 * sin(TAU * t / 0.82) * e, BASE_HIPS_Y - 0.035 * e + 0.012 * sh * e, 0.0)
		"emote_surprise":
			var u := t / length
			var e := _env(u, 0.13, 0.55, 0.92)
			var b := _sstep(0.10, 0.20, t) * (1.0 - _sstep(0.35, 0.7, t))
			var tr := sin(TAU * t * 9.0) * (1.0 - _sstep(0.2, 0.65, t))
			_r(p, "Spine", -0.025 + 0.17 * e, 0.0, 0.0)
			_r(p, "Chest", 0.02 + 0.10 * e, 0.0, 0.02 * tr * 0.2)
			_r(p, "Neck", 0.07 * e, 0.0, 0.0)
			_r(p, "Head", -0.01 + 0.19 * e, 0.04 * tr * 0.3, 0.0)
			_r(p, "LeftShoulder", 0.0, 0.0, 0.22 * e)
			_r(p, "RightShoulder", 0.0, 0.0, -0.22 * e)
			_r(p, "LeftUpperArm", 0.02 + 0.36 * e, 0.0, 0.095 + 1.05 * e)
			_r(p, "RightUpperArm", 0.02 + 0.36 * e, 0.0, -0.095 - 1.05 * e)
			_r(p, "LeftLowerArm", 0.14 + 0.85 * e, 0.0, 0.0)
			_r(p, "RightLowerArm", 0.14 + 0.85 * e, 0.0, 0.0)
			_r(p, "LeftHand", 0.03 - 0.20 * e, 0.0, 0.12 * e)
			_r(p, "RightHand", 0.03 - 0.20 * e, 0.0, -0.12 * e)
			_r(p, "LeftUpperLeg", 0.12 * e, 0.0, 0.03 + 0.05 * e)
			_r(p, "RightUpperLeg", 0.12 * e, 0.0, -0.03 - 0.05 * e)
			_r(p, "LeftLowerLeg", -0.05 - 0.20 * e, 0.0, 0.0)
			_r(p, "RightLowerLeg", -0.05 - 0.20 * e, 0.0, 0.0)
			_r(p, "LeftFoot", 0.05, 0.0, -0.03)
			_r(p, "RightFoot", 0.05, 0.0, 0.03)
			_r(p, "Hips", 0.02 * e, 0.0, 0.0)
			_r(p, "Cloak1", -0.06 - 0.18 * e, 0.0, 0.0)
			_r(p, "Cloak2", -0.04 - 0.14 * e, 0.0, 0.0)
			_r(p, "Cloak3", -0.03 - 0.10 * e, 0.0, 0.0)
			hips_pos = Vector3(0.0, BASE_HIPS_Y + 0.085 * b, 0.075 * e)
		"emote_laugh":
			var u := t / length
			var e := _env(u, 0.16, 0.80)
			var sh := sin(TAU * t / 0.40)
			var sh2 := sin(TAU * t / 0.40 + 0.6)
			_r(p, "Spine", -0.025 + 0.12 * e + 0.09 * sh * e, 0.0, 0.0)
			_r(p, "Chest", 0.02 + 0.08 * e + 0.10 * sh * e, 0.03 * sh * e, 0.0)
			_r(p, "Neck", 0.06 * e + 0.04 * sh * e, 0.0, 0.0)
			_r(p, "Head", -0.01 + 0.19 * e + 0.09 * sh * e, 0.03 * sh2 * e, 0.02 * sh2 * e)
			_r(p, "LeftShoulder", 0.0, 0.0, 0.10 * e + 0.035 * sh * e)
			_r(p, "RightShoulder", 0.0, 0.0, -0.10 * e - 0.035 * sh * e)
			_r(p, "LeftUpperArm", 0.02 + 0.52 * e + 0.04 * sh * e, 0.0, 0.095 + 0.18 * e)
			_r(p, "LeftLowerArm", 0.14 + 1.08 * e + 0.06 * sh * e, 0.0, 0.0)
			_r(p, "LeftHand", 0.03 + 0.24 * e, 0.0, 0.10 * e)
			_r(p, "RightUpperArm", 0.02 + 0.18 * e + 0.04 * sh * e, 0.0, -0.095 - 0.42 * e)
			_r(p, "RightLowerArm", 0.14 + 0.45 * e - 0.05 * sh * e, 0.0, 0.0)
			_r(p, "RightHand", 0.03 + 0.10 * e, 0.0, -0.10 * e)
			_r(p, "LeftUpperLeg", 0.03 * e, 0.0, 0.03 + 0.03 * e)
			_r(p, "RightUpperLeg", 0.03 * e, 0.0, -0.03 - 0.03 * e)
			_r(p, "LeftLowerLeg", -0.05 - 0.10 * e - 0.03 * absf(sh) * e, 0.0, 0.0)
			_r(p, "RightLowerLeg", -0.05 - 0.10 * e - 0.03 * absf(sh) * e, 0.0, 0.0)
			_r(p, "LeftFoot", 0.05, 0.0, -0.02)
			_r(p, "RightFoot", 0.05, 0.0, 0.02)
			_r(p, "Hips", 0.025 * e + 0.012 * sh * e, 0.02 * sh2 * e, 0.02 * sh2 * e)
			_r(p, "Cloak1", -0.06 - 0.10 * e - 0.04 * sh * e, 0.0, 0.04 * sh2 * e)
			_r(p, "Cloak2", -0.04 - 0.08 * e - 0.03 * sh * e, 0.0, 0.05 * sh2 * e)
			_r(p, "Cloak3", -0.03 - 0.06 * e - 0.03 * sh * e, 0.0, 0.06 * sh2 * e)
			hips_pos = Vector3(0.012 * sh2 * e, BASE_HIPS_Y + 0.022 * e + 0.022 * sh * e, 0.025 * e)
		"emote_bow":
			var u := t / length
			var e := _env(u, 0.26, 0.68, 0.94)
			_r(p, "Spine", -0.025 - 0.62 * e, 0.0, 0.0)
			_r(p, "Chest", 0.02 - 0.40 * e, 0.0, 0.0)
			_r(p, "Neck", -0.16 * e, 0.0, 0.0)
			_r(p, "Head", -0.01 - 0.28 * e, 0.0, 0.0)
			_r(p, "LeftUpperArm", 0.02 + 0.52 * e, 0.0, 0.095 + 0.04 * e)
			_r(p, "LeftLowerArm", 0.14 + 0.95 * e, 0.0, 0.0)
			_r(p, "LeftHand", 0.03 + 0.16 * e, 0.0, 0.10 * e)
			_r(p, "RightUpperArm", 0.02 + 0.46 * e, 0.0, -0.095 - 0.02 * e)
			_r(p, "RightLowerArm", 0.14 + 1.14 * e, 0.0, 0.0)
			_r(p, "RightHand", 0.03 + 0.16 * e, 0.0, -0.10 * e)
			_r(p, "LeftUpperLeg", 0.06 * e, 0.0, 0.035)
			_r(p, "RightUpperLeg", 0.06 * e, 0.0, -0.035)
			_r(p, "LeftLowerLeg", -0.05 - 0.10 * e, 0.0, 0.0)
			_r(p, "RightLowerLeg", -0.05 - 0.10 * e, 0.0, 0.0)
			_r(p, "LeftFoot", 0.05 + 0.04 * e, 0.0, -0.02)
			_r(p, "RightFoot", 0.05 + 0.04 * e, 0.0, 0.02)
			_r(p, "Hips", -0.05 * e, 0.0, 0.0)
			_r(p, "Cloak1", -0.06 - 0.16 * e, 0.0, 0.0)
			_r(p, "Cloak2", -0.04 - 0.12 * e, 0.0, 0.0)
			_r(p, "Cloak3", -0.03 - 0.10 * e, 0.0, 0.0)
			hips_pos = Vector3(0.0, BASE_HIPS_Y - 0.035 * e, 0.05 * e)
		_:
			pass
	p["__hips_pos"] = hips_pos
	return p


static func _build_clip(clip_name: String, length: float, samples: int, looped: bool) -> Animation:
	var anim := Animation.new()
	anim.resource_name = clip_name
	anim.length = length
	anim.loop_mode = Animation.LOOP_LINEAR if looped else Animation.LOOP_NONE
	anim.step = 1.0 / 60.0
	var rot_tracks: Dictionary = {}
	for b in BONE_NAMES:
		var tr := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(tr, NodePath("Skeleton3D:" + b))
		anim.track_set_interpolation_type(tr, Animation.INTERPOLATION_CUBIC)
		anim.track_set_interpolation_loop_wrap(tr, looped)
		rot_tracks[b] = tr
	var pos_track := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(pos_track, NodePath("Skeleton3D:Hips"))
	anim.track_set_interpolation_type(pos_track, Animation.INTERPOLATION_CUBIC)
	anim.track_set_interpolation_loop_wrap(pos_track, looped)
	for k in samples:
		var t := length * float(k) / float(samples - 1)
		if looped and k == samples - 1:
			t = 0.0  # гарантируем точное совпадение начала и конца цикла
		var p := _pose(clip_name, t, length)
		for b in BONE_NAMES:
			var e: Vector3 = p[b]
			var q: Quaternion = Basis.from_euler(e).get_rotation_quaternion()
			anim.rotation_track_insert_key(rot_tracks[b], t, q)
		var hp: Vector3 = p["__hips_pos"]
		anim.position_track_insert_key(pos_track, t, hp)
	# у loop-клипов последний ключ должен стоять в length, а не в 0: дублируем стартовую позу
	if looped:
		var p0 := _pose(clip_name, 0.0, length)
		for b in BONE_NAMES:
			var e0: Vector3 = p0[b]
			anim.rotation_track_insert_key(rot_tracks[b], length, Basis.from_euler(e0).get_rotation_quaternion())
		anim.position_track_insert_key(pos_track, length, p0["__hips_pos"])
	return anim
