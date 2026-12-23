## ROLE-TAMER-01 驯兽师固有能力【驯服】（docs/plans/2026-12-23-beast-tamer.md「驯兽师」）：
## 打赢普通或精英野兽后，战利品屏多一个「带走幼崽」。选了它，这场掉的其他东西全部放弃；幼崽先弹获得提示，再落在地上。
##
## - 这一场能不能驯记在 `map.layout_meta[KEY]`（随地图存读）：`{"node", "enemy", "pup", "uids"}`，uids 是这一场尸体容器里的全部件。
##   这些件一件都没被拿走才能驯（拿过任何一件 = 已经选了战利品）；驯了就从待拾取里拿掉这些件，账清空 —— 读档也不能两边都拿。
## - 野兽对应哪只幼崽：它掉落表（`loot_chance`）里带【宠物】标签的那件；没有的野兽不给这个选项。
## - 幼崽按本场难度掷品质（0～2 档 = 绿到紫，品质只影响伤害），随机数从局种子、节点、野兽派生，不动别的随机流。
## - 解锁：累计打赢三种不同的野兽。记在 `meta.flags`（键 [constant BEATEN] + 野兽 id）；旧存档按图鉴补算（带出过某种野兽的专属掉落 = 打赢过它）
class_name TamerTame
extends RefCounted

const CHARACTER := &"tamer"
const KEY := "tamer_tame"
## TAMER-02【两手都要】：驯了以后这一场的战利品还能拿一件。`map.layout_meta[BOTH_KEY] = {"uids"}`（随地图存读）；拿走一件就把其余的清掉、账删掉
const BOTH_KEY := "tamer_both"
const WATCH_META := &"tamer_both_watch"
## meta.flags 里记「打赢过这种野兽」的键前缀（flags 是字符串 → 数）
const BEATEN := "beast_beaten:"
const UNLOCK_KINDS := 3
## 能驯的战斗类型（首领、猎手不行）
const FIGHTS: Array[StringName] = [&"battle", &"elite"]
## 拒绝原因（空串 = 能驯）
const R_NONE := "none"
const R_TAKEN := "taken"


## 野兽 [param enemy] 的幼崽（没有 = &""）
static func pup_of(enemies: EnemyDatabase, items: ItemDatabase, enemy: StringName) -> StringName:
	var def := enemies.enemy(enemy) if enemies != null else null
	if def == null or not def.is_wild() or items == null:
		return &""
	var keys: Array = def.loot_chance.keys()
	keys.sort()
	for k in keys:
		var d := items.get_def(StringName(String(k)))
		if d != null and d.has_tag(&"pet"):
			return d.id
	return &""


## 打赢一场后、战利品屏弹出前调用：驯兽师打赢普通 / 精英野兽就记下这一场能驯
static func offer(run: RunState, corpse: GridInventory) -> void:
	if run == null or run.map == null:
		return
	run.map.layout_meta.erase(KEY)     # 上一场没驯的作废
	if run.character_id != CHARACTER or corpse == null:
		return
	var battle: Dictionary = run.events.last_battle if run.events != null else {}
	if not StringName(String(battle.get("type", ""))) in FIGHTS:
		return
	var enemy := StringName(String((battle.get("content", {}) as Dictionary).get("enemy", "")))
	var pup := pup_of(run.enemies, run.items, enemy)
	if pup == &"":
		return
	var uids: Array = []
	for it in corpse.items():
		uids.append((it as ItemInstance).uid)
	run.map.layout_meta[KEY] = {"node": int(battle.get("node", -1)), "enemy": String(enemy), "pup": String(pup), "uids": uids}


## 现在能不能驯（"" = 能）
static func why(run: RunState) -> String:
	var rec := record(run)
	if rec.is_empty() or run.pending_loot == null:
		return R_NONE
	var loot := run.pending_loot
	for uid in rec.get("uids", []):
		if loot == null or not loot.has_item(int(uid)):
			return R_TAKEN
	return ""


static func record(run: RunState) -> Dictionary:
	if run == null or run.map == null:
		return {}
	return run.map.layout_meta.get(KEY, {}) as Dictionary


## 这一场的幼崽（界面写「带走焰狼崽」用）；没有 = null
static func pup_def(run: RunState) -> ItemDef:
	var rec := record(run)
	return run.items.get_def(StringName(String(rec.get("pup", "")))) if not rec.is_empty() and run.items != null else null


## 掷品质：难度越高越容易出好的。0 档 92% / 8% / 0%，12 档 42% / 33% / 25%
static func quality_for(run: RunState, rec: Dictionary) -> int:
	var lv := run.difficulty.level if run.difficulty != null else 0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:tame:%d:%s" % [run.run_seed, int(rec.get("node", -1)), String(rec.get("enemy", ""))])
	var r := rng.randf()
	var purple := lv / 48.0
	var blue := 0.08 + lv / 48.0
	if r < purple:
		return 2
	if r < purple + blue:
		return 1
	return 0


