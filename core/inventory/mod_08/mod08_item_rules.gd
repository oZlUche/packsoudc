## MOD-08：物品构筑与编译的规则（纯函数，入参不改）。分别返回投放许可、结算增量与只读编译视图；
## 宿主按事件号只提交一次增量。关闭不额外抽取、不收费、不写新进度；已有实例状态（锁、零耐久、旧词条、军功）原样保留。
class_name Mod08ItemRules
extends RefCounted

const K := preload("res://core/inventory/mod_08/mod08_item_keys.gd")

const WHY_DUP := "duplicate_event"
const WHY_LOCKED := "already_locked"

## 编译器里受本卡管的层，按原顺序（BattleCompiler 3b → 4 → 4b'；扎根锁在棋盘上）
const LAYERS: Array[Dictionary] = [
	{"layer": "affixes", "key": K.AFFIX_EFFECTS, "at": "BattleCompiler 3b BuildLayers.apply_affixes"},
	{"layer": "solo_bags", "key": K.AFFIX_EFFECTS, "at": "BattleCompiler 3b BuildLayers.apply_solo_bags"},
	{"layer": "set_mods", "key": K.SETS, "at": "RunState.compile_player tracker.combat_mods"},
	{"layer": "set_rules", "key": K.SETS, "at": "RunState.compile_player tracker.combat_rules"},
	{"layer": "growth_stage", "key": K.GROWTH_EFFECTS, "at": "BattleCompiler 4b' GrowthProfile.current + bonuses"},
	{"layer": "growth_locks", "key": K.GROWTH_EFFECTS, "at": "GridInventory.growth_locks"},
]


#region 投放许可
## 普通搜索：额外背包放不放；搜索随机流续抽版本只看原开关（关额外包不换随机算法）。
## facts：build_sample、kind_search、detached、resource
static func search_drop(snap: Dictionary, f: Dictionary) -> Dictionary:
	var sample := bool(f.get("build_sample", false))
	var base := sample and bool(f.get("kind_search", false)) and not bool(f.get("detached", false)) and not bool(f.get("resource", false))
	var extra := base and K.on(snap, K.EXTRA_BAGS)
	return {"extra_ids": extra, "resume_rng": sample, "why": "" if extra or not base else K.why(snap, K.EXTRA_BAGS)}


## 新实物打词条（只新件；旧词条不动）。facts：build_sample
static func may_stamp(snap: Dictionary, f: Dictionary) -> Dictionary:
	if not bool(f.get("build_sample", false)):
		return {"ok": false, "why": "host"}
	if not K.on(snap, K.AFFIX_NEW):
		return {"ok": false, "why": K.why(snap, K.AFFIX_NEW)}
	return {"ok": true, "why": ""}
#endregion


#region 只读编译视图（交 MOD-10）
static func compile_view(snap: Dictionary) -> Dictionary:
	var out := {}
	for l in LAYERS:
		out[l["layer"]] = K.on(snap, l["key"])
	return out
#endregion


#region 结算增量
## 走了 [param delta] 步：哪些件长多少。rows：{uid, fuel, dormant}
static func on_steps(snap: Dictionary, delta: int, rows: Array) -> Dictionary:
	var grow := {}
	if delta > 0 and K.on(snap, K.GROWTH):
		for r in rows:
			if String(r.get("fuel", "")) == "steps" and not bool(r.get("dormant", false)):
				grow[int(r["uid"])] = delta
	return {"grow": grow}


