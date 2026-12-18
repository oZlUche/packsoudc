## MOD-51 偷袭选单到首击表（只读，不存档；需 MOD-30 与 L2-13 演练配套副本，不在时只打一行原因）：
##     godot --headless --path . --script res://tools/mod_51_ambush_start.gd > table.md
## 一：乘机开 / 关 × 普通偷袭 / 抢先 / 普通迎战：选单费用、余次、敌余、先动、首击乘机。二：逐事件（普通与抢先）。
## 三：场景（抢先无资格、同刻两序、首击落空、闪过敌击）。四：拒绝与重放。退出码 0。
extends SceneTree

const T := preload("res://core/run/faith/p07_trial_initiative.gd")


static func _go(cfg: Mod51Config, req: String, q: Dictionary, act := "ambush") -> Dictionary:
	var s: Dictionary = Mod51Start.open("slot1", "trip1", cfg)["state"]
	return Mod51Start.go(s, cfg, Mod51Start.look(s, cfg, act), req, q)


func _init() -> void:
	if not Mod51Keys.present():
		print("配套不在（%s）：本表在配套副本里出" % Mod51Keys.WHY_ABSENT)
		quit(0)
		return
	print("# MOD-51 偷袭选单到首击自动结算\n")
	print("## 一 · 两路与迎战\n")
	print("| 乘机 | 行动 | 付 | 余次 | 路线 | 敌余 | 先动 | 首次命中 | 首击乘机 | 合计 |")
	print("|---|---|---|---|---|---|---|---|---|---|")
	for off in [[], ["combat.wait_hit"]]:
		var cfg := Mod51Config.without(off)
		for row in [["ambush", false, "普通偷袭"], ["ambush", true, "抢先偷袭"], ["fight", false, "普通迎战"]]:
			var g := _go(cfg, "r1", {"want_rush": row[1]}, String(row[0]))
			var f: Dictionary = g["res"]["fight"]
			print("| %s | %s | %d | %d | %s | %d | %s | %d | +%d | %d |" % ["开" if off.is_empty() else "关", row[2], int(g["res"]["cost"]),
				int(g["res"]["left"]), String(f["pick"]), int(f["left"]), String(f["actual"]), int(f.get("first_hit", f["first_me"])),
				int(f["first_wait"]), int(f["wait_total"])])
	print("\n## 二 · 逐事件（乘机开）\n")
	var on := Mod51Config.from({})
	for rush in [false, true]:
		var f: Dictionary = _go(on, "r1", {"want_rush": rush})["res"]["fight"]
		print("### %s\n" % ("抢先" if rush else "普通"))
		print("| 事件 | 方 | 类 | 时刻 | 中 | 乘机 | 闪过 |")
		print("|---|---|---|---|---|---|---|")
		for l in f["lines"]:
			print("| %s | %s | %s | %.1f s | %s | %d | %s |" % [String(l["id"]), String(l["side"]), String(l["kind"]), int(l["t"]) / 10.0,
				str(l["hit"]), int(l["wait"]), str(l["dodged"])])
		print("")
	print("## 三 · 场景（想抢先）\n")
	print("| 场景 | rush_ok | 路线 | 敌余 | 先动 | 首次命中 | 首击乘机 |")
	print("|---|---|---|---|---|---|---|")
	for row in [[T.SC_MAIN, false], [T.SC_TIE_FOE, true], [T.SC_TIE_ME, true], [T.SC_MISS, true], [T.SC_DODGED, true]]:
		var f: Dictionary = _go(on, "r1", {"scene": row[0], "want_rush": true, "rush_ok": row[1]})["res"]["fight"]
		print("| %s | %s | %s | %d | %s | %.1f s | +%d |" % [String(row[0]), str(row[1]), String(f["pick"]), int(f["left"]),
			String(f["actual"]), int(f["first_hit"]) / 10.0, int(f["first_wait"])])
	print("\n## 四 · 拒绝与重放\n")
	print("| 情形 | 结果 | 付 | 余次 | 开战记录 |")
	print("|---|---|---|---|---|")
	var s: Dictionary = Mod51Start.open("slot1", "trip1", on)["state"]
	var it := Mod51Start.look(s, on, "ambush")
	var off_cfg := Mod51Config.without(["action.ambush"])
	var a := Mod51Start.go(s, off_cfg, it, "r1")
	print("| 显示后关偷袭 | %s | %d | %d | %d |" % [String(a["why"]), int(a["res"]["cost"]), int(a["state"]["prac"]["left"]),
		(a["state"]["rec41"]["fights"] as Dictionary).size()])
	var z: Dictionary = Mod51Start.open("slot1", "trip1", on, {"left": 0})["state"]
	print("| 余量零 | %s | 0 | 0 | 0 |" % String(Mod51Start.look(z, on, "ambush")["why"]))
	var gr := Mod51Start.go(s, on, it, "r1")
	var again := Mod51Start.go(gr["state"], Mod51Config.without(["combat.wait_hit"]), it, "r1")
	print("| 同号重发（之后关乘机） | 重放 %s，首击 +%d | 0 | %d | %d |" % [str(again["res"]["replay"]), int(again["res"]["fight"]["first_wait"]),
		int(again["state"]["prac"]["left"]), (again["state"]["rec41"]["fights"] as Dictionary).size()])
	var other := (gr["state"] as Dictionary).duplicate(true)
	other["prac"]["enemy"]["inst"] = 2
	other["prac"]["enc"]["no"] = 2
	var re := Mod51Start.go(other, on, it, "r1")
	print("| 换敌后重发 | %s | %d | %d | %d |" % [String(re["why"]), int(re["res"]["cost"]), int(re["state"]["prac"]["left"]),
		(re["state"]["rec41"]["fights"] as Dictionary).size()])
	var got := Mod51Run.round_trip(gr["state"], on)
	got = Mod51Run.round_trip(got[0], got[1])
	print("| 两次读回 | 事实一致 %s | — | %d | %d |" % [str(Mod51Start.facts(got[0]) == Mod51Start.facts(gr["state"])),
		int((got[0] as Dictionary)["prac"]["left"]), ((got[0] as Dictionary)["rec41"]["fights"] as Dictionary).size()])
	quit(0)
