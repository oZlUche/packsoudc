## GALLERY-01 陈列室的局内那半：这一局打赢过谁、每件打出多少伤害、出发时背包怎么摆的（[member RunState.gallery]，跟局内存档走）。
## 只看不动：不碰随机数、战斗和掉落。结算时 [method candidates] 列出能做成雕像的，[method commit] 把次数和出发背包记到局外
extends RefCounted

const Gallery := preload("res://core/meta/gallery.gd")
## 对局记录里记几件的伤害（出征记录页「伤害」那一栏）
const HITS := 8
const LANGS: Array[String] = ["zh", "en"]


#region 局内记
## 出发那一刻的背包
static func on_depart(run: RunState) -> void:
	if run == null or run.board == null:
		return
	var rows: Array = []
	for inst: ItemInstance in run.board.items():
		rows.append([String(inst.def.id), inst.origin.x, inst.origin.y, inst.rotation])
	run.gallery["depart"] = {"size": [run.board.size.x, run.board.size.y], "rows": rows}


## 打完一场（每场只叫一次）。伤害胜负都算，打赢的另记一行
static func on_battle(run: RunState, r: BattleResult, won: bool) -> void:
	var last := run.events.last_battle
	var fought := r != null and not r.log.is_empty() and not bool(last.get("smite", false))
	var names := _defs_of(last.get("player", null))
	var used: Array[String] = []
	if fought:
		var dmg: Dictionary = run.gallery.get_or_add("dmg", {})
		for row in DamageMeter.of_result(r, 0).rows(DamageMeter.ITEM):
			var uid := str(row["key"])
			dmg[uid] = int(dmg.get(uid, 0)) + int(row["amount"])
			var id := String(names.get(int(row["key"]), ""))
			if id != "" and not used.has(id):
				used.append(id)
	var enemy := String((last.get("content", {}) as Dictionary).get("enemy", ""))
	if not won or enemy == "":
		return
	var f := {"enemy": enemy, "boss": String(last.get("type", "")) == "core"}
	if fought:
		f["sec"] = snappedf(r.duration_sec(), 0.1)
		f["used"] = used
		var hit := last_hit(r)
		if names.has(hit):
			f["last"] = String(names[hit])
	(run.gallery.get_or_add("fights", []) as Array).append(f)


## 最后让对手掉血的那一下是哪件打的（uid；不是道具打的 0）
static func last_hit(r: BattleResult) -> int:
	for i in range(r.log.size() - 1, -1, -1):
		var e := r.log[i] as BattleEvent
		if e.name == BattleEvent.DAMAGE and e.side == 1 and e.get_int(&"amount") > 0:
			var key := DamageMeter.classify(e, 0)
			return int(key[1]) if not key.is_empty() and key[0] == DamageMeter.ITEM else 0
	return 0


## 开战时背包里的 uid → 定义 id
static func _defs_of(spec: CombatantSpec) -> Dictionary:
	var out := {}
	if spec != null and spec.board != null:
		for inst: ItemInstance in spec.board.items():
			out[inst.uid] = String(inst.def.id)
	return out
#endregion


