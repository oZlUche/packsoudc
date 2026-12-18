## MOD-278：强化首领的称号、持物与保底清单。
##
## [method plan] 只读：图上每个有敌人的核心点（以及敌人 id 在映射里、但不是核心的点）一行，说清映射到没有、
## 会写哪个称号（各语言）、多带哪件、是否进保底、物品定义缺不缺、是不是已处理过。
## [method apply] 只对新图生效：写法与原 DifficultyMap.upgrade_bosses 相同（称号非空才写、多语非空才写、物品有定义才追加到 items 与
## guaranteed_drops 末尾，原有装备与保底顺序不动）；已打过 `upgraded` 的点跳过，所以重试、读回再跑都不重复追加。
## 只处理开局配置；守卫联动（place_guard）与胜后投放不在这里。
class_name Mod278Boss
extends RefCounted

const K := preload("res://core/run/mod_278/mod278_keys.gd")
const DONE_KEY := "upgraded"
const TITLE_KEY := DifficultyMap.TITLE_KEY
const TITLES_KEY := DifficultyMap.TITLES_KEY


static func _row(node: MapNode, def: DifficultyDef, items: ItemDatabase) -> Dictionary:
	var enemy := String(node.content.get("enemy", ""))
	var up: Variant = def.boss_upgrades.get(enemy, null) if def != null else null
	var row := {"node": node.id, "enemy": enemy, "core": node.type == &"core", "mapped": up is Dictionary, "done": bool(node.content.get(DONE_KEY, false))}
	if not (up is Dictionary):
		row["will"] = "unmapped" if row["core"] else "not_core"
		return row
	var d := up as Dictionary
	var item := String(d.get("item", ""))
	var titles: Variant = d.get(TITLES_KEY, {})
	row["title"] = String(d.get(TITLE_KEY, ""))
	row["titles"] = (titles as Dictionary).duplicate() if titles is Dictionary else {}
	row["item"] = item
	row["item_ok"] = item != "" and items != null and items.get_def(StringName(item)) != null
	row["items_before"] = _ids(node.content.get("items", []))
	row["drops_before"] = (node.content.get("guaranteed_drops", []) as Array).duplicate() if node.content.get("guaranteed_drops", []) is Array else []
	if not row["core"]:
		row["will"] = "not_core"
	elif row["done"]:
		row["will"] = "done"
	else:
		row["will"] = "upgrade"
	return row


static func _ids(raw: Variant) -> Array[String]:
	var out: Array[String] = []
	if raw is Array:
		for r in raw:
			out.append(String((r as Dictionary).get("id", "")) if r is Dictionary else String(r))
	return out


## 只读清单：{on, why, rows, will_upgrade}
static func plan(graph: MapGraph, def: DifficultyDef, items: ItemDatabase, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return {"on": false, "why": k["why"]}
	var rows: Array = []
	var n := 0
	if graph != null:
		for id in graph.node_ids():
			var node := graph.get_node(id)
			if not EnemyKit.has_enemy(node.content):
				continue
			if node.type != &"core" and not (def != null and def.boss_upgrades.has(String(node.content.get("enemy", "")))):
				continue
			var row := _row(node, def, items)
			rows.append(row)
			if row["will"] == "upgrade":
				n += 1
	return {"on": true, "why": k["why"], "rows": rows, "will_upgrade": n}


## 对新图应用（已处理的点跳过）：{on, why, count, rows}；count 与原入口在新图上的返回值相同
static func apply(graph: MapGraph, def: DifficultyDef, items: ItemDatabase, cfg: Variant = {}) -> Dictionary:
	var p := plan(graph, def, items, cfg)
	if not bool(p.get("on", false)):
		return p
	var n := 0
	for row in p["rows"]:
		if row["will"] != "upgrade":
			continue
		var node := graph.get_node(int(row["node"]))
		if String(row["title"]) != "":
			node.content[TITLE_KEY] = String(row["title"])
		if not (row["titles"] as Dictionary).is_empty():
			node.content[TITLES_KEY] = (row["titles"] as Dictionary).duplicate()
		if bool(row["item_ok"]):
			(node.content.get_or_add("items", []) as Array).append({"id": String(row["item"])})
			(node.content.get_or_add("guaranteed_drops", []) as Array).append(String(row["item"]))
		node.content[DONE_KEY] = true
		row["items_after"] = _ids(node.content.get("items", []))
		row["drops_after"] = (node.content.get("guaranteed_drops", []) as Array).duplicate()
		n += 1
	p["count"] = n
	return p


## 名牌上的名字（当前语言），与原 EnemyKit.title_of 同一路
static func shown_title(node: MapNode, enemies: EnemyDatabase) -> String:
	var def := enemies.enemy(StringName(String(node.content.get("enemy", "")))) if enemies != null else null
	return EnemyKit.title_of(node.content, def)
