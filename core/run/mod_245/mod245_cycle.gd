## MOD-245 法杖多轮出手与晶石生效顺序：只读实际编译的 loaded 序列（[member CompiledItem.loaded]），
## 按 CycleCadence.commit 记下的读第几颗（ITEM_FIRED 的 step / steps / next）与 ready_at，和 FireLoaded.apply 打出的伤害、
## 打中才施加的晶石元素，按杖、轮次与出手查：本颗晶石、单次或总冷却、实际伤害、命中施印。
## 晶石归属沿用编译结果（不重判 MOD-232），供给次数照原按场记 fed_uids，不改消耗、战斗与存档。
class_name Mod245Cycle
extends RefCounted


## 编译结果里的一把杖：一轮几颗、两种冷却（定点秒，未除急速）、逐颗 {step, uid, id, type, damage, mark, stacks}
static func plan(spec: CombatantSpec, uid: int) -> Dictionary:
	var item := spec.item_of(uid) if spec != null else null
	if item == null:
		return {}
	var cad: CycleCadence = null
	for r in item.rules:
		if (r as AbilityRule).cadence is CycleCadence:
			cad = (r as AbilityRule).cadence as CycleCadence
			break
	if cad == null:
		return {}
	var loaded: Array = []
	for i in item.loaded.size():
		var e: Dictionary = item.loaded[i]
		var app: Dictionary = e.get("applies", {})
		loaded.append({"step": i, "uid": int(e.get("uid", 0)), "id": String(e.get("id", "")), "type": String(e.get("type", "")),
			"damage": int(e.get("damage", 0)), "mark": String(app.get("buff", "")), "stacks": maxi(1, int(app.get("stacks", 1))) if not app.is_empty() else 0})
	return {"uid": uid, "steps": CycleCadence.steps_of(item.stats.total_of(BattleStats.LOAD_STEPS, 0)),
		"step_cd": item.stats.total_of(BattleStats.STEP_COOLDOWN, StatMath.from_float(cad.step_seconds)),
		"total_cd": item.stats.total_of(BattleStats.COOLDOWN, StatMath.from_float(cad.seconds)),
		"loaded": loaded, "fed": spec.fed_uids.filter(func(f: int) -> bool: return loaded.any(func(l: Dictionary) -> bool: return int(l["uid"]) == f))}


## 打一场。[param watch] = [[side, uid, plan], …]。开着且原 trace 为空时挂旁听；返回 {result, tap（关 = null）}
static func fight(ctx: BattleContext, sec: float, watch: Array, cfg: Mod245Config = null) -> Dictionary:
	var tap: Mod245Tap = null
	if (cfg == null or cfg.why() == "") and ctx.trace == null:
		tap = Mod245Tap.new()
		tap.ctx = ctx
		for w in watch:
			tap.watch["%d:%d" % [int(w[0]), int(w[1])]] = w[2]
		ctx.trace = tap
	var res := BattleSim.run_context(ctx, sec)
	return {"result": res, "tap": tap}


static func of_staff(tap: Mod245Tap, side: int, uid: int) -> Array:
	return tap.rows.filter(func(r: Dictionary) -> bool: return int(r["side"]) == side and int(r["uid"]) == uid)


static func at_fire(tap: Mod245Tap, seq: int) -> Array:
	return tap.rows.filter(func(r: Dictionary) -> bool: return int(r["fire_seq"]) == seq)


static func of_round(rows: Array, n: int) -> Array:
	return rows.filter(func(r: Dictionary) -> bool: return int(r["round"]) == n)


## 打中了吗：有伤害且没被取消
static func landed(r: Dictionary) -> bool:
	return r["damage"] != null and not bool((r["damage"] as Dictionary)["cancelled"])


## 轮与轮的接缝：上一轮末下 → 下一轮首下 {round, last_at, first_at, gap, cd_kind（上一轮末下走的）, last_mark, first_mark}
static func seams(rows: Array) -> Array:
	var out: Array = []
	for i in range(1, rows.size()):
		var a: Dictionary = rows[i - 1]
		var b: Dictionary = rows[i]
		if int(b["round"]) != int(a["round"]):
			out.append({"round": int(a["round"]), "last_at": int(a["at"]), "first_at": int(b["at"]), "gap": int(b["at"]) - int(a["at"]),
				"cd_kind": String(a["cd_kind"]), "last_mark": a["mark"], "first_mark": b["mark"]})
	return out


## 对账：每下读到的晶石 = 编译表第 step 颗；打的类型 = 那颗的类型；施印只在打中时、且是那颗的元素；冷却种类与轮内位置一致
static func check(rows: Array, p: Dictionary) -> Array:
	var bad: Array = []
	var loaded: Array = p.get("loaded", [])
	for r in rows:
		var tag := "r%d s%d @%d" % [int(r["round"]), int(r["step"]), int(r["at"])]
		if not loaded.is_empty():
			if int(r["crystal"]) != int((loaded[int(r["step"])] as Dictionary)["uid"]):
				bad.append(tag + " crystal")
			if r["damage"] != null and String((r["damage"] as Dictionary)["type"]) != String(r["type_want"]):
				bad.append(tag + " type")
		if r["mark"] != null and not landed(r):
			bad.append(tag + " mark_without_hit")
		if landed(r) and String(r["mark_want"]) != "" and r["mark"] == null and r["reaction"] == null:
			bad.append(tag + " hit_without_mark")
		if String(r["cd_kind"]) != ("step" if int(r["step"]) < int(r["steps"]) - 1 else "total"):
			bad.append(tag + " cd_kind")
	return bad
