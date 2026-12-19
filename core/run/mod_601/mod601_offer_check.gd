## MOD-601：普通升级选牌收起后，经背包把最后一件武器移走，再从等级栏重开点原候选 —— 读数与确认前复核（只读）。
##
## 不改宿主、不改棋盘、不换候选：只读 [member LevelModule.offer_ids]、[method LevelModule.eligible]、棋盘与地上的武器、
## [method RunState.compile_player] 编出来的武器数值（看选中的牌在空手与再装备时有没有作用对象）。
## 复核在副本上分四档：合格 / 可换牌（同批还有合格的）/ 可恢复（地上就有武器能放回，或还有跳过、刷新、删除次数）/ 卡死。
class_name Mod601OfferCheck
extends RefCounted

const OK := "合格"
const SWAP := "可换牌"
const RECOVER := "可恢复"
const STUCK := "卡死"
## 看的武器数值
const STATS: Array[StringName] = [&"damage", &"haste", &"stamina_cost", &"crit_chance", &"crit_damage"]


static func is_weapon(inst: ItemInstance) -> bool:
	return inst != null and inst.def != null and inst.def.has_tag(&"weapon")


## 棋盘上的武器 uid（升序）
static func weapons(run: RunState) -> Array[int]:
	return _weapons_in(run.board if run != null else null)


## 脚下地上的武器 uid（升序）
static func ground_weapons(run: RunState) -> Array[int]:
	return _weapons_in(run.storage if run != null else null)


static func _weapons_in(c: ItemContainer) -> Array[int]:
	var out: Array[int] = []
	if c == null:
		return out
	for inst in c.items():
		if is_weapon(inst):
			out.append((inst as ItemInstance).uid)
	out.sort()
	return out


## 摆着的这一批：[{i, id, requires, eligible}]
static func offer_rows(lv: LevelModule) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if lv == null:
		return out
	for i in lv.offer_ids.size():
		var cid := StringName(lv.offer_ids[i])
		out.append({"i": i, "id": String(cid), "requires": String(lv.rules().card(cid).get("requires", "")), "eligible": lv.eligible(cid)})
	return out


## 第一张要武器的牌的下标（没有 -1）
static func weapon_card(lv: LevelModule) -> int:
	for r in offer_rows(lv):
		if String(r["requires"]) == String(LevelRules.REQ_WEAPON):
			return int(r["i"])
	return -1


## 编一次玩家（预览，不抽随机）：{uid: {stat: 定点值}}，只列武器
static func weapon_stats(run: RunState) -> Dictionary:
	var out := {}
	if run == null:
		return out
	var spec := run.compile_player(true)
	for item in spec.items:
		if not item.tags.has(&"weapon"):
			continue
		var row := {}
		for k in STATS:
			if item.stats != null and item.stats.has(k):
				row[String(k)] = item.stats.total_of(k)     # 定点：+4% 这种取整后看不出
		out[item.source_uid] = row
	return out


## 确认前复核（只读）：{accept, kind, why, others}
static func judge(run: RunState, lv: LevelModule, i: int) -> Dictionary:
	if lv == null or i < 0 or i >= lv.offer_ids.size():
		return {"accept": false, "kind": STUCK if lv == null else _fallback(run, lv, -1, ""), "why": "空位", "others": []}
	var rows := offer_rows(lv)
	var row: Dictionary = rows[i]
	var others: Array = rows.filter(func(r: Dictionary) -> bool: return int(r["i"]) != i and bool(r["eligible"])).map(func(r: Dictionary) -> int: return int(r["i"]))
	if bool(row["eligible"]):
		return {"accept": true, "kind": OK, "why": "", "others": others}
	var why := "背包里缺武器" if String(row["requires"]) == String(LevelRules.REQ_WEAPON) and weapons(run).is_empty() else "不合格"
	if not others.is_empty():
		return {"accept": false, "kind": SWAP, "why": why, "others": others}
	return {"accept": false, "kind": _fallback(run, lv, i, String(row["requires"])), "why": why, "others": others}


static func _fallback(run: RunState, lv: LevelModule, _i: int, requires: String) -> String:
	if requires == String(LevelRules.REQ_WEAPON) and not ground_weapons(run).is_empty():
		return RECOVER
	if lv.skips_left() + lv.rerolls_left() + lv.removals_left() > 0:
		return RECOVER
	return STUCK


## 选牌相关的读数
static func snap(run: RunState, lv: LevelModule) -> Dictionary:
	return {"offer": lv.offer_ids.duplicate(), "picks_done": lv.picks_done, "pending": lv.pending(), "draws": lv.draws,
		"taken": lv.taken.duplicate(), "board_weapons": weapons(run), "ground_weapons": ground_weapons(run)}
