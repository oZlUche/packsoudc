## MOD-514：旧局档（v1）的保险箱、按点暂存、携入价值与地图增益搬进模块（RunMigrations._v1_to_v2）—— 核查用，不改宿主、不碰玩家档。
##
## 做法：从一份当前版本的局档手工降成 v1 副本（[method to_v1]），另按 v2 的写法造一份等价对照（[method to_v2]），
## 两份都走 [method RunMigrations.upgrade] 升到当前版本，再用 [method RunState.from_dict] 真实加载，比可取的物品与锁定。
## 冲突（新旧键并存、只给一半）只列结果，不定覆盖规则。
class_name Mod514LegacyMove
extends RefCounted

## 开关：关掉只停本项核查
const SWITCH := &"save.legacy_module_move"
## v1 顶层的旧键（搬完应当一个不剩）
const OLD_KEYS: Array[String] = ["safe", "safe_locked", "carry_in_value", "node_storages", "faith_rituals", "faith_stat_bonus", "altar_used"]


## 当前版本局档 → v1 副本：模块里的四组搬回顶层旧键。[param parts] 控制搬哪几组（safe / safe_inv / safe_lock / carry / nodes / map）
static func to_v1(cur: Dictionary, parts: Array = ["safe_inv", "safe_lock", "carry", "nodes", "map"]) -> Dictionary:
	var d := cur.duplicate(true)
	var mods: Dictionary = d.get("modules", {})
	var safe: Dictionary = mods.get("safe", {})
	if parts.has("safe_inv"):
		d["safe"] = safe.get("inventory", null)
		safe.erase("inventory")
	if parts.has("safe_lock"):
		d["safe_locked"] = bool(safe.get("locked", false))
		safe.erase("locked")
	if safe.is_empty() or (parts.has("safe_inv") and parts.has("safe_lock") and safe.keys() == ["sealed"] and (safe["sealed"] as Array).is_empty()):
		mods.erase("safe")
	if parts.has("carry") and mods.has("countdown"):
		d["carry_in_value"] = int((mods["countdown"] as Dictionary).get("carry_value", 0))
		mods.erase("countdown")
	if parts.has("nodes") and mods.has("node_storage"):
		d["node_storages"] = (mods["node_storage"] as Dictionary).get("nodes", {})
		mods.erase("node_storage")     # v1 没有落点（spots）：回来时重新铺
	if parts.has("map") and mods.has("buff"):
		var buffs: Dictionary = d.get("buffs", {}) if d.get("buffs", {}) is Dictionary else {}
		buffs["map"] = (mods["buff"] as Dictionary).get("map", [])
		d["buffs"] = buffs
		mods.erase("buff")
	d["modules"] = mods
	d["version"] = 1
	return d


## v1 → 按 v2 写法手工造的等价对照（不走迁移代码）：旧键原样搬进 modules，再标 v2
static func to_v2(v1: Dictionary) -> Dictionary:
	var d := v1.duplicate(true)
	var mods: Dictionary = d.get("modules", {}) if d.get("modules", {}) is Dictionary else {}
	if d.has("safe") or d.has("safe_locked"):
		var s: Dictionary = (mods.get("safe", {}) as Dictionary).duplicate(true) if mods.get("safe", {}) is Dictionary else {}
		if d.has("safe"):
			s["inventory"] = d["safe"]
		if d.has("safe_locked"):
			s["locked"] = bool(d["safe_locked"])
		mods["safe"] = s
	if d.has("carry_in_value"):
		mods["countdown"] = {"carry_value": int(d["carry_in_value"])}
	if d.has("node_storages"):
		mods["node_storage"] = {"nodes": d["node_storages"]}
	var buffs: Dictionary = d.get("buffs", {}) if d.get("buffs", {}) is Dictionary else {}
	if buffs.has("map"):
		mods["buff"] = {"map": buffs["map"]}
		buffs.erase("map")
		d["buffs"] = buffs
	for k in OLD_KEYS:
		d.erase(k)
	d["modules"] = mods
	d["version"] = 2
	return d


## 升完还留着的旧键
static func old_left(d: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for k in OLD_KEYS:
		if d.has(k):
			out.append(k)
	if (d.get("buffs", {}) is Dictionary) and (d["buffs"] as Dictionary).has("map"):
		out.append("buffs.map")
	return out


## 加载后可取的东西：保险箱 [uid, id]（件数 = 行数） 与锁定、各点暂存、携入价值、地图增益
static func look(run: RunState) -> Dictionary:
	if run == null:
		return {"loaded": false}
	var safe := SafeModule.of(run)
	var rows: Array = []
	if safe != null and safe.inventory != null:
		for inst in safe.inventory.items():
			var it := inst as ItemInstance
			rows.append([it.uid, String(it.def.id)])
		rows.sort()
	var nodes := {}
	var ns := NodeStorageModule.of(run)
	if ns != null:
		for nid in ns.nodes:
			var list: Array = []
			for inst in ns.nodes[nid]:
				list.append([(inst as ItemInstance).uid, String((inst as ItemInstance).def.id)])
			list.sort()
			nodes[str(nid)] = list
	var cd := CountdownModule.of(run)
	var bm := BuffModule.of(run)
	return {"loaded": true, "safe": rows, "locked": safe.locked if safe != null else false,
		"sealed": (safe.sealed.keys() if safe != null else []).map(func(x): return int(x)), "nodes": nodes,
		"carry": cd.carry_value if cd != null else -1, "map": (bm.entries.duplicate(true) if bm != null else [])}


## 升级 + 真实加载
static func load_of(d: Dictionary, chapter: ChapterDef, items: ItemDatabase, enemies: EnemyDatabase, sets: SetDatabase) -> Dictionary:
	var up := RunMigrations.upgrade(d)
	var run := RunState.from_dict(up, chapter, items, enemies, sets)
	return {"up": up, "run": run, "look": look(run)}


## 两份加载结果逐项比，返回不同的项名
static func diff(a: Dictionary, b: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for k in ["loaded", "safe", "locked", "sealed", "nodes", "carry", "map"]:
		if JSON.stringify(a.get(k)) != JSON.stringify(b.get(k)):
			out.append(k)
	return out


## 开关看法：写了 false 才关
static func on(switches: Dictionary) -> bool:
	return bool(switches.get(String(SWITCH), true)) if switches != null else true
