extends RefCounted

const MAX_USES: int = 2
const MAX_LAYERS: int = 3
const ECHO_USED_KEY: String = "echo_used"

static func award(seq: Dictionary, key: String, layers: int) -> void:
	if key.is_empty():
		return
	var current := remaining(seq, key)
	var level := clampi(layers, 0, MAX_LAYERS)
	var used := _echo_used(seq)
	var can_upgrade := level > 0 and used < level and current < MAX_USES
	var next_count := current
	if can_upgrade:
		next_count = MAX_USES
	elif current <= 0:
		next_count = 1
	if next_count < current:
		next_count = current
	var ready := _ready_dict(seq, true)
	ready[key] = next_count
	if can_upgrade and next_count > current:
		seq[ECHO_USED_KEY] = used + 1

static func remaining(seq: Dictionary, key: String) -> int:
	if seq.is_empty() or key.is_empty():
		return 0
	var ready := _ready_dict(seq, false)
	if not ready.has(key):
		return 0
	var value: Variant = ready[key]
	if value is bool:
		return 1 if value else 0
	if value is int:
		return clampi(value, 0, MAX_USES)
	if value is float:
		return clampi(int(value), 0, MAX_USES)
	return 0

static func spend(seq: Dictionary, key: String) -> bool:
	var count := remaining(seq, key)
	if count <= 0:
		return false
	var ready := _ready_dict(seq, true)
	count -= 1
	if count <= 0:
		ready.erase(key)
	else:
		ready[key] = count
	return true

static func _ready_dict(seq: Dictionary, create: bool) -> Dictionary:
	var value: Variant = seq.get("ready", null)
	if value is Dictionary:
		var result: Dictionary = value
		return result
	if not create:
		return {}
	var created: Dictionary = {}
	seq["ready"] = created
	return created

static func _echo_used(seq: Dictionary) -> int:
	var value: Variant = seq.get(ECHO_USED_KEY, 0)
	if value is bool:
		return 1 if value else 0
	if value is int:
		return maxi(0, value)
	if value is float:
		return maxi(0, int(value))
	return 0