## 驯：放弃这一场的全部战利品，幼崽落在地上并弹获得提示。返回幼崽（不能驯 = null，什么都不动）
static func tame(run: RunState) -> ItemInstance:
	if why(run) != "":
		return null
	var rec := record(run)
	var def := pup_def(run)
	if def == null or run.storage == null:
		return null
	var inst := ItemInstance.create(def)
	inst.set_quality(quality_for(run, rec))
	if not run.storage.insert(inst):
		return null
	var both := preload("res://core/run/role_rules.gd").rank(run, "both") > 0
	if both and not (rec.get("uids", []) as Array).is_empty():
		run.map.layout_meta[BOTH_KEY] = {"uids": (rec.get("uids", []) as Array).duplicate()}     # TAMER-02：战利品留着，只能再拿一件
	else:
		for uid in rec.get("uids", []):
			run.pending_loot.remove(int(uid))
	run.map.layout_meta.erase(KEY)
	watch(run)
	run.record_source(inst, "tame")
	var lv := LevelModule.of(run)
	if lv != null:
		lv.note_gift(inst, true)
	return inst


## 战利品屏收了：这一场的「带走幼崽」「两手都要」都作废
static func forget(run: RunState) -> void:
	if run != null and run.map != null:
		run.map.layout_meta.erase(KEY)
		run.map.layout_meta.erase(BOTH_KEY)


#region 两手都要（TAMER-02）
## 还能从这一场的战利品里再拿一件
static func both_open(run: RunState) -> bool:
	return run != null and run.map != null and run.pending_loot != null and run.map.layout_meta.has(BOTH_KEY)


## 还在待拾取里、可以拿的那几件 uid
static func both_left(run: RunState) -> Array[int]:
	var out: Array[int] = []
	if not both_open(run):
		return out
	for u in (run.map.layout_meta[BOTH_KEY] as Dictionary).get("uids", []):
		if run.pending_loot.has_item(int(u)):
			out.append(int(u))
	return out


## 盯住待拾取（驯了以后、读档后、待拾取换了容器后都调一次）
static func watch(run: RunState) -> void:
	if not both_open(run) or run.pending_loot.has_meta(WATCH_META):
		return
	run.pending_loot.set_meta(WATCH_META, true)
	var loot := run.pending_loot
	loot.changed.connect(func() -> void:
		if run.pending_loot == loot:
			settle(run))


## 待拾取变了：有一件被拿到背包或地上 = 用掉了这一次，其余的清掉，先弹获得提示
static func settle(run: RunState) -> void:
	if not both_open(run):
		return
	var rec: Dictionary = run.map.layout_meta[BOTH_KEY]
	var took := -1
	for u in rec.get("uids", []):
		var uid := int(u)
		if run.pending_loot.has_item(uid):
			continue
		if (run.board != null and run.board.has_item(uid)) or (run.storage != null and run.storage.has_item(uid)):
			took = uid
			break
	if took < 0:
		return
	run.map.layout_meta.erase(BOTH_KEY)
	for u in rec.get("uids", []):
		if int(u) != took and run.pending_loot.has_item(int(u)):
			run.pending_loot.remove(int(u))
	var inst: ItemInstance = run.board.get_item(took) if run.board.has_item(took) else run.storage.get_item(took)
	var lv := LevelModule.of(run)
	if lv != null and inst != null:
		lv.note_gift(inst, run.storage.has_item(took))
#endregion


#region 解锁
## 打赢一场后记一笔：野兽记进 meta.flags（键 [constant BEATEN] + id）
static func note_win(meta: MetaState, enemies: EnemyDatabase, enemy: StringName) -> void:
	if meta == null or enemies == null:
		return
	var def := enemies.enemy(enemy)
	if def == null or def.species != &"beast":
		return
	meta.flags[BEATEN + String(enemy)] = 1


## 打赢过的野兽（记录 + 图鉴补算），id 升序
static func beaten(meta: MetaState, enemies: EnemyDatabase) -> Array[String]:
	var out: Array[String] = []
	if meta == null:
		return out
	for k in meta.flags:
		if String(k).begins_with(BEATEN) and int(meta.flags[k]) > 0:
			out.append(String(k).substr(BEATEN.length()))
	if enemies != null:
		for eid in enemies.enemy_ids():
			var def := enemies.enemy(eid)
			if def == null or def.species != &"beast" or out.has(String(def.id)):
				continue
			for k in def.loot_chance.keys():
				if meta.codex_lit(StringName(String(k))) and _only_from(enemies, String(k), def.id):
					out.append(String(def.id))
					break
	out.sort()
	return out


## 这件掉落只有 [param who] 一种野兽会掉（共用的肉不算证据）
static func _only_from(enemies: EnemyDatabase, item: String, who: StringName) -> bool:
	for eid in enemies.enemy_ids():
		var def := enemies.enemy(eid)
		if def != null and def.id != who and def.loot_chance.has(item):
			return false
	return true


static func unlocked(meta: MetaState, enemies: EnemyDatabase) -> bool:
	return beaten(meta, enemies).size() >= UNLOCK_KINDS
#endregion
