## STAR-LINES-01：把星轨仪、借来的经尺上读出来的线编进一场战斗（[StarLines]）。预览和真打同一条路，不改一局的东西
class_name StarLinesFill
extends RefCounted


## 一块盘上读出来的线放进去；石座、负重前行是开战护甲，不进战斗
static func put(run: RunState, spec: CombatantSpec, hits: Array) -> void:
	for hit: Dictionary in hits:
		var id := String(hit.get("id", ""))
		if not StarLines.IDS.has(id) or StarGods.has(run) and StarGods.ORDERS.has(id):     # 拿了渎神，那几种次序借的是神牌
			continue
		if spec.stars == null:
			spec.stars = StarLines.new()
			spec.stars.places = _places(run)
		spec.stars.add(id, hit.get("extra", {}), hit.get("uids", []))


## 都放好以后：角色自己就有的那一手只算强的一份；游走要有闪避的账
static func finish(run: RunState, spec: CombatantSpec) -> void:
	if spec.stars == null:
		return
	if spec.role != null:
		spec.stars.lines = spec.stars.lines.filter(func(l: Dictionary) -> bool:
			var own := spec.role.own_line(l["id"])
			var given := StarLines.Numbers.main(l["id"], l["extra"])
			if own == 0:
				return true
			if given > own or given == own and StarLines.Numbers.side(l["id"], l["extra"]) > 0:     # 一样多，星轨还另有一样好处
				spec.role.yield_line(l["id"])
				return true
			return false)
	if spec.stars.has("ADBD"):
		spec.set_rules.append(P07AndreusTenDodge.rule_for({"start": 0, "star": true,
			"seed": hash("%d|star|%d|%d" % [run.run_seed, run.travel.current_id if run.travel != null else 0, run.travel.clock.total if run.travel != null else 0])}))
	if spec.stars.lines.is_empty():
		spec.stars = null
	else:
		spec.stars.quicken(spec)
		spec.passives.append_array(spec.stars.notes())


## 自己就有闪避的角色：层数补进他那份账 [param setup]，不另开一份；他自己选了补层的牌，就用他的
static func join_dodge(spec: CombatantSpec, setup: Dictionary) -> void:
	if spec == null or spec.stars == null or setup.is_empty() or not spec.stars.has("ADBD"):
		return
	spec.set_rules = spec.set_rules.filter(func(r: AbilityRule) -> bool:
		return not r.effects.any(func(e: CombatEffect) -> bool: return e is P07AndreusTenDodge))
	if int(setup.get("rat", 0)) > 0:
		spec.stars.drop("ADBD")
		spec.passives = spec.passives.filter(func(n: PassiveNote) -> bool: return n.id != &"star:ADBD")
	else:
		setup["star"] = true


static func _places(run: RunState) -> Dictionary:
	var out := {}
	for it: ItemInstance in run.board.items():
		var best := Vector2i.ZERO
		var seen := false
		for local: Vector2i in it.cells():
			var at := it.origin + local
			if not seen or at.y < best.y or at.y == best.y and at.x < best.x:
				best = at
				seen = true
		out[it.uid] = best.y * 100 + best.x
	return out


## 现在摆得出来的线：开着的用哪条，加上停用了、不停用就会用的那条
static func laid_out(run: RunState) -> Array[String]:
	var core := run.star_core
	var read: Array = StarGods.own_lines(run)
	for plate in core.readings(run):
		read.append_array(StarGods.Core.read_plate(run, plate))
	var out: Array[String] = []
	for all: bool in [true, false]:
		for line: Dictionary in read:
			var hit := core.match_line(line, core.plain_rows(all) + StarGods.rows(run), run.board)
			var id := String(hit.get("id", ""))
			if StarLines.Numbers.IDS.has(id) and not out.has(id) and not (StarGods.has(run) and StarGods.ORDERS.has(id)):
				out.append(id)
	return out
