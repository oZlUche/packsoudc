extends RefCounted

const RoleRules := preload("res://core/run/role_rules.gd")

const META_CONST_SEEN := "star_constellation_seen"
const META_CONST_READY := "star_constellation_ready"
const META_CONST_DONE := "star_constellation_done"
const META_GLIM_SEEN := "star_glimmer_seen"
const META_GLIM_PENDING := "star_glimmer_pending"

const COMMON_STAR := [&"battle", &"search", &"event", &"shop", &"rest", &"chest"]

static func arrive(run: RunState, intent: MoveIntent, fresh: bool) -> void:
	if run == null or run.map == null or intent == null or run.character_id != &"astrologer" or not fresh or intent.kind != MoveIntent.STEP:
		return
	var node := run.map.get_node(intent.to_id)
	if node == null or intent.to_id in run.map.goal_ids:
		return
	var type := NodeEvents.effective_type(node)
	if type not in COMMON_STAR:
		return
	var s := String(type)
	var meta := run.map.layout_meta
	if RoleRules.rank(run, "constellation") > 0 and not meta.get(META_CONST_DONE, false):
		var seen: Array = meta.get(META_CONST_SEEN, [])
		if not seen.has(s):
			seen.append(s)
			meta[META_CONST_SEEN] = seen
			if seen.size() >= 3:
				meta[META_CONST_READY] = true
	if RoleRules.rank(run, "glimmer") > 0:
		var seen: Array = meta.get(META_GLIM_SEEN, [])
		if not seen.has(s):
			seen.append(s)
			meta[META_GLIM_SEEN] = seen
			var pending: Array = meta.get(META_GLIM_PENDING, [])
			pending.append(s)
			meta[META_GLIM_PENDING] = pending


static func compile(run: RunState, spec: CombatantSpec) -> void:
	if run == null or spec == null or run.character_id != &"astrologer":
		return
	var pending_ct := 0
	if run.map != null:
		var arr = run.map.layout_meta.get(META_GLIM_PENDING, [])
		if arr is Array:
			pending_ct = arr.size()
	var rank_val := RoleRules.rank(run, "glimmer")
	var per: float = [0.0, 4.8, 7.2, 9.6][clampi(rank_val, 0, 3)]
	AstrologerBattle.of(spec).glimmer = minf(per * pending_ct, 57.6)

static func consume(run: RunState) -> void:
	if run == null or run.map == null:
		return
	run.map.layout_meta[META_GLIM_PENDING] = []
