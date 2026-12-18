## MOD-08：物品构筑与编译的规则（纯函数，入参不改）。分别返回投放许可、结算增量与只读编译视图；
## 宿主按事件号只提交一次增量。关闭不额外抽取、不收费、不写新进度；已有实例状态（锁、零耐久、旧词条、军功）原样保留。
class_name Mod08ItemRules
extends RefCounted

const K := preload("res://core/inventory/mod_08/mod08_item_keys.gd")

const WHY_DUP := "duplicate_event"
const WHY_SLOT := "slot_change"     # 已锁件不能换位
const WHY_PENDING := "pending"      # 已付待选未结，不发起新加工
## P05 加工锁位（AffixRefresh.LOCK_KEY 在词条数据里；待选凭据在实例 state 上）
const LOCK_KEY := "lock"
const HOLD_KEY := "process_hold"

## 编译器里受本卡管的层，按原顺序（BattleCompiler 3b → 4 → 4b'；扎根锁在棋盘上）
const LAYERS: Array[Dictionary] = [
	{"layer": "affixes", "key": K.AFFIX_EFFECTS, "at": "BattleCompiler 3b BuildLayers.apply_affixes"},
	{"layer": "solo_bags", "key": K.SOLO_BAGS, "at": "BattleCompiler 3b BuildLayers.apply_solo_bags"},
	{"layer": "set_mods", "key": K.SETS, "at": "player compile: tracker.combat_mods"},
	{"layer": "set_rules", "key": K.SETS, "at": "player compile: tracker.combat_rules"},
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
## 走了 [param delta] 步：哪些件长多少。rows：{uid, fuel, dormant, in_bag, speed}（资格同原版：走步、不休眠、整件在包里；
## speed 是宿主给的倍率，默认 1）。暂停期间不累计、不补算
static func on_steps(snap: Dictionary, delta: int, rows: Array) -> Dictionary:
	var grow := {}
	if delta > 0 and K.on(snap, K.GROWTH):
		for r in rows:
			if String(r.get("fuel", "")) == "steps" and not bool(r.get("dormant", false)) and bool(r.get("in_bag", true)):
				grow[int(r["uid"])] = delta * maxi(1, int(r.get("speed", 1)))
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


#region 加工锁位（Codex 12-17 item-views-08 第 1 条）
## 刷新报价与提交资格。f：{slot, lock_slot（-1 = 无锁位）, fee（本次刷新费）, pending（已付待选未结）}。
## 无锁件首次付费刷新会锁位：新锁键关时拒绝、零收费。已锁件只能在原位报价、刷新，照收刷新费，不另收锁位费，不受新锁键影响。
## 玩家防误操作锁（state.locked）不参与，也解不了加工位和待选保护。报价只读，不扣不锁
static func quote(snap: Dictionary, f: Dictionary) -> Dictionary:
	var slot := int(f.get("slot", -1))
	var lock_slot := int(f.get("lock_slot", -1))
	var fee := maxi(0, int(f.get("fee", 0)))
	if bool(f.get("pending", false)):
		return {"ok": false, "why": WHY_PENDING, "fee": 0, "first_lock": false}
	if lock_slot >= 0:
		if slot != lock_slot:
			return {"ok": false, "why": WHY_SLOT, "fee": 0, "first_lock": false}
		return {"ok": true, "why": "", "fee": fee, "first_lock": false}
	if not K.on(snap, K.AFFIX_LOCK):
		return {"ok": false, "why": K.why(snap, K.AFFIX_LOCK), "fee": 0, "first_lock": true}
	return {"ok": true, "why": "", "fee": fee, "first_lock": true}


## 受保护：有加工锁位或已付待选（与键无关；玩家锁不算）
static func protected(f: Dictionary) -> bool:
	return int(f.get("lock_slot", -1)) >= 0 or bool(f.get("pending", false))
#endregion


#region 守恒核对
## 前后两份实例快照（uid → {lock_slot, hold, charges, affixes, honor, stage}）：不许被改写回初始状态。
## allowed：{uid: [字段]} 本次合法改动（宿主提交的增量）。返回违例列表
static func audit(before: Dictionary, after: Dictionary, allowed: Dictionary = {}) -> Array[String]:
	var bad: Array[String] = []
	for uid in before:
		if not after.has(uid):
			continue
		var b: Dictionary = before[uid]
		var a: Dictionary = after[uid]
		var ok: Array = allowed.get(uid, [])
		if int(b.get("lock_slot", -1)) >= 0 and int(a.get("lock_slot", -1)) != int(b.get("lock_slot", -1)) and not ok.has("lock_slot"):
			bad.append("%s:lock_lost" % uid)
		if bool(b.get("hold", false)) and not bool(a.get("hold", false)) and not ok.has("hold"):
			bad.append("%s:hold_lost" % uid)
		if int(b.get("charges", -1)) == 0 and int(a.get("charges", -1)) != 0 and not ok.has("charges"):
			bad.append("%s:free_repair" % uid)
		if b.get("affixes", {}) != a.get("affixes", {}) and not ok.has("affixes"):
			bad.append("%s:affixes_changed" % uid)
		if int(a.get("honor", 0)) < int(b.get("honor", 0)):
			bad.append("%s:honor_lost" % uid)
		if int(a.get("stage", 0)) < int(b.get("stage", 0)) and not ok.has("stage"):
			bad.append("%s:stage_reset" % uid)
	return bad


## 交 MOD-10：每个键的存档字段与编译层（唯一写点由 tools/mod_08_items.gd 补上）
static func key_layers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row in K.KEYS:
		var layers: Array[String] = []
		for l in LAYERS:
			if l["key"] == row["key"]:
				layers.append(String(l["layer"]))
		out.append({"key": row["key"], "owner": row["owner"], "layers": layers})
	return out
#endregion
