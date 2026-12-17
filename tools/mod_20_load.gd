## MOD-20 同种子前后表（只读，不存档、不碰真实一局）：
##     godot --headless --path . --script res://tools/mod_20_load.gd > table.md
## L2-10 原演练两条样本路线（含构造长路，单列）× 关法；容量 64 的盾档；原场景真打的格挡来源。存读两轮后取数。退出码 0。
extends SceneTree

const R := preload("res://core/run/faith/p07_brutus_load.gd")
const P := preload("res://core/run/faith/p07_brutus_load_practice.gd")
const F := preload("res://core/run/faith/p07_brutus_load_fight.gd")
const K := preload("res://core/run/faith/p07_brutus_load_cards.gd")
const E := preload("res://core/run/faith/p07_brutus_load_effect.gd")

const OFFS := [["（全开）", []], ["03P2 轻装", ["load.light"]], ["03S1 扛过去", ["load.haul"]], ["03S2 疾走", ["load.dash"]], ["03P1 盾", ["guard.shield"]],
	["全部", ["load.light", "load.haul", "load.dash", "guard.shield", "guard.ballast"]]]


static func _cfg(off: Array) -> Mod20Config:
	var raw := {}
	for k in off:
		raw[String(k)] = false
	return Mod20Config.from(raw)


## 一条路线（每步请求有用的牌），中途与走完各存读一次
static func _route(route: String, cfg: Mod20Config) -> Array:
	var p := P.open(K.TRIPS[K.TRIP_ROAD])
	var c := cfg
	var acts: Array = P.ROUTES[route]
	for i in acts.size():
		var a: Array = acts[i]
		match String(a[0]):
			"drop":
				p.drop(String(a[1]))
			"pick":
				p.pick(String(a[1]))
			"step":
				Mod20Move.step_to(p, int(a[1]), c, {"auto": true})
		if i == acts.size() >> 1 or i == acts.size() - 1:
			var got := Mod20Run.restore(JSON.parse_string(JSON.stringify(Mod20Run.save(p, c))))
			p = got[0]
			c = got[1]
	return [p, c]


func _initialize() -> void:
	print("# MOD-20 同种子前后表\n")
	print("持 03P1、03P2、03S1、03S2（A1 路线卡组），每步请求有用的牌；中途与走完各存读一次后取数。长路（基础 2）是构造的，单列走了几段。\n")
	for route in P.ROUTE_KEYS:
		print("## 路线 %s\n" % route)
		print("| 关掉 | 时间 | 原价时间 | 付金 | 余金 | 长路段 | 03S1 / 03S2 / 03P2 次 | 存次 | 战斗（点、重量、原记盾 → 开关层盾） |")
		print("|---|---|---|---|---|---|---|---|---|")
		for row in OFFS:
			var got := _route(route, _cfg(row[1]))
			var p: P07BrutusLoadPractice = got[0]
			var c: Mod20Config = got[1]
			var r := p.result()
			var long := (p.record["moves"] as Array).filter(func(m: Dictionary) -> bool: return int(m["base"]) >= 2).size()
			var u: Dictionary = r["uses"]
			var fights: Array = []
			for f in p.record["fights"]:
				fights.append("%d·%d·%d→%d" % [int(f["node"]), int(f["weight"]), int(f["shield"]),
					Mod20Guard.shield_at(int(f["weight"]), int(f["cap"]), p.held(), c)])
			print("| %s | %d | %d | %d | %d | %d | %d / %d / %d | %d | %s |" % [row[0], int(r["time"]), int(r["old"]), int(r["fee"]), int(r["gold"]), long,
				int(u.get("03S1", 0)), int(u.get("03S2", 0)), int(u.get("03P2", 0)), int(r["stored"]), "，".join(fights)])
		print("")
	print("## 容量 64 的 03P1 盾档\n")
	print("| 重量 | 31 | 32 | 51 | 52 | 64 | 155（超载） |")
	print("|---|---|---|---|---|---|---|")
	for row in [["开", _cfg([])], ["关", _cfg(["guard.shield"])]]:
		var cells: Array = []
		for w in [31, 32, 51, 52, 64, 155]:
			cells.append(str(Mod20Guard.shield_at(w, 64, ["03P1"], row[1])))
		print("| %s | %s |" % [row[0], " | ".join(cells)])
	print("\n## 原场景真打的格挡来源（L2-10 P07BrutusLoadFight.play）\n")
	print("| 场景 | 关掉 | 开场盾 | 大件格挡 | 卸货 | 层数 | 挡下合计 | 挨打合计 |")
	print("|---|---|---|---|---|---|---|---|")
	for sc in ["a2_ballast", "a2_shield", "a2_both"]:
		for row in [["（全开）", []], ["03P1 盾", ["guard.shield"]], ["03P4 大件格挡", ["guard.ballast"]], ["两项", ["guard.shield", "guard.ballast"]]]:
			var out := Mod20Guard.play(sc, _cfg(row[1]))
			var plan: Dictionary = out["plan"]
			print("| %s | %s | %d | %d | %d | %d | %s | %s |" % [sc, row[0], int(plan["shield"]), int(plan["p4_block"]), int(plan["s4_block"]), int(plan["layers"]),
				str(StatMath.to_float(F.blocked_total(out))), str(StatMath.to_float(F.through(out)))])
	print("\n「原记盾」= 原演练进战斗点自己记的（它不看开关）；接线后开场盾读开关层那一个。03S4 卸货、03P3 层数不归本卡开关，关盾 / 大件格挡时照旧。")
	quit(0)