#region 结算
## 这一局能做成雕像的：{items: […], enemies: […]}，每个就是一座雕像要存的内容。同种道具只列一件（伤害高的）、同一个敌人只列最后一场。
## 结算进局外会给道具换编号，要在那之前算
static func candidates(run: RunState, result: RunResult, items: ItemDatabase, enemies: EnemyDatabase) -> Dictionary:
	var out := {"items": [], "enemies": []}
	if run == null or result == null:
		return out
	var base := {"run": result.run_id, "map": String(result.chapter_id), "diff": Pact.record_id(result.difficulty_id, result.difficulty_points), "char": String(result.character_id)}
	var dmg: Dictionary = run.gallery.get("dmg", {})
	var by_def := {}
	for inst: ItemInstance in run._owned_now():
		if not result.destinations.has(inst.uid) or String(result.destinations[inst.uid].get("target", "")) == RunResult.TARGET_RECLAIMED or inst.def.shape == null:
			continue
		var s := base.merged({"kind": Gallery.ITEM, "ref": String(inst.def.id), "names": {}, "cells": _pairs(inst.def.shape.cells_rotated(0)), "rarity": inst.rarity()})
		for lang in LANGS:
			s["names"][lang] = Names.of_item(inst, lang)
		if not ItemAffixes.of(inst).is_empty():
			s["affixes"] = ItemAffixes.of(inst).duplicate(true)
		if int(dmg.get(str(inst.uid), 0)) > 0:
			s["dmg"] = int(round(StatMath.to_float(int(dmg[str(inst.uid)]))))
		var old: Dictionary = by_def.get(inst.def.id, {})
		if old.is_empty() or _better(s, old):
			by_def[inst.def.id] = s
	out["items"] = by_def.values()
	out["items"].sort_custom(_better)
	var seen := {}
	var fights: Array = run.gallery.get("fights", [])
	for i in range(fights.size() - 1, -1, -1):
		var f: Dictionary = fights[i]
		var def := enemies.enemy(StringName(String(f["enemy"]))) if enemies != null else null
		if def == null or seen.has(f["enemy"]):
			continue
		seen[f["enemy"]] = true
		var side := 3 if bool(f["boss"]) else 2
		var cells: Array[Vector2i] = []
		for n in side * side:
			cells.append(Vector2i(n % side, floori(float(n) / side)))
		var s := base.merged({"kind": Gallery.ENEMY, "ref": f["enemy"], "names": {}, "cells": _pairs(cells), "boss": f["boss"]})
		for lang in LANGS:
			s["names"][lang] = Names.of(def, lang)
		for key in ["sec", "used"]:
			if f.has(key):
				s[key] = f[key]
		var weapon := items.get_def(StringName(String(f.get("last", "")))) if items != null else null
		if weapon != null:
			s["last"] = f["last"]
			s["last_names"] = {}
			for lang in LANGS:
				s["last_names"][lang] = Names.of(weapon, lang)
		out["enemies"].append(s)
	out["enemies"].sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return bool(a["boss"]) and not bool(b["boss"]))
	return out


static func _better(a: Dictionary, b: Dictionary) -> bool:
	if int(a.get("dmg", 0)) != int(b.get("dmg", 0)):
		return int(a.get("dmg", 0)) > int(b.get("dmg", 0))
	if a["rarity"] != b["rarity"]:
		return a["rarity"] > b["rarity"]
	return a["ref"] < b["ref"]


static func _pairs(cells: Array[Vector2i]) -> Array:
	return cells.map(func(c: Vector2i) -> Array: return [c.x, c.y])


## 局外记账刚写完（对局记录第一行就是这一局）：打赢次数、打出伤害最多的几件、出发背包、按先后拿的牌；候选敌人补上「第几次」
static func commit(meta: MetaState, run: RunState, options: Dictionary) -> void:
	if meta == null or run == null:
		return
	meta.gallery.note_wins(run.gallery.get("fights", []))
	if meta.gallery.counted_all:
		for s: Dictionary in options.get("enemies", []):
			s["nth"] = int(meta.gallery.wins[s["ref"]])
	if meta.history.is_empty():
		return
	var hits: Array = options.get("items", []).filter(func(s: Dictionary) -> bool: return s.has("dmg"))     # 已按伤害从高到低
	if not hits.is_empty():
		meta.history[0]["dmg"] = hits.slice(0, HITS).map(func(s: Dictionary) -> Array: return [s["ref"], s["dmg"]])
	if run.gallery.has("depart"):
		meta.history[0]["depart"] = run.gallery["depart"].duplicate(true)
		var lv := LevelModule.of(run)
		if lv != null and not lv.taken.is_empty():
			meta.history[0]["turn"] = lv.taken.keys()
#endregion
