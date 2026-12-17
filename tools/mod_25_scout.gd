## MOD-25 同地图同路线前后表（只读，不存档）：
##     godot --headless --path . --script res://tools/mod_25_scout.gd > table.md
## L2-17 双入口图 two_ways 的原设计表八行 × 三键八组合：走到哪、暗记、探头、被取消的探头、比直达多耗、洞察、偷袭后余血、双方首动。
## 另列五张图直达路线（全开）与开关表。200 生命、敌方首动 1.2 秒、己方 2.4 秒。退出码 0。
extends SceneTree

const S := preload("res://core/run/faith/p07_andreus_combos_scout.gd")

const FOE_HP := 200
const FOE0 := 12
const ME0 := 24


func _init() -> void:
	var out: Array[String] = ["# MOD-25 同路线前后表（L2-17 two_ways，%d 生命，敌 %.1f 秒 / 己 %.1f 秒）" % [FOE_HP, FOE0 / 10.0, ME0 / 10.0], "",
		"| 组合（关） | 行 | 结果 | 走到 | 暗记 | 探头 | 取消 | 多耗 | 洞察 | 偷袭 | 余血 | 敌首动 | 己首动 | 开场关闭 |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
	var direct := (S.map_of("two_ways")["direct"] as Array).size()
	for off in _combos():
		var raw := {}
		for k in off:
			raw[String(k)] = false
		var cfg := Mod25Config.from(raw)
		var name := "全开" if off.is_empty() else " ".join(off.map(func(k: Variant) -> String: return String(k)))
		for row in S.ROWS:
			var r := Mod25Scout.run("two_ways", row[1], row[2], cfg)
			var s: Dictionary = r["state"]
			var snap := Mod25Scout.lock(s, cfg, true)
			var op := Mod25Scout.opening(snap, FOE_HP, FOE0, ME0)
			var off_txt: Array[String] = []
			for c in (snap["off"] as Dictionary).keys():
				off_txt.append("%s %s" % [c, snap["off"][c]])
			out.append("| %s | %s | %s | %s | %d | %d | %d | %d | %d | %d%% | %d | %.1f | %.1f | %s |" % [name, row[0],
				"成" if bool(r["ok"]) else String(r["why"]), " ".join(s["visited"]), int(snap["marks"]), int(snap["probe"]),
				int(r["cancelled"]), int(s["steps"]) + int(s["paid"]) - direct, int(snap["insight"]), int(op["pct"]), int(op["left"]),
				int(op["foe"]) / 10.0, int(op["me"]) / 10.0, "; ".join(off_txt) if not off_txt.is_empty() else "—"])
	out.append_array(["", "## 五张图直达（全开，暗记 + 探头持有）", "", "| 图 | 路线 | 结果 | 暗记 | 洞察 |", "|---|---|---|---|---|"])
	var on := Mod25Config.from({})
	for m in S.MAPS.keys():
		var route: Array = S.map_of(m)["direct"]
		var r := Mod25Scout.run(m, {"mark": true, "probe": true}, route, on)
		var snap := Mod25Scout.lock(r["state"], on, false)
		out.append("| %s | %s | %s | %d | %d |" % [m, " ".join(route.map(func(x: Variant) -> String: return str(x))),
			"成" if bool(r["ok"]) else String(r["why"]), int(snap["marks"]), int(snap["insight"])])
	out.append_array(["", "## 开关", "", "| 键 | 牌 | 层 |", "|---|---|---|"])
	for k in Mod25Keys.ORDER:
		out.append("| %s | %s | %s |" % [k, Mod25Keys.card_of(k), "A1" if k in Mod25Keys.A1 else "A2"])
	print("\n".join(out))
	quit(0)


func _combos() -> Array:
	var all: Array = []
	for mask in 8:
		var off: Array = []
		for i in Mod25Keys.ORDER.size():
			if mask & (1 << i):
				off.append(Mod25Keys.ORDER[i])
		all.append(off)
	return all
