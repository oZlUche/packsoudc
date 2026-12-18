## MOD-160：套装计件与战斗效果分离。
##
## 计件（count / next / active）永远照算；「战斗效果」= 已激活档位的 mods 与 rules，
## 只在编译那一刻按 items.sets 给或不给。本文件只读一局，不写存档，不改追踪器。
class_name Mod160Sets
extends RefCounted

const KEY := "items.sets"     # = Mod08ItemKeys.SETS

const WHY_ON := ""
const WHY_NO_RUN := "no_run"
const WHY_NO_TRACKER := "no_tracker"


## 这一趟套装效果开没开（与 compile_player 同一个判断）
static func on(run: RunState) -> bool:
	return run != null and run.item_on(Mod08ItemKeys.SETS)


static func why_off(run: RunState) -> String:
	if run == null:
		return WHY_NO_RUN
	return Mod08ItemKeys.why(run.mod08, Mod08ItemKeys.SETS)


## 计件事实：每套 {id, count, next, active, tiers: [{pieces, mods, rules}]}，按 id 排序；
## 不看 items.sets（关时照样计件），只读追踪器
static func facts(run: RunState) -> Dictionary:
	var out := {"tracker": false, "on": on(run), "why": why_off(run), "sets": [], "active": []}
	if run == null or run.tracker == null:
		out["why"] = WHY_NO_RUN if run == null else WHY_NO_TRACKER
		return out
	var tr_: SetTracker = run.tracker
	out["tracker"] = true
	var ids: Array = []
	for id in tr_.tracked_ids():
		ids.append(String(id))
	ids.sort()
	for sid in ids:
		var p := tr_.progress_of(StringName(sid))
		var tiers: Array = []
		for tier in tr_.active_tiers(StringName(sid)):
			tiers.append({"pieces": tier.pieces, "mods": tier.mods.size(), "rules": tier.rules.size()})
		out["sets"].append({"id": sid, "count": int(p["count"]), "next": int(p["next"]), "active": bool(p["active"]), "tiers": tiers})
		if bool(p["active"]):
			out["active"].append(sid)
	return out


## 资格戳：计件 + 开关。只读试算和真打都用它判断「是不是同一份套装资格」
static func stamp(run: RunState) -> String:
	var f := facts(run)
	var parts: Array = ["on=%s" % str(f["on"])]
	for row in f["sets"]:
		var pieces: Array = []
		for t in row["tiers"]:
			pieces.append(int(t["pieces"]))
		parts.append("%s:%d:%s" % [row["id"], row["count"], ",".join(pieces.map(func(x): return str(x)))])
	return ";".join(parts)


## 套装那一份贡献（新数组，元素与追踪器档位共用、不复制资源）；关或无追踪器 = 空
static func contribution(run: RunState) -> Dictionary:
	var mods: Array[StatModifier] = []
	var rules: Array[AbilityRule] = []
	if run != null and run.tracker != null and on(run):
		mods = run.tracker.combat_mods()
		rules = run.tracker.combat_rules()
	return {"mods": mods, "rules": rules}


## 追踪器档位数组的指纹（档位对象 id + 每档 mods / rules 个数），编译前后对比用来证明并入的数组没改到档位
static func tracker_print(run: RunState) -> Array:
	var out: Array = []
	if run == null or run.tracker == null:
		return out
	for sid in facts(run)["active"]:
		for tier in run.tracker.active_tiers(StringName(sid)):
			out.append([sid, tier.get_instance_id(), tier.mods.size(), tier.rules.size()])
	return out


## 带套装开关的编译输入：[param sets_on] = null 按本趟开关；true / false 只管这一次编译，
## 其它键（词条效果、阶段加成……）原样。
## 宿主 compile_player 在「套装键关」或「无追踪器」时走的空数组分支在 4.7 里是无类型数组，赋给带类型变量报错返回 null；
## 所以这里一律让宿主走「键开 + 有追踪器」那条路，关 = 临时换一个不计件的空追踪器（只是编译入参，不进存档），
## 编完换回原追踪器与本趟快照。返回 {spec, sets_on, stamp, clean, bare}；clean = 原追踪器指纹前后一致
static func compile(run: RunState, sets_on: Variant = null, preview := true) -> Dictionary:
	if run == null:
		return {"spec": null, "sets_on": false, "stamp": "", "clean": true, "bare": false}
	var kept_snap: Dictionary = run.mod08
	var kept_tr: SetTracker = run.tracker
	var want: bool = on(run) if not (sets_on is bool) else sets_on
	var before := tracker_print(run)
	var st := stamp(run)
	var bare := not want or kept_tr == null
	run.mod08 = with_sets(kept_snap, true)
	if bare:
		run.tracker = empty_tracker(kept_tr)
	var spec := run.compile_player(preview)
	run.tracker = kept_tr
	run.mod08 = kept_snap
	var after := tracker_print(run)
	return {"spec": spec, "sets_on": want and kept_tr != null, "stamp": st, "clean": before == after, "bare": bare}


## 不计件的空追踪器：同一套定义、不绑棋盘（计件为空、贡献为空）
static func empty_tracker(like: SetTracker) -> SetTracker:
	var t := SetTracker.create(like.db if like != null else null)
	t.bind(null)
	return t


## 本趟快照的拷贝，只把 items.sets 换成 [param value]（来源记为 cfg）
static func with_sets(snap: Dictionary, value: bool) -> Dictionary:
	var out: Dictionary = snap.duplicate(true)
	var rows: Dictionary = out.get("keys", {})
	if not rows.has(Mod08ItemKeys.SETS):
		rows[Mod08ItemKeys.SETS] = {"configured": null, "value": true, "why": Mod08ItemKeys.WHY_ON, "source": Mod08ItemKeys.SRC_DEFAULT, "note": ""}
	var r: Dictionary = rows[Mod08ItemKeys.SETS]
	r["configured"] = value
	r["value"] = value
	r["source"] = Mod08ItemKeys.SRC_CFG
	r["why"] = Mod08ItemKeys.WHY_ON if value else Mod08ItemKeys.WHY_OFF
	out["keys"] = rows
	return out
