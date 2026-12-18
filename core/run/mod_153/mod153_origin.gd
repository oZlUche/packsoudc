## MOD-153：编译副本与原装备的消耗归属（候选，不改宿主、不改编译器、不改战后磨损与军功）。
##
## 原链路：[method RunState.compile_player] 用 [method Mod08ItemHost.view_board] 给的棋盘编译 —— 词条、阶段加成、独行任一关时
## 是一块克隆（同 uid、状态深拷贝、拿掉关掉的层），都开时就是原棋盘。战斗本身不写任何物品实例；
## 实际存在的回写点只有两处，都按 uid 写原棋盘、不碰编译副本：
## - 磨损 [WearModule]（battle_finished）：这一场 [member CombatantSpec.fed_uids] 里的晶石各 −1、归零破碎或消失；秒杀不扣；
## - 军功 [HonorModule]（打赢）：按原棋盘上的件记军功、升阶。
## 跳过（秒杀）与回放（[RunReplays] 存 spec.board 的副本）都不写实例。这里在外面加：
## - [method pairs]：原件 uid ↔ 编译副本来源对照（是否副本、原件在不在、定义是否一致、副本拿掉了哪几层）；
## - [method look]：只读预览一次原编译，前后核原件与随机状态逐项不变，给凭据；
## - [method gate]：真实战斗回写只放行「有来源、有实际消耗」的 uid（在凭据里、在这场 fed 里、原件还在且是同一定义），
##   换件 / 未知来源拒写；不整板覆盖；
## - [method settle]：战后对账，真实消耗（原件次数差，来源 = 磨损）、替身（副本与原件的差别，只报不回写）、
##   其他写点（军功 / 升阶，来源 = 军功）、拒写行分开报告；原件出现没有来源的变化 = check。
class_name Mod153Origin
extends RefCounted

const WHY_STALE := "stale"
const WHY_CHECK := "check"
const WHY_BAD := "bad_request"
const WHY_SWAPPED := "swapped"
const WHY_UNKNOWN := "unknown_source"
const WHY_NOT_FED := "not_fed"

const SRC_WEAR := "wear"
const SRC_HONOR := "honor"


## 原件 uid → {def, at, rot, charges, affixes, honor, stage}；另附随机状态 rand
static func snap(run: RunState) -> Dictionary:
	var rows := {}
	if run != null and run.board != null:
		for raw in run.board.items():
			var inst := raw as ItemInstance
			rows[str(inst.uid)] = {"def": String(inst.def.id), "at": [inst.origin.x, inst.origin.y], "rot": inst.rotation,
				"charges": inst.charges() if inst.def.wear != null else -1,
				"affixes": JSON.stringify(ItemAffixes.of(inst)), "honor": GrowthProfile.honor_of(inst), "stage": GrowthProfile.stage_of(inst)}
	return {"rows": rows, "rand": rand_of(run)}


## 随机状态：局种子、走表、物品编号计数、局内随机流序号
static func rand_of(run: RunState) -> Dictionary:
	if run == null:
		return {}
	return {"run_seed": run.run_seed, "clock": run.travel.clock.total if run.travel != null and run.travel.clock != null else 0,
		"next_uid": ItemInstance._next_uid, "rng": run.rng.to_dict() if run.rng != null else {}}


## 原件 ↔ 副本对照。view：编译用的棋盘（null = 按 run.mod08 现取）
static func pairs(run: RunState, view: GridInventory = null) -> Dictionary:
	if run == null or run.board == null:
		return {"rows": [], "unknown": [], "copy": false}
	var v := view if view != null else Mod08ItemHost.view_board(run.board, run.mod08)
	var rows: Array = []
	var unknown: Array = []
	for raw in v.items():
		var dup := raw as ItemInstance
		var orig := run.board.get_item(dup.uid)
		if orig == null:
			unknown.append(dup.uid)
			continue
		var stripped: Array = []
		if orig != dup:
			if ItemAffixes.of(orig) != ItemAffixes.of(dup):
				stripped.append("affixes")
			if GrowthProfile.stage_of(orig) != GrowthProfile.stage_of(dup) or GrowthProfile.honor_of(orig) != GrowthProfile.honor_of(dup):
				stripped.append("growth_stage")
			if orig.def != dup.def and orig.def.is_bag and not orig.def.bag_solo.is_empty() and dup.def.bag_solo.is_empty():
				stripped.append("solo_bags")
		rows.append({"uid": dup.uid, "def": String(orig.def.id), "copy": orig != dup, "same_def": orig.def.id == dup.def.id,
			"stripped": stripped})
	rows.sort_custom(func(a, b): return int(a["uid"]) < int(b["uid"]))
	for raw in run.board.items():
		if not v.has_item((raw as ItemInstance).uid):
			unknown.append(-(raw as ItemInstance).uid)     # 原件不在编译棋盘上（不该发生）
	return {"rows": rows, "unknown": unknown, "copy": v != run.board}


## 只读预览：走一次原 compile_player(preview)，前后核原件与随机状态
static func look(run: RunState) -> Dictionary:
	if run == null or run.board == null:
		return {"why": WHY_BAD, "ticket": {}}
	var before := snap(run)
	var pr := pairs(run)
	var spec := run.compile_player(true)
	var after := snap(run)
	var fed: Array = []
	for u in spec.fed_uids:
		fed.append(int(u))
	var compiled: Array = []
	for it in spec.items:
		compiled.append((it as CompiledItem).source_uid)
	compiled.sort()
	var changed: Array = []
	for k in before["rows"]:
		if not (after["rows"] as Dictionary).has(k) or JSON.stringify(after["rows"][k]) != JSON.stringify(before["rows"][k]):
			changed.append(int(k))
	return {"why": "", "pairs": pr, "compiled": compiled, "fed": fed, "read_only": changed.is_empty() and JSON.stringify(before["rand"]) == JSON.stringify(after["rand"]),
		"changed": changed, "rand_same": JSON.stringify(before["rand"]) == JSON.stringify(after["rand"]),
		"ticket": ticket(run, spec, before)}