## 一场结束：军功增量与耐久扣减。f：{event, won, smite}；rows：{uid, fuel, honor_pts, wear, fed, wear_free, saved}；
## applied：已提交过的事件号（重发不重复记）
static func on_battle(snap: Dictionary, f: Dictionary, rows: Array, applied: Array = []) -> Dictionary:
	var ev := String(f.get("event", ""))
	var out := {"event": ev, "honor": {}, "wear": {}, "why": ""}
	if ev != "" and applied.has(ev):
		out["why"] = WHY_DUP
		return out
	var honor: Dictionary = out["honor"]
	var wear: Dictionary = out["wear"]
	for r in rows:
		var uid := int(r["uid"])
		if K.on(snap, K.HONOR) and bool(f.get("won", false)) and String(r.get("fuel", "")) == "honor" and int(r.get("honor_pts", 0)) > 0:
			honor[uid] = int(r["honor_pts"])
		if K.on(snap, K.WEAR) and not bool(f.get("smite", false)) and bool(r.get("wear", false)) and bool(r.get("fed", false)) \
				and not bool(r.get("wear_free", false)) and not bool(r.get("saved", false)):
			wear[uid] = 1
	return out


## 离开作战棋盘：要不要按原规则清零。对应的累计键关了就不清（不把已长到的改回初始）。row：{fuel, reset_on_leave}
static func on_leave(snap: Dictionary, row: Dictionary) -> bool:
	if not bool(row.get("reset_on_leave", false)):
		return false
	match String(row.get("fuel", "")):
		"steps":
			return K.on(snap, K.GROWTH)
		"honor":
			return K.on(snap, K.HONOR)
	return false
#endregion


#region 锁
## 预览（只看，不收费）恒可；提交新锁：键关拒绝、零收费；已锁的仍受保护；解锁不受键影响。
## action：preview / commit / unlock；f：{locked, fee}
static func lock(snap: Dictionary, action: String, f: Dictionary) -> Dictionary:
	var locked := bool(f.get("locked", false))
	match action:
		"preview":
			return {"ok": true, "why": "", "fee": 0, "protected": locked}
		"unlock":
			return {"ok": locked, "why": "", "fee": 0, "protected": false}
		"commit":
			if locked:
				return {"ok": false, "why": WHY_LOCKED, "fee": 0, "protected": true}
			if not K.on(snap, K.AFFIX_LOCK):
				return {"ok": false, "why": K.why(snap, K.AFFIX_LOCK), "fee": 0, "protected": false}
			return {"ok": true, "why": "", "fee": maxi(0, int(f.get("fee", 0))), "protected": true}
	return {"ok": false, "why": "unknown", "fee": 0, "protected": locked}


## 旧锁一律受保护（与键无关）
static func protected(f: Dictionary) -> bool:
	return bool(f.get("locked", false))
#endregion


#region 守恒核对
## 前后两份实例快照（uid → {locked, charges, affixes, honor, stage}）：不许被改写回初始状态。
## allowed：{uid: [字段]} 本次合法改动（宿主提交的增量）。返回违例列表
static func audit(before: Dictionary, after: Dictionary, allowed: Dictionary = {}) -> Array[String]:
	var bad: Array[String] = []
	for uid in before:
		if not after.has(uid):
			continue
		var b: Dictionary = before[uid]
		var a: Dictionary = after[uid]
		var ok: Array = allowed.get(uid, [])
		if bool(b.get("locked", false)) and not bool(a.get("locked", false)) and not ok.has("locked"):
			bad.append("%s:lock_lost" % uid)
		if int(b.get("charges", -1)) == 0 and int(a.get("charges", -1)) != 0 and not ok.has("charges"):
			bad.append("%s:free_repair" % uid)
		if b.get("affixes", {}) != a.get("affixes", {}) and not ok.has("affixes"):
			bad.append("%s:affixes_changed" % uid)
		if int(a.get("honor", 0)) < int(b.get("honor", 0)):
			bad.append("%s:honor_lost" % uid)
		if int(a.get("stage", 0)) < int(b.get("stage", 0)) and not ok.has("stage"):
			bad.append("%s:stage_reset" % uid)
	return bad


## 交 MOD-10：每个键的唯一写点与编译层
static func write_points() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row in K.KEYS:
		var layers: Array[String] = []
		for l in LAYERS:
			if l["key"] == row["key"]:
				layers.append(String(l["layer"]))
		out.append({"key": row["key"], "write": row["write"], "owner": row["owner"], "layers": layers})
	return out
#endregion
