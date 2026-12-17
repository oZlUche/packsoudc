## MOD-58 游走补层与假退必闪逐事件表（只读，不存档；需账本 / MOD-31 / MOD-34 配套副本，不在时只打一行原因）：
##     godot --headless --path . --script res://tools/mod_58_scurry_feint.gd > table.md
## 三份游走、借势 1、起始 4/10：假退 / 普通 × 30 秒普通击掷 19 / 20 × 第二波 39 / 40 起，逐事件回执与合计。退出码 0。
extends SceneTree

const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")
const BASE := {"stamina": 4, "stamina_max": 10, "light": 0}
const T22 := [["A", "dot", 1, 2, -1, 12], ["B", "hit", 3, 9, 99, 15], ["C", "undodgeable", 1, 4, -1, 20], ["D", "hit", 1, 6, 99, 25]]


static func _me(id: String, t: int, hit: bool = true, segments: int = 1) -> Dictionary:
	return {"side": "me", "id": "M-" + id, "t": t, "kind": D.M_OWN, "hit": hit, "segments": segments, "paid": true}


static func _events(roll: int, first: int) -> Array:
	var ev: Array = [_me("w0", 0), _me("w5", 5, false), _me("w10", 10, true, 3)]
	for r in T22:
		var e := {"side": "foe", "id": "T22-" + String(r[0]), "t": int(r[5]), "kind": String(r[1]), "segments": int(r[2]), "loss": int(r[3])}
		if int(r[4]) >= 0:
			e["roll"] = int(r[4])
		ev.append(e)
	ev.append({"side": "foe", "id": "P30", "t": 30, "kind": D.F_HIT, "segments": 1, "loss": 6, "roll": roll})
	ev.append_array([_me("w%d" % first, first), _me("w45", 45), _me("w50", 50)])
	return ev


func _init() -> void:
	if not Mod58Keys.has34() or not Mod58Keys.has54():
		print("配套不在（%s / %s）：本表在配套副本里出" % [Mod58Keys.WHY_NO34, Mod54Keys.WHY_ABSENT])
		quit(0)
		return
	var on := Mod58Config.from({})
	var s: Dictionary = Mod58Fight.open("slot1", "trip1", on)["state"]
	var i := 0
	for card in ["scurry", "scurry", "scurry", "momentum"]:
		s = Mod58Fight.offer(s, on, "up%d" % i)["state"]
		s = Mod58Fight.pick(s, on, "up%d" % i, card, "pk%d" % i)["state"]
		i += 1
	print("# MOD-58 游走补层与假退必闪共用事件\n")
	print("三份游走、借势 1、起始 4/10、固有 1 层。\n")
	print("## 合计\n")
	print("| 方案 | 30 秒掷 | 第二波起 | 补层次数 | 层数 | 必闪余 | 取样 | 实损 | 实回 | 34 对照 |")
	print("|---|---|---|---|---|---|---|---|---|---|")
	var detail := {}
	for choice in ["feint", "plain"]:
		for roll in [19, 20]:
			for first in [39, 40]:
				var b := Mod58Fight.begin(s, on, "F1", Mod58Fight.ticket(s, on, true, choice), true, BASE)
				var st: Dictionary = b["state"]
				var evs := _events(roll, first)
				for ev in evs:
					st = Mod58Fight.send(st, "F1", ev)["state"]
				var f := Mod58Fight.facts(st, "F1")
				var c := Mod58Fight.contrast(st, "F1", evs.slice(3, 7))
				print("| %s | %d | %d | %d | %d | %d | %d | %d | %d | %s |" % [choice, roll, first, int(f["fired"]), int(f["layers"]), int(f["sure"]),
					int(f["draws"]), int(f["loss"]), int(f["regain"]), "同" if bool(c["same"]) else "异"])
				if roll == 20 and first == 40:
					detail[choice] = st
	for choice in ["feint", "plain"]:
		print("\n## 逐事件（%s，30 秒掷 20，第二波 40 起）\n" % choice)
		print("| 事件 | 来源 | 率 | 掷 | 取样 | 触发号 | 计数 | 冷却到 | 必闪余 | 实损 | 实回 | 层数 |")
		print("|---|---|---|---|---|---|---|---|---|---|---|---|")
		for r in detail[choice]["rows"]["F1"]:
			print("| %s | %s | %d | %d | %d | %d | %d | %d | %d | %d | %d | %d |" % [String(r["id"]), String(r["src"]) if String(r["src"]) != "" else "—",
				int(r["pct"]), int(r["roll"]), int(r["draws"]), int(r["trigger"]), int(r["count"]), int(r["cool"]), int(r["sure"]), int(r["loss"]),
				int(r["regain"]), int(r["layers"])])
	quit(0)