## 开战凭据：这一场的原件快照、fed、副本对照
static func ticket(run: RunState, spec: CombatantSpec, at: Dictionary = {}) -> Dictionary:
	var s := at if not at.is_empty() else snap(run)
	var fed: Array = []
	if spec != null:
		for u in spec.fed_uids:
			fed.append(int(u))
	var view := spec.board if spec != null else null
	var pr := pairs(run, view) if view != null else pairs(run)
	return {"stamp": str(hash(JSON.stringify([s["rows"], fed]))), "rows": s["rows"], "fed": fed, "pairs": pr}


## 回写放行：只给有来源、有实际消耗的 uid。refused：{uid, why}
static func gate(run: RunState, tk: Dictionary, spec: CombatantSpec) -> Dictionary:
	var allow: Array = []
	var refused: Array = []
	if run == null or spec == null or not (tk.get("rows", null) is Dictionary):
		return {"allow": allow, "refused": [{"uid": 0, "why": WHY_BAD}]}
	var rows: Dictionary = tk["rows"]
	var fed: Array = tk.get("fed", [])
	for raw in spec.fed_uids:
		var uid := int(raw)
		if not rows.has(str(uid)):
			refused.append({"uid": uid, "why": WHY_UNKNOWN})
			continue
		if not fed.has(uid):
			refused.append({"uid": uid, "why": WHY_NOT_FED})
			continue
		var now := run.board.get_item(uid) if run.board != null else null
		if now == null or String(now.def.id) != String((rows[str(uid)] as Dictionary)["def"]):
			refused.append({"uid": uid, "why": WHY_SWAPPED})
			continue
		allow.append(uid)
	return {"allow": allow, "refused": refused}


## 战后对账（宿主的磨损 / 军功已按原规则走完之后调）。last：events.last_battle
static func settle(run: RunState, tk: Dictionary, last: Dictionary, allow: Array) -> Dictionary:
	if run == null or not (tk.get("rows", null) is Dictionary):
		return {"ok": false, "why": WHY_BAD}
	var spec := last.get("player", null) as CombatantSpec
	var smite := bool(last.get("smite", false))
	var before: Dictionary = tk["rows"]
	var after: Dictionary = snap(run)["rows"]
	var real: Array = []
	var other: Array = []
	var bad: Array = []
	for k in before:
		var b: Dictionary = before[k]
		var a: Variant = after.get(k, null)
		var uid := int(k)
		var gone := a == null
		var spent := 0
		if not gone and int(b["charges"]) >= 0:
			spent = int(b["charges"]) - int((a as Dictionary)["charges"])
		if gone or spent != 0:
			var row := {"uid": uid, "def": b["def"], "spent": int(b["charges"]) if gone and int(b["charges"]) > 0 else spent, "gone": gone,
				"source": SRC_WEAR}
			if allow.has(uid) and not smite and spent >= 0:
				real.append(row)
			else:
				row["source"] = ""
				bad.append(row)
			continue
		var ad: Dictionary = a
		if int(ad["honor"]) != int(b["honor"]) or int(ad["stage"]) != int(b["stage"]):
			other.append({"uid": uid, "def": b["def"], "honor": int(ad["honor"]) - int(b["honor"]), "stage": int(ad["stage"]) - int(b["stage"]),
				"source": SRC_HONOR})
		if String(ad["affixes"]) != String(b["affixes"]) or ad["at"] != b["at"] or int(ad["rot"]) != int(b["rot"]) or String(ad["def"]) != String(b["def"]):
			bad.append({"uid": uid, "def": b["def"], "field": "state", "source": ""})
	# 破碎换件：原 uid 没了、同格出现新 uid（磨损的 shatter）；新件算在那一行的结果里，不算未知写
	for k in after:
		if not before.has(k):
			var lost := false
			for r in real:
				if bool(r["gone"]):
					lost = true
			if not lost:
				bad.append({"uid": int(k), "def": (after[k] as Dictionary)["def"], "field": "new", "source": ""})
	var proxy: Array = []
	var pr: Dictionary = tk.get("pairs", {})
	for r in pr.get("rows", []):
		if bool(r["copy"]) and not (r["stripped"] as Array).is_empty():
			var k := str(int(r["uid"]))
			var kept := after.has(k) and String((after[k] as Dictionary)["affixes"]) == String((before[k] as Dictionary)["affixes"])
			proxy.append({"uid": int(r["uid"]), "def": r["def"], "stripped": r["stripped"], "written_back": not kept})
			if not kept and after.has(k):
				bad.append({"uid": int(r["uid"]), "def": r["def"], "field": "proxy", "source": ""})
	real.sort_custom(func(x, y): return int(x["uid"]) < int(y["uid"]))
	var res := {"ok": bad.is_empty(), "why": "" if bad.is_empty() else WHY_CHECK, "smite": smite, "real": real, "proxy": proxy,
		"other": other, "replay_board_copy": spec != null and spec.board != run.board}
	if not bad.is_empty():
		res["check"] = bad
	return res
