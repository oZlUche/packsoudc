## MOD-303 战利品装袋需求与实际抽包：第一段掉落（dropped + treasure）固定，沿原 [method DropResolver.bags_for] → [method DropResolver.roll_bags]
## 解释为什么要包、要几格：非包物品格数、÷ fill_target 向上取整、第一段已掉的包算进容量、缺口；档位稀有度上限（首领不限）、候选与敌人自带包的加权、
## 每一抽的掷数与抽中、抽完的容量，以及为什么停（够装 / 到 max_bags / 补抽没掷中）。只在随机数副本上复演，另一副本跑原 bags_for 逐抽对账并比下一随机值；
## 原掉落、敌人内容与调用方随机数都不动。与 MOD-300 的逐件保底、MOD-302 的实际摆放分开。
class_name Mod303Bags
extends RefCounted


static func _clone(rng: RandomNumberGenerator) -> RandomNumberGenerator:
	var c := RandomNumberGenerator.new()
	c.seed = rng.seed
	c.state = rng.state
	return c


## 缺口：要装的格数、已有的包容量、按 fill_target 要几格、差几格
static func need_of(rolled: Dictionary, pool: BagPool, items: ItemDatabase) -> Dictionary:
	var need_cells := 0
	var room := 0
	var lines: Array = []
	for key in ["dropped", "treasure"]:
		for id in rolled.get(key, []):
			var d := items.get_def(StringName(String(id))) if items != null else null
			if d == null:
				lines.append({"id": String(id), "from": key, "kind": "no_def", "cells": 0})
				continue
			if d.is_bag:
				room += d.cell_count()
				lines.append({"id": String(id), "from": key, "kind": "bag", "cells": d.cell_count()})
			else:
				need_cells += d.cell_count()
				lines.append({"id": String(id), "from": key, "kind": "item", "cells": d.cell_count()})
	var fill := maxf(0.01, pool.fill_target) if pool != null else 1.0
	var need := ceili(float(need_cells) / fill) if need_cells > 0 else 0
	return {"lines": lines, "item_cells": need_cells, "room": room, "fill_target": fill, "need": need, "gap": maxi(0, need - room)}


static func explain(rolled: Dictionary, content: Dictionary, enemies: EnemyDatabase, enemy_pool: EnemyPool, bag_pool: BagPool,
		items: ItemDatabase, rng: RandomNumberGenerator, boss: bool = false, cfg: Mod303Config = null) -> Dictionary:
	if rng == null:
		return {"ok": false, "why": "no_rng", "bags": []}
	var snap := JSON.stringify([rolled, content])
	var state0 := rng.state
	var ref := _clone(rng)
	var orig: Array = []
	for b in DropResolver.bags_for(rolled, content, enemies, enemy_pool, bag_pool, items, ref, boss):
		orig.append(String(b))
	var cw := cfg.why() if cfg != null else ""
	if cw != "":
		return {"ok": true, "why": "plain:" + cw, "bags": orig}
	var edef := enemies.enemy(StringName(String(content.get("enemy", "")))) if enemies != null else null
	var tier := enemy_pool.tier_of(int(content.get("strength", 0))) if enemy_pool != null else null
	var cap := -1 if boss or tier == null else tier.rarity_cap
	var out := {"enemy": String(content.get("enemy", "")), "strength": int(content.get("strength", 0)), "boss": boss, "cap": cap,
		"tier": tier.strength if tier != null else -1, "draws": [], "bags": [], "orig": orig}
	var mine := _clone(rng)
	if bag_pool == null:
		out["why"] = "no_pool"
	elif edef != null and edef.bagless:
		out["why"] = "bagless"
	elif items == null:
		out["why"] = "no_items"
	else:
		var nd := need_of(rolled, bag_pool, items)
		out["need"] = nd
		if int(nd["item_cells"]) <= 0:
			out["why"] = "nothing"
		elif int(nd["room"]) >= int(nd["need"]):
			out["why"] = "enough"
		else:
			var cands := bag_pool.candidates(items, cap)
			var own: Array = []
			for e in DropResolver.carried_entries(content):
				var d := items.get_def(e["id"])
				if d != null and d.is_bag:
					own.append(e["id"])
			var crow: Array = []
			var total := 0.0
			for e in cands:
				var w := e.weight * (bag_pool.own_bag_weight_mult if own.has(e.bag) else 1.0)
				total += w
				crow.append({"bag": String(e.bag), "base": e.weight, "own": own.has(e.bag), "weight": w, "rarity": items.get_def(e.bag).rarity,
					"cells": items.get_def(e.bag).cell_count()})
			for r in crow:
				r["p"] = float(r["weight"]) / total if total > 0.0 else 0.0
			out["candidates"] = crow
			out["own"] = own.map(func(x): return String(x))
			out["max_bags"] = bag_pool.max_bags
			out["extra_chance"] = bag_pool.extra_bag_chance
			if cands.is_empty():
				out["why"] = "no_cands"
			else:
				out["why"] = ""
				var room := int(nd["room"])
				var need := int(nd["need"])
				var draws: Array = []
				while true:
					var roll := -1.0
					var at := -1
					var weights: Array[float] = []
					for r in crow:
						weights.append(float(r["weight"]))
					var tw := 0.0
					for w in weights:
						tw += w
					roll = mine.randf()
					if tw <= 0.0:
						at = 0     # 原样：权重全被乘没了照样掷一次、落在第一个
					else:
						var left := roll * tw
						at = weights.size() - 1
						for j in weights.size():
							left -= weights[j]
							if left <= 0.0:
								at = j
								break
					var bag := String(crow[at]["bag"])
					room += int(crow[at]["cells"])
					var row := {"k": draws.size(), "roll": roll, "bag": bag, "room": room, "need": need}
					if room >= need:
						row["stop"] = "enough"
					elif draws.size() + 1 >= bag_pool.max_bags:
						row["stop"] = "max_bags"
					else:
						var r2 := mine.randf()
						row["extra_roll"] = r2
						row["stop"] = "chance" if r2 >= bag_pool.extra_bag_chance else ""
					draws.append(row)
					if String(row["stop"]) != "":
						break
				out["draws"] = draws
				out["bags"] = draws.map(func(d): return String(d["bag"]))
				out["short"] = maxi(0, need - room)
	var diff: Array = []
	if (out["bags"] as Array) != orig:
		diff.append({"what": "bags", "mine": out["bags"], "orig": orig})
	var nm := mine.randi()
	var no := ref.randi()
	out["next_same"] = nm == no
	if nm != no:
		diff.append({"what": "next"})
	if JSON.stringify([rolled, content]) != snap:
		diff.append({"what": "touched"})
	if rng.state != state0:
		diff.append({"what": "caller_rng"})
	out["ok"] = diff.is_empty()
	out["diff"] = diff
	return out
